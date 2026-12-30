;;; ecb-test.el --- tests for ecb.el -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Claude:claude-fable-5-1
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Activation and deactivation lifecycle: state, hooks, advices, timers,
;; window configuration, keymap, and failure handling.

;;; Code:

(require 'ecb-test-helpers)

(defconst ecb-test--hooks-installed-by-activation
  '((after-save-hook . ecb-update-methods-after-saving)
    (kill-buffer-hook . ecb-kill-buffer-hook)
    (find-file-hook . ecb-find-file-hook)
    (menu-bar-update-hook . ecb-compilation-update-menu))
  "Global hooks that `ecb-activate' must add and `ecb-deactivate' remove.")

;;; ----------------------------------------------------------------------
;;; Basic lifecycle
;;; ----------------------------------------------------------------------

(defun ecb-test-bare-ecb-defvars ()
  "Return the symbols named by bare `ecb-' defvars in the shipped files.
A bare defvar is `(defvar SYMBOL)' with no initial value. It marks
the name special. It does not bind it."
  (let ((names nil))
    (dolist (file (directory-files ecb-test-root-dir t "\\.el\\'"))
      (with-temp-buffer
        (insert-file-contents file)
        (goto-char (point-min))
        (condition-case nil
            (while t
              (let ((form (read (current-buffer))))
                (when (and (consp form)
                           (null (cddr form))
                           (eq (car form) 'defvar)
                           (symbolp (cadr form))
                           (string-prefix-p "ecb-" (symbol-name (cadr form))))
                  (cl-pushnew (cadr form) names))))
          (end-of-file nil))))
    (sort names (lambda (a b) (string< (symbol-name a) (symbol-name b))))))

(ert-deftest ecb-bare-defvars-are-bound-after-load ()
  "Loading ECB binds every variable a bare `ecb-' defvar names.
The bare form only tells the byte compiler the name is special.
The defining defvar lives in another file. An unbound symbol means
that definition never ran.
`ecb-tod-cursor' is the exception. Its value is read from the
tip-of-the-day file, and `ecb-show-tip-of-the-day' checks `boundp'."
  (require 'ecb)
  (let* ((names (ecb-test-bare-ecb-defvars))
         (unbound (cl-remove-if #'boundp (remq 'ecb-tod-cursor names))))
    (should (memq 'ecb-tod-cursor names))
    (should-not (boundp 'ecb-tod-cursor))
    (should (equal unbound nil))))

(ert-deftest ecb-activate-sets-minor-mode-and-frame ()
  (ecb-test-with-ecb _proj
    (should ecb-minor-mode)
    (should (eq ecb-frame (selected-frame)))
    (should (frame-live-p ecb-frame))
    (should ecb-activated-window-configuration)))

(ert-deftest ecb-activate-creates-and-displays-ecb-buffers ()
  (ecb-test-with-ecb _proj
    (dolist (name (list ecb-directories-buffer-name ecb-sources-buffer-name
                        ecb-methods-buffer-name ecb-history-buffer-name))
      (should (get-buffer name))
      (should (get-buffer-window name ecb-frame)))
    ;; exactly one edit window in layout left8
    (should (= (length (ecb-canonical-edit-windows-list)) 1))))

(ert-deftest ecb-activate-installs-hooks-deactivate-removes-them ()
  (ecb-test-with-ecb _proj
    (dolist (h ecb-test--hooks-installed-by-activation)
      (should (memq (cdr h) (symbol-value (car h))))))
  (dolist (h ecb-test--hooks-installed-by-activation)
    (should-not (memq (cdr h) (symbol-value (car h))))))

(ert-deftest ecb-activate-enables-advices-deactivate-disables-them ()
  (ecb-test-with-ecb _proj
    (should (ecb-test-advised-p 'delete-window))
    (should (ecb-test-advised-p 'delete-other-windows))
    (should (ecb-test-advised-p 'display-buffer))
    (should (ecb-test-advised-p 'switch-to-buffer-other-window)))
  (should-not (ecb-test-advised-p 'delete-other-windows))
  (should-not (ecb-test-advised-p 'display-buffer)))

(ert-deftest ecb-deactivate-leaves-no-ecb-timers ()
  (ecb-test-with-ecb _proj
    ;; at least the stealthy / sync timers must be registered while active
    (should (ecb-test-ecb-timers)))
  (should-not (ecb-test-ecb-timers)))

(ert-deftest ecb-deactivate-kills-tree-buffers-and-restores-windows ()
  (ecb-test-prepare-frame)
  (let ((before (ecb-test-window-buffer-names)))
    (ecb-test-with-ecb _proj
      (should (> (length (ecb-test-window-buffer-names)) (length before))))
    (should-not ecb-minor-mode)
    (should (equal (ecb-test-window-buffer-names) before))
    (dolist (name (list ecb-directories-buffer-name ecb-sources-buffer-name
                        ecb-methods-buffer-name ecb-history-buffer-name))
      (should-not (get-buffer name)))
    (should-not (cl-some #'window-dedicated-p (window-list)))))

(ert-deftest ecb-deactivate-records-last-window-config ()
  (ecb-test-with-ecb _proj nil)
  (should ecb-last-window-config-before-deactivation))

(ert-deftest ecb-activate-twice-is-noop ()
  (ecb-test-with-ecb _proj
    (let ((tree (ecb-test-window-tree)))
      (ecb-activate)
      (should ecb-minor-mode)
      (should (equal (ecb-test-window-tree) tree)))))

(ert-deftest ecb-deactivate-twice-is-noop ()
  (ecb-test-with-ecb _proj nil)
  (should-not ecb-minor-mode)
  (ecb-deactivate)
  (should-not ecb-minor-mode))

(ert-deftest ecb-minor-mode-toggles ()
  (ecb-test-with-temp-project proj
    (ecb-test-prepare-frame)
    (let ((ecb-source-path (list proj))
          (ecb-tip-of-the-day nil)
          (ecb-layout-name "left8"))
      (ecb-test-no-user-input
        (unwind-protect
            (progn
              (ecb-minor-mode 1)
              (should ecb-minor-mode)
              (ecb-minor-mode 0)
              (should-not ecb-minor-mode)
              (ecb-minor-mode)
              (should ecb-minor-mode)
              (ecb-minor-mode)
              (should-not ecb-minor-mode))
          (ecb-test-force-deactivate))))))

(ert-deftest ecb-activate-restores-temporarily-changed-emacs-variables ()
  (let ((orig-depth max-lisp-eval-depth))
    (ecb-test-with-ecb _proj
      (should (>= max-lisp-eval-depth orig-depth)))
    (should (= max-lisp-eval-depth orig-depth))
    (should-not ecb-temporary-changed-emacs-variables-alist)))

;;; ----------------------------------------------------------------------
;;; Hooks run by activation / deactivation
;;; ----------------------------------------------------------------------

(ert-deftest ecb-activation-hooks-run-in-order ()
  (let ((ecb-before-activate-hook (list (lambda () (ecb-test-record 'before-activate) t)))
        (ecb-activate-before-layout-draw-hook (list (lambda () (ecb-test-record 'before-layout))))
        (ecb-activate-hook (list (lambda () (ecb-test-record 'activate))))
        (ecb-before-deactivate-hook (list (lambda () (ecb-test-record 'before-deactivate) t)))
        (ecb-deactivate-hook (list (lambda () (ecb-test-record 'deactivate)))))
    (should (equal (ecb-test-with-call-log (ecb-test-with-ecb _proj nil))
                   '((before-activate) (before-layout) (activate)
                     (before-deactivate) (deactivate))))))

(ert-deftest ecb-before-activate-hook-can-veto ()
  (ecb-test-with-temp-project proj
    (ecb-test-prepare-frame)
    (let ((ecb-source-path (list proj))
          (ecb-before-activate-hook (list (lambda () nil)))
          (ecb-activate-hook (list (lambda () (ecb-test-record 'activate)))))
      (unwind-protect
          (progn
            (should-not (ecb-test-with-call-log (ecb-test-no-user-input (ecb-activate))))
            (should-not ecb-minor-mode)
            (should-not (get-buffer ecb-directories-buffer-name)))
        (ecb-test-force-deactivate)))))

(ert-deftest ecb-before-deactivate-hook-can-veto ()
  (ecb-test-with-ecb _proj
    (let ((ecb-before-deactivate-hook (list (lambda () nil))))
      (ecb-deactivate)
      (should ecb-minor-mode))))

(ert-deftest ecb-activate-hook-error-aborts-and-cleans-up ()
  "An error in `ecb-activate-hook' is treated as an activation failure."
  (ecb-test-with-temp-project proj
    (ecb-test-prepare-frame)
    (let ((ecb-source-path (list proj))
          (ecb-tip-of-the-day nil)
          (ecb-activate-hook (list (lambda () (error "hook failure")))))
      (unwind-protect
          (ecb-test-no-user-input
            (let ((err (should-error (ecb-activate))))
              (should (string-match-p "ecb-activate-hook" (cadr err))))
            (should-not ecb-minor-mode)
            (dolist (h ecb-test--hooks-installed-by-activation)
              (should-not (memq (cdr h) (symbol-value (car h)))))
            (should-not (get-buffer ecb-directories-buffer-name)))
        (ecb-test-force-deactivate)))))

(ert-deftest ecb-activation-failure-cleans-up ()
  "If something fails during the core activation ECB must leave no trace."
  (ecb-test-with-temp-project proj
    (ecb-test-prepare-frame)
    (let ((ecb-source-path (list proj))
          (ecb-tip-of-the-day nil))
      (unwind-protect
          (progn
            (cl-letf (((symbol-function 'ecb-redraw-layout-full)
                       (lambda (&rest _) (error "simulated layout failure"))))
              (should-error (ecb-test-no-user-input (ecb-activate))))
            (should-not ecb-minor-mode)
            (dolist (h ecb-test--hooks-installed-by-activation)
              (should-not (memq (cdr h) (symbol-value (car h)))))
            (should-not (ecb-test-advised-p 'delete-other-windows))
            (should-not (ecb-test-ecb-timers)))
        (ecb-test-force-deactivate)))))

;;; ----------------------------------------------------------------------
;;; Keymap and menu
;;; ----------------------------------------------------------------------

(ert-deftest ecb-key-map-entries-are-bound-commands ()
  (should (keymapp ecb-mode-map))
  (dolist (entry (cdr ecb-key-map))
    (let ((cmd (nth 2 entry)))
      (should (fboundp cmd))
      (should (commandp cmd))))
  ;; the prefix leads to a keymap in ecb-mode-map
  (should (keymapp (lookup-key ecb-mode-map (kbd (car ecb-key-map))))))

(ert-deftest ecb-key-map-bindings-resolve-in-mode-map ()
  (ecb-test-with-ecb _proj
    (dolist (entry (cdr ecb-key-map))
      (let ((key (kbd (concat (car ecb-key-map) " " (nth 1 entry)))))
        (should (eq (lookup-key ecb-mode-map key) (nth 2 entry)))))))

(ert-deftest ecb-goto-prefix-wins-over-ede ()
  "ECB's goto prefix still wins after EDE minor mode turns on.
Issue #19: EDE binds `C-c . g' to `ede-rescan-toplevel'. With
that map in front, `C-c . gs' never reaches
`ecb-goto-window-sources' and EDE signals that no project is
open.
https://github.com/ecb-org/ecb/issues/19"
  (ecb-test-with-ecb _proj
    (require 'ede)
    (unwind-protect
        (progn
          (ede-minor-mode 1)
          (should (eq (key-binding (kbd "C-c . gs")) #'ecb-goto-window-sources))
          (should (eq (key-binding (kbd "C-c . gm")) #'ecb-goto-window-methods))
          (should (eq (key-binding (kbd "C-c . gd")) #'ecb-goto-window-directories))
          (should (eq (key-binding (kbd "C-c . gh")) #'ecb-goto-window-history))
          (should (keymapp (key-binding (kbd "C-c . g"))))
          (should-not (eq (key-binding (kbd "C-c . g")) #'ede-rescan-toplevel)))
      (ede-minor-mode -1))))

(ert-deftest ecb-minor-mode-registered-in-minor-mode-alist ()
  (should (assq 'ecb-minor-mode minor-mode-alist))
  (should (assq 'ecb-minor-mode minor-mode-map-alist))
  (should (eq (cdr (assq 'ecb-minor-mode minor-mode-map-alist)) ecb-mode-map)))

(ert-deftest ecb-menu-bar-is-an-easy-menu ()
  (should (consp ecb-menu-bar))
  (should (equal (car ecb-menu-bar) "ECB"))
  ;; every leaf item names an existing command
  (cl-labels ((walk (items)
                (dolist (item items)
                  (cond ((vectorp item)
                         (let ((cmd (aref item 1)))
                           (when (symbolp cmd)
                             (should (fboundp cmd)))))
                        ((and (consp item) (stringp (car item)))
                         (walk (cdr item)))))))
    (walk (cdr ecb-menu-bar))))

(ert-deftest ecb-menu-item-wraps-vector ()
  (should (equal (ecb-menu-item ["Name" cmd t]) ["Name" cmd t]))
  (should (equal (ecb-menu-item '(x)) '(x))))

;;; ----------------------------------------------------------------------
;;; Misc commands
;;; ----------------------------------------------------------------------

(ert-deftest ecb-window-sync-runs-without-error ()
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-window-sync)
    (should (equal (ecb-path-selected-source 'file)
                   (file-truename (expand-file-name "src/alpha.el" proj))))))

(ert-deftest ecb-window-sync-non-semantic-buffer-with-imenu-groups ()
  "Syncing a non-semantic buffer with a grouped imenu index fills the
methods buffer. Regression test: the `cl-return' in
`ecb-get-tags-for-non-semantic-files' used to escape its `dolist', the
sync swallowed the error, and the methods buffer stayed empty."
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "README.txt" proj))
    ;; text-mode has no semantic parser; give it a grouped imenu index
    (should-not (ecb--semantic-active-p))
    (setq-local imenu-create-index-function
                (lambda () '(("Variables" ("x" . 1)) ("f" . 2))))
    (let ((ecb-non-semantic-exclude-modes nil))
      (ecb-window-sync)
      (should (member "f" (ecb-test-tree-buffer-node-names ecb-methods-buffer-name))))))

(ert-deftest ecb-kill-buffer-hook-tolerates-non-file-buffers ()
  (ecb-test-with-ecb _proj
    (with-temp-buffer
      (ecb-kill-buffer-hook))))

(ert-deftest ecb-customize-opens-buffers ()
  (ecb-test-with-ecb _proj
    (ecb-customize)
    (should (get-buffer "*Customize Group: Ecb*"))
    (kill-buffer "*Customize Group: Ecb*")
    (ecb-customize-most-important)
    (should (get-buffer "*Customize Group: Ecb Most Important*"))
    (kill-buffer "*Customize Group: Ecb Most Important*")))

(ert-deftest ecb-version-is-a-version-string ()
  (should (stringp ecb-version))
  (should (string-match-p "\\`[0-9]+\\.[0-9]+" ecb-version)))

(ert-deftest ecb-package-headers-satisfy-package-el ()
  "package.el can read the version, dependency, and URL from ecb.el.
`ecb-buffertab.el' must not supply a second package version. COPYING
starts with the GPL title so a license detector does not see an ECB
notice first. The runtime `ecb-version' stays 2.52 until the release tag."
  (require 'lisp-mnt)
  (should (equal ecb-version "2.52"))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb.el" ecb-test-root-dir))
    (emacs-lisp-mode)
    (should (equal (lm-header "version") "2.53"))
    (should (equal (lm-header "package-requires") "((emacs \"29.1\"))"))
    (should (equal (lm-header "url") "https://github.com/ecb-org/ecb"))
    (should (string-match-p "Ryan Ware <ware@opensourceware.me>"
                            (lm-header "maintainer"))))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb-buffertab.el" ecb-test-root-dir))
    (emacs-lisp-mode)
    (should-not (lm-header "version")))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "COPYING" ecb-test-root-dir) nil 0 200)
    (goto-char (point-min))
    (should (looking-at-p "[[:space:]]*GNU GENERAL PUBLIC LICENSE")))
  ;; package.el reads the summary only when the first line uses `---'.
  (dolist (file '("ecb-semantic-wrapper.el" "ecb-semantic.el"))
    (with-temp-buffer
      (insert-file-contents (expand-file-name file ecb-test-root-dir))
      (emacs-lisp-mode)
      (should (lm-summary)))))

(ert-deftest ecb-sources-do-not-escape-plain-parentheses ()
  "Docstrings and the manual write parentheses without a backslash.
Emacs 29 does not need `\\(' at the start of a docstring line.
Regexp strings still use `\\\\(', and `?\\(' stays a character literal."
  (let ((files (append (directory-files ecb-test-root-dir t "\\`ecb.*\\.el\\'")
                       (list (expand-file-name "ecb.texi" ecb-test-root-dir)))))
    (dolist (file files)
      (with-temp-buffer
        (insert-file-contents file)
        (goto-char (point-min))
        (while (re-search-forward "\\\\[()]" nil t)
          (let ((before (char-before (match-beginning 0))))
            (unless (memq before '(?\\ ??))
              (ert-fail (format "%s:%d still escapes a parenthesis"
                                (file-name-nondirectory file)
                                (line-number-at-pos)))))))))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb-file-browser.el" ecb-test-root-dir))
    (should (search-forward "\"^\\\\(CVS" nil t)))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb-tree-buffer.el" ecb-test-root-dir))
    (should (search-forward "?\\(" nil t))
    (should (search-forward "?\\)" nil t))))

(ert-deftest ecb-activation-resets-selected-source-between-sessions ()
  "State selected in one session must not leak into the next activation."
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-window-sync)
    (should (ecb-path-selected-source)))
  ;; previous session is gone, fixture buffers killed; a fresh activation
  ;; starts from scratch
  (ecb-test-with-ecb _proj
    (should-not (ecb-path-selected-source))))

(ert-deftest ecb-minibuffer-completion-inserts-the-candidate ()
  "Minibuffer completion inserts the selected candidate while ECB is active.
Issue #10: completion help was displayed in the minibuffer window,
so the minibuffer was no longer active and the candidate was never
inserted.  The completion list also has to be filled; a unique
prefix can be inserted even when `*Completions*' stays empty.
https://github.com/ecb-org/ecb/issues/10"
  (require 'ert-x)
  (ecb-test-with-temp-project proj
    (ecb-test-prepare-frame)
    (setq default-directory (file-name-as-directory proj))
    (let ((ecb-source-path (list proj))
          (ecb-compile-window-height nil)
          (ecb-tip-of-the-day nil)
          (ecb-auto-compatibility-check nil)
          (ecb-version-check nil)
          (ecb-stealthy-tasks-delay 1000)
          (ecb-basic-buffer-sync-delay nil)
          (ecb-highlight-tag-with-point-delay nil)
          (ecb-split-edit-window-after-start nil)
          (ecb-clear-caches-before-activate t)
          (ecb-major-modes-show-or-hide '(nil))
          (ecb-layout-name "left8")
          (ecb-windows-width 0.25)
          (ecb-windows-height 0.33)
          (same nil)
          (completions nil))
      (unwind-protect
          (progn
            (ecb-activate)
            (should ecb-minor-mode)
            (let ((result
                   (minibuffer-with-setup-hook
                       (lambda ()
                         (minibuffer-completion-help)
                         (setq same
                               (eq (active-minibuffer-window)
                                   (get-buffer-window "*Completions*" 0)))
                         (setq completions
                               (and (get-buffer "*Completions*")
                                    (with-current-buffer "*Completions*"
                                      (buffer-string)))))
                     (ert-simulate-keys (listify-key-sequence "b\t\r")
                       (completing-read "Pick: " '("alpha" "beta"))))))
              (should (equal result "beta"))
              (should-not same)
              (should (string-match-p "alpha" completions))
              (should (string-match-p "beta" completions))
              (should-not (equal (buffer-name
                                  (window-buffer
                                   (car (ecb-canonical-edit-windows-list))))
                                 "*Completions*"))))
        (ecb-test-force-deactivate)))))

(provide 'ecb-test)
;;; ecb-test.el ends here
