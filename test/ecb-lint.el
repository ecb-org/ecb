;;; ecb-lint.el --- baseline package-lint, checkdoc, and byte-compile -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Batch script, not an ERT test.  `run-tests.el' only loads `*-test.el'.
;;
;;   emacs -batch -l test/ecb-lint.el -- ecb.el ...
;;
;; Prints every `package-lint' note, `checkdoc' note, and byte-compiler
;; warning, then a one-line count.  Exits 0.  The CI job is the record
;; of the baseline.  Make it fail the build once those counts are zero.

;;; Code:

(setq debug-on-error nil)

(defconst ecb-lint-root
  (file-name-directory
   (directory-file-name
    (file-name-directory (or load-file-name buffer-file-name))))
  "ECB root, the parent of this script's directory.")

(defvar ecb-lint-package-lint 0)
(defvar ecb-lint-checkdoc 0)
(defvar ecb-lint-compile 0)

;; Declare these before the `let' that sets them.  A lexical binding of
;; an undeclared name makes `checkdoc''s own `defvar' signal.
(defvar checkdoc-autofix-flag)
(defvar checkdoc-diagnostic-buffer)
;; Emacs 27.1 and later do not treat a docstring "(" in column 0 as a
;; defun start. ECB requires Emacs 29.1, so the old backslash is omitted.
(defvar checkdoc-column-zero-backslash-before-paren)

(defun ecb-lint-files ()
  "Return absolute paths of the files named after \"--\"."
  (let ((args (cdr (member "--" command-line-args))))
    (setq command-line-args-left nil)
    (mapcar (lambda (file) (expand-file-name file ecb-lint-root)) args)))

(defun ecb-lint-note (kind file text)
  "Print one KIND finding for FILE and count it."
  (message "lint: %s %s: %s" kind (file-name-nondirectory file) text)
  (pcase kind
    ("package-lint" (setq ecb-lint-package-lint (1+ ecb-lint-package-lint)))
    ("checkdoc" (setq ecb-lint-checkdoc (1+ ecb-lint-checkdoc)))
    ("byte-compile" (setq ecb-lint-compile (1+ ecb-lint-compile)))))

(defun ecb-lint-package-lint (files)
  "Record `package-lint' findings for FILES.
Skip the tool, and say so, when it is not installed."
  (require 'package)
  (package-initialize)
  (if (not (require 'package-lint nil t))
      (message "lint: package-lint is not installed; that pass is skipped")
    (let ((package-lint-main-file (expand-file-name "ecb.el" ecb-lint-root)))
      (dolist (file files)
        (condition-case err
            (with-temp-buffer
              (insert-file-contents file)
              (emacs-lisp-mode)
              (setq buffer-file-name file)
              (dolist (item (package-lint-buffer))
                (ecb-lint-note "package-lint" file
                               (format "%s:%s: %s"
                                       (nth 0 item) (nth 1 item) (nth 3 item)))))
          (error
           (ecb-lint-note "package-lint" file
                          (format "checker error: %s"
                                  (error-message-string err)))))))))

(defun ecb-lint-checkdoc-lines (file)
  "Record `checkdoc' findings for FILE."
  (condition-case err
      (let ((checkdoc-autofix-flag 'never)
            (checkdoc-diagnostic-buffer " *ecb-checkdoc*")
            (checkdoc-column-zero-backslash-before-paren nil)
            (buf (generate-new-buffer " ecb-checkdoc-src")))
        (unwind-protect
            (with-current-buffer buf
              (insert-file-contents file)
              (emacs-lisp-mode)
              (setq buffer-file-name file)
              (when (get-buffer checkdoc-diagnostic-buffer)
                (kill-buffer checkdoc-diagnostic-buffer))
              (checkdoc-current-buffer t)
              (when (get-buffer checkdoc-diagnostic-buffer)
                (with-current-buffer checkdoc-diagnostic-buffer
                  (goto-char (point-min))
                  (while (not (eobp))
                    (let ((line (string-trim
                                 (replace-regexp-in-string
                                  "[\f]" ""
                                  (buffer-substring (line-beginning-position)
                                                    (line-end-position))))))
                      (when (and (not (string-empty-p line))
                                 (not (string-prefix-p "***" line)))
                        (ecb-lint-note "checkdoc" file line)))
                    (forward-line 1)))))
          (when (buffer-live-p buf)
            (kill-buffer buf))))
    (error
     (ecb-lint-note "checkdoc" file
                    (format "checker error: %s" (error-message-string err))))))

(defun ecb-lint-byte-compile (files)
  "Byte-compile FILES in a temp directory and record warnings.
The checkout's `.elc' files are left untouched.  Warnings are not
errors here; the existing compile test is what fails on them."
  (let ((dir (make-temp-file "ecb-lint-" t)))
    (unwind-protect
        (progn
          (dolist (file files)
            (copy-file file
                       (expand-file-name (file-name-nondirectory file) dir)
                       t))
          (condition-case err
              (let ((load-path (cons dir load-path))
                    (byte-compile-error-on-warn nil)
                    (byte-compile-warnings t)
                    (default-directory dir))
                (semantic-mode 1)
                (require 'semantic/bovine/el)
                (require 'ecb)
                (dolist (file (directory-files dir t "\\.el\\'"))
              (when (get-buffer "*Compile-Log*")
                (with-current-buffer "*Compile-Log*" (erase-buffer)))
              (condition-case err
                  (progn
                    (byte-compile-file file)
                    (when (get-buffer "*Compile-Log*")
                      (with-current-buffer "*Compile-Log*"
                        (goto-char (point-min))
                        (while (re-search-forward
                                "^.*:\\(Error\\|Warning\\): .*" nil t)
                          (ecb-lint-note "byte-compile" file (match-string 0))))))
                (error
                 (ecb-lint-note "byte-compile" file
                                (format "checker error: %s"
                                        (error-message-string err)))))))
            (error
             (ecb-lint-note "byte-compile" dir
                            (format "checker error: %s"
                                    (error-message-string err))))))
      (delete-directory dir t))))

(defun ecb-lint-run ()
  "Lint the files named on the command line.  Always return normally."
  (let ((files (ecb-lint-files)))
    (if (null files)
        (message "lint: no files were given")
      (ecb-lint-package-lint files)
      (dolist (file files)
        (ecb-lint-checkdoc-lines file))
      (ecb-lint-byte-compile files)
      (message "lint: package-lint %d, checkdoc %d, byte-compile %d"
               ecb-lint-package-lint ecb-lint-checkdoc ecb-lint-compile))))

(ecb-lint-run)
(kill-emacs 0)

;;; ecb-lint.el ends here
