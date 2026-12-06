;;; melpa-install.el --- install ECB the way MELPA does, then activate it -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Batch script, not an ERT test.  `run-tests.el' only loads `*-test.el'.
;;
;;   emacs -Q --batch -l test/melpa-install.el -- install ROOT PARENT
;;   emacs -Q --batch -l test/melpa-install.el -- activate PARENT
;;
;; `install' copies the files from the MELPA recipe
;; (https://github.com/melpa/melpa/blob/master/recipes/ecb:
;; "*.el", "ecb-images", "ecb2", "ecb.texi"). This tree no longer
;; contains `ecb2/', so that recipe entry copies nothing. The script
;; installs the copied directory
;; with `package-install-file', and activates ECB in the same Emacs.
;; That is the session in which package.el byte-compiles every library.
;; `activate' loads only the installed package, as a restarted Emacs does.
;;
;; PARENT is a temporary `user-emacs-directory'.  Nothing is written
;; under "~".

;;; Code:

(setq debug-on-error t)

(defconst ecb-melpa-install-version "2.52")

(defun ecb-melpa-install-fail (fmt &rest args)
  "Print FMT with ARGS and exit non-zero."
  (apply #'message (concat "melpa-install: " fmt) args)
  (kill-emacs 1))

(defun ecb-melpa-install-recipe-files (root)
  "Return repo-relative paths from ROOT that the MELPA recipe ships.
Top-level `*.el' only.  Files under `test/' are not part of the package."
  (unless (file-directory-p (expand-file-name ".git" root))
    (ecb-melpa-install-fail "%s is not a git checkout" root))
  (let ((files nil))
    (with-temp-buffer
      (unless (eq 0 (call-process "git" nil t nil
                                  "-C" root "ls-files" "-z"))
        (ecb-melpa-install-fail "git ls-files failed in %s" root))
      (dolist (rel (split-string (buffer-string) "\0" t))
        (when (or (string-match-p "\\`[^/]+\\.el\\'" rel)
                  (string-match-p "\\`ecb-images/" rel)
                  (string-match-p "\\`ecb2/" rel)
                  (string= rel "ecb.texi"))
          (push rel files))))
    (unless (member "ecb-examples.el" files)
      (ecb-melpa-install-fail "Recipe copy is missing ecb-examples.el"))
    (unless (member "ecb.el" files)
      (ecb-melpa-install-fail "Recipe copy is missing ecb.el"))
    files))

(defun ecb-melpa-install-stage (root parent)
  "Copy the MELPA recipe files from ROOT into PARENT and return that directory.
The directory name is `ecb-VERSION', which is what `package-install-file'
uses to find `ecb-pkg.el'."
  (let* ((staged (expand-file-name
                  (format "ecb-%s" ecb-melpa-install-version)
                  (expand-file-name "stage" parent)))
         (pkg (expand-file-name "ecb-pkg.el" staged)))
    (dolist (rel (ecb-melpa-install-recipe-files root))
      (let ((dest (expand-file-name rel staged)))
        (make-directory (file-name-directory dest) t)
        (copy-file (expand-file-name rel root) dest t)))
    (with-temp-file pkg
      (insert (format "(define-package \"ecb\" \"%s\" \"a code browser for Emacs\" '((emacs \"29.1\")))\n"
                      ecb-melpa-install-version)))
    staged))

(defun ecb-melpa-install-use-parent (parent)
  "Point this Emacs at PARENT and initialize package.el there."
  (setq user-emacs-directory (file-name-as-directory (expand-file-name parent)))
  (setq package-user-dir (expand-file-name "elpa" user-emacs-directory))
  (setq package-archives nil)
  (setq package-check-signature nil)
  ;; package-install records the selection.  Keep that write inside PARENT.
  (setq custom-file (expand-file-name "custom.el" user-emacs-directory))
  (make-directory package-user-dir t)
  (require 'package)
  (package-initialize))

(defun ecb-melpa-install-assert-loaded-from-package ()
  "Signal unless `ecb' was loaded from `package-user-dir'."
  (let ((lib (locate-library "ecb")))
    (unless (and lib (file-in-directory-p lib package-user-dir))
      (ecb-melpa-install-fail "ECB loaded from %s, not %s" lib package-user-dir))
    lib))

