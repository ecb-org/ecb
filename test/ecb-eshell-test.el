;;; ecb-eshell-test.el --- tests for ecb-eshell.el -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Eshell directory sync in the compile window.

;;; Code:

(require 'ecb-test-helpers)
(require 'eshell)

(defun ecb-eshell-test-sync (edit-directory eshell-directory)
  "Run `ecb-eshell-buffer-sync' and return the directory passed to `eshell/cd'.
EDIT-DIRECTORY is the edit buffer's `default-directory'.
ESHELL-DIRECTORY is the eshell buffer's `default-directory'.
The cdr is non-nil when `eshell-send-input' ran."
  (let ((cd-arg nil)
        (sent nil)
        (esh (get-buffer-create eshell-buffer-name)))
    (unwind-protect
        (progn
          (with-current-buffer esh
            (setq default-directory eshell-directory))
          (setq ecb-eshell-buffer-list (list esh))
          (set-window-buffer ecb-compile-window esh)
          (setq default-directory edit-directory)
          (cl-letf (((symbol-function 'eshell/cd)
                     (lambda (dir &rest _args) (setq cd-arg dir) dir))
                    ((symbol-function 'eshell-send-input)
                     (lambda (&rest _args) (setq sent t) nil))
                    ((symbol-function 'ecb-eshell-recenter)
                     (lambda (&rest _args) nil)))
            (ecb-eshell-buffer-sync 'force)))
      (when (buffer-live-p esh)
        (kill-buffer esh)))
    (cons cd-arg sent)))

(ert-deftest ecb-eshell-sync-skips-a-remote-directory ()
  "Eshell sync does not cd into a TRAMP directory.
Issue #14: with eshell visible in the compile window, visiting a
remote file made `ecb-eshell-buffer-sync' call `eshell/cd' on that
path. The connection is opened again on every return to the
buffer, and Emacs waits until `C-g'. A local directory change
still syncs.
https://github.com/ecb-org/ecb/issues/14"
  (ecb-test-with-ecb _proj
    (ecb-test-with-compile-window
      (let ((remote (ecb-eshell-test-sync "/sudo::/tmp/" "/tmp/"))
            (local (ecb-eshell-test-sync "/usr/" "/tmp/")))
        (should-not (car remote))
        (should-not (cdr remote))
        (should (stringp (car local)))
        (should (cdr local))))))

;;; ecb-eshell-test.el ends here
