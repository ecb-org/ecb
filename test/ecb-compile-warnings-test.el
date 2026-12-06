;;; ecb-compile-warnings-test.el --- fail when either compile warns -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Two compiles, in a temporary copy so the checkout's `.elc' files stay
;; untouched:
;;
;; - `make ecb' compiles the root libraries through `ecb-byte-compile'.
;; - A MELPA install compiles those libraries plus `ecb2/'.
;;   `package--compile' sets `warning-minimum-level' to `:error', which
;;   hides the warnings. This test byte-compiles the same files with
;;   warnings enabled.
;;
;; The test is `:expected-result :failed' until the remaining Step 5
;; cleanups land (dead branches, `declare-function', `cl-deftype', and
;; the docstring warnings) and Step 6 removes `ecb2/'. Remove the marker
;; when both compiles are clean. An unexpected pass means the marker is
;; stale.

;;; Code:

(require 'ecb-test-helpers)

(defun ecb-compile-warnings-test-recipe-files ()
  "Return absolute paths of the `.el' files the MELPA recipe ships.
Root `*.el' and every library under `ecb2/'. Tracked files only, so a
generated `ecb-autoloads.el' is not part of the set."
  (let ((files nil))
    (with-temp-buffer
      (unless (eq 0 (call-process "git" nil t nil
                                  "-C" ecb-test-root-dir "ls-files" "-z"))
        (error "git ls-files failed in %s" ecb-test-root-dir))
      (dolist (rel (split-string (buffer-string) "\0" t))
        (when (and (string-match-p "\\.el\\'" rel)
                   (or (string-match-p "\\`[^/]+\\.el\\'" rel)
                       (string-match-p "\\`ecb2/" rel)))
          (push (expand-file-name rel ecb-test-root-dir) files))))
    (nreverse files)))

(defun ecb-compile-warnings-test-make-files (recipe-files)
  "Return the subset of RECIPE-FILES that `make ecb' compiles."
  (cl-remove-if-not
   (lambda (file)
     (string-match-p "\\`\\(silentcomp\\|tree-buffer\\|ecb.*\\)\\.el\\'"
                     (file-name-nondirectory file)))
   recipe-files))

(defun ecb-compile-warnings-test-stage (files)
  "Copy FILES into a new temp directory, preserving `ecb2/' paths."
  (let ((dir (ecb-test-make-temp-dir "ecb-compile-")))
    (dolist (file files)
      (let ((dest (expand-file-name
                   (file-relative-name file ecb-test-root-dir) dir)))
        (make-directory (file-name-directory dest) t)
        (copy-file file dest t)))
    dir))

(defun ecb-compile-warnings-test-batch (dir body)
  "Evaluate BODY in a fresh Emacs whose `load-path' starts with DIR.
BODY is a list of forms. Return (EXIT-STATUS . OUTPUT). HOME points at
a directory under DIR so the compile cannot write under \"~\"."
  (let* ((home (expand-file-name "home" dir))
         (form (prin1-to-string
                `(progn
                   (setq load-path (cons ,dir load-path))
                   (setq byte-compile-warnings t)
                   (semantic-mode 1)
                   (require 'semantic/bovine/el)
                   ,@body)))
         (buf (generate-new-buffer " *ecb-compile-warnings*")))
    (make-directory home t)
    (unwind-protect
        (let* ((default-directory dir)
               (process-environment
                (cons (concat "HOME=" home) process-environment))
               (status
                (call-process
                 (expand-file-name invocation-name invocation-directory)
                 nil (list buf t) nil
                 "-batch" "-no-site-file" "-L" dir
                 "--eval" form)))
          (cons status (with-current-buffer buf (buffer-string))))
      (kill-buffer buf))))

(defun ecb-compile-warnings-test-problems (label result)
  "Return problem lines from RESULT, a cons of exit status and output.
LABEL names which compile produced them."
  (let* ((status (car result))
         (output (cdr result))
         (lines (cl-loop for line in (split-string output "\n" t)
                         when (string-match-p
                               "\\(Warning:\\|Error:\\|macro-expansion failure\\)"
                               line)
                         collect (format "%s: %s" label line))))
    (if (eq status 0)
        lines
      (cons (format "%s: process exited %s" label status) lines))))

(defvar ecb-compile-warnings-test--result 'unset
  "Problem lines from the compiles, or `unset' before they run.")

(defun ecb-compile-warnings-test-run ()
  "Byte-compile the make set and the MELPA set. Return problem lines."
  (let* ((recipe (ecb-compile-warnings-test-recipe-files))
         (make-files (ecb-compile-warnings-test-make-files recipe))
         (make-dir (ecb-compile-warnings-test-stage make-files))
         (melpa-dir (ecb-compile-warnings-test-stage recipe)))
    (unwind-protect
        (append
         (ecb-compile-warnings-test-problems
          "make"
          (ecb-compile-warnings-test-batch
           make-dir
           '((require 'ecb)
             (ecb-byte-compile t))))
         (ecb-compile-warnings-test-problems
          "melpa"
          (ecb-compile-warnings-test-batch
           melpa-dir
           `((byte-recompile-directory ,melpa-dir 0 t)))))
      (delete-directory make-dir t)
      (delete-directory melpa-dir t))))

(defun ecb-compile-warnings-test-result ()
  "Return the problem lines, compiling once per Emacs process."
  (when (eq ecb-compile-warnings-test--result 'unset)
    (setq ecb-compile-warnings-test--result
          (ecb-compile-warnings-test-run)))
  ecb-compile-warnings-test--result)

(ert-deftest ecb-compiles-run ()
  "The make compile and the MELPA compile both run.
A harness error is a real failure. The warning check below is the
one marked expected to fail."
  (should (listp (ecb-compile-warnings-test-result))))

(ert-deftest ecb-compiles-report-no-warnings ()
  "The make compile and the MELPA compile report no errors or warnings.
The make compile is `ecb-byte-compile' of the root libraries. The MELPA
compile is every root `*.el' plus `ecb2/'. Warnings are enabled, which
`package--compile' does not do.

Expected to fail until the remaining Step 5 cleanups land: dead
branches, `declare-function', `cl-deftype', and the docstring warnings.
`ecb2/' stays in the MELPA set until Step 6 removes it. Remove
`:expected-result' when both compiles are clean."
  :expected-result :failed
  (should (equal (ecb-compile-warnings-test-result) nil)))

;;; ecb-compile-warnings-test.el ends here