(defun ecb-melpa-install-activate ()
  "Activate the installed ECB.  Layout setup must not signal.
The option bindings are dynamic.  Declare them before `require' so this
file's lexical binding does not capture the `setq'."
  (defvar ecb-source-path)
  (defvar ecb-create-layout-file)
  (defvar ecb-tip-of-the-day-file)
  (defvar ecb-compile-window-height)
  (defvar ecb-compile-window-width)
  (defvar ecb-layout-name)
  (defvar ecb-tip-of-the-day)
  (defvar ecb-auto-compatibility-check)
  (defvar ecb-version-check)
  (defvar ecb-stealthy-tasks-delay)
  (defvar ecb-basic-buffer-sync-delay)
  (defvar ecb-highlight-tag-with-point-delay)
  (defvar ecb-split-edit-window-after-start)
  (defvar ecb-clear-caches-before-activate)
  (defvar ecb-windows-width)
  (defvar ecb-windows-height)
  (defvar ecb-minor-mode)
  (defvar ecb-version)
  (defvar ecb-autocontrol/sync-fcn-register)
  (let ((project (make-temp-file "ecb-melpa-project-" t)))
    (setq ecb-source-path (list project)
          ecb-create-layout-file (make-temp-file "ecb-melpa-layouts-")
          ecb-tip-of-the-day-file (make-temp-file "ecb-melpa-tip-")
          ecb-compile-window-height nil
          ecb-compile-window-width 'frame
          ecb-layout-name "left8"
          ecb-tip-of-the-day nil
          ecb-auto-compatibility-check nil
          ecb-version-check nil
          ecb-stealthy-tasks-delay 1000
          ecb-basic-buffer-sync-delay nil
          ecb-highlight-tag-with-point-delay nil
          ecb-split-edit-window-after-start nil
          ecb-clear-caches-before-activate t
          ecb-windows-width 0.25
          ecb-windows-height 0.33)
    (set-frame-size (selected-frame) 120 50)
    (switch-to-buffer (get-buffer-create "*ecb-melpa-scratch*"))
    (setq default-directory (file-name-as-directory project))
    (require 'ecb)
    (let ((lib (ecb-melpa-install-assert-loaded-from-package)))
      (when (and (cl-find 'ecb-examples-bufferinfo-buffer-name
                          ecb-autocontrol/sync-fcn-register
                          :key #'cdr)
                 (not (boundp 'ecb-examples-bufferinfo-buffer-name)))
        (ecb-melpa-install-fail
         "Byte-compile registered the examples sync function before %s existed"
         'ecb-examples-bufferinfo-buffer-name))
      (ecb-activate)
      (unless ecb-minor-mode
        (ecb-melpa-install-fail "ECB did not stay active"))
      (message "melpa-install: ECB %s active from %s on Emacs %s"
               ecb-version lib emacs-version))))

(let* ((args (cdr (member "--" command-line-args)))
       (command (car args)))
  (setq command-line-args-left nil)
  (cond
   ((and (string= command "install") (nth 1 args) (nth 2 args))
    (ecb-melpa-install-use-parent (nth 2 args))
    (package-install-file
     (ecb-melpa-install-stage (expand-file-name (nth 1 args))
                              (nth 2 args)))
    (ecb-melpa-install-activate))
   ((and (string= command "activate") (nth 1 args))
    (ecb-melpa-install-use-parent (nth 1 args))
    (ecb-melpa-install-activate))
   (t
    (ecb-melpa-install-fail
     "Usage: melpa-install.el -- install ROOT PARENT | activate PARENT"))))

;;; melpa-install.el ends here
