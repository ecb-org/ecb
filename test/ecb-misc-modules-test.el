;;; ecb-misc-modules-test.el --- tests for the smaller ECB modules -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Claude:claude-fable-5-1
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Covers the modules that have little batch-testable surface of their
;; own: ecb-help, ecb-face, ecb-tod, ecb-speedbar (the non-semantic tag
;; helpers and the speedbar-integration advices), ecb-compatibility,
;; ecb-winman-support, ecb-create-layout
;; (pure helpers), ecb-buffertab, ecb-jde, ecb-eshell,
;; ecb-semantic-wrapper / ecb-cedet-wrapper and ecb-autogen.
;;
;; Modules that depend on third-party packages (jde, escreen, winring,
;; efc) are only checked for loadability and graceful degradation.

;;; Code:

(require 'ecb-test-helpers)
(require 'ediff)
(require 'eshell)
(require 'em-dirs)
(require 'em-hist)
(require 'ecb-buffertab)

;;; ----------------------------------------------------------------------
;;; Loadability of every shipped module
;;; ----------------------------------------------------------------------

(ert-deftest ecb-all-modules-are-loadable ()
  (dolist (feature '(ecb-util ecb-common-browser ecb-layout ecb-layout-defs
                     ecb-file-browser ecb-method-browser ecb-upgrade ecb-compilation
                     ecb-navigate ecb-cycle ecb-help ecb-face ecb-tod ecb-mode-line
                     ecb-compatibility ecb-winman-support ecb-create-layout
                     ecb-speedbar ecb-eshell ecb-symboldef ecb-analyse
                     ecb-semantic-wrapper ecb-cedet-wrapper ecb-semantic ecb-autogen
                     ecb-buffertab ecb))
    (should (featurep feature)))
  ;; ecb-jde is optional (needs JDEE) but must at least load
  (should (require 'ecb-jde nil t)))

;;; ----------------------------------------------------------------------
;;; ecb-help
;;; ----------------------------------------------------------------------

(ert-deftest ecb-help-problem-report-list-all-variables ()
  "The problem-report variable list includes ECB options and Emacs hooks.
Regression test: the list was built with `user-variable-p', which no
longer exists."
  (let ((vars (ecb-problem-report-list-all-variables)))
    (should (memq 'ecb-layout-name vars))
    (should (memq 'ecb-minor-mode vars))
    (should (memq 'post-command-hook vars))))

(ert-deftest ecb-help-problem-report-list-survives-a-second-call ()
  "Sorting the report variable lists must not mutate shared constants."
  (let ((first (ecb-problem-report-list-all-variables))
        (second (ecb-problem-report-list-all-variables)))
    (should (equal first second))
    (should (memq 'semantic-format-face-alist first))
    (should (memq 'speedbar-tag-hierarchy-method first))
    (should (memq 'ecb-minor-mode first))))

(defun ecb-help-test-submit-problem-report (reads confirm gh-path &optional gh-exit)
  "Call `ecb-submit-problem-report' with READS, CONFIRM, and GH-PATH.
GH-EXIT is the status `call-process' returns, defaulting to 0.
Return (GH-ARGS BROWSED MESSAGES BODY KILL)."
  (let ((gh-args nil)
        (gh-body nil)
        (browsed nil)
        (messages nil)
        (killed nil)
        (ecb-minor-mode t)
        (ecb-frame nil)
        (exit (or gh-exit 0))
        (saved-kill kill-ring))
    (unwind-protect
        (progn
          (setq kill-ring nil)
          (cl-letf (((symbol-function 'read-string)
                     (lambda (&rest _args) (pop reads)))
                    ((symbol-function 'y-or-n-p)
                     (lambda (&rest _args) confirm))
                    ((symbol-function 'executable-find)
                     (lambda (name)
                       (and (equal name "gh") gh-path)))
                    ((symbol-function 'call-process)
                     (lambda (program &rest args)
                       (setq gh-args (cons program args))
                       (let ((file (car (last args))))
                         (when (and (stringp file) (file-exists-p file))
                           (setq gh-body
                                 (with-temp-buffer
                                   (insert-file-contents file)
                                   (buffer-string)))))
                       (insert (if (eq exit 0)
                                   "https://github.com/ecb-org/ecb/issues/1\n"
                                 "authentication required\n"))
                       exit))
                    ((symbol-function 'browse-url)
                     (lambda (url) (setq browsed url)))
                    ((symbol-function 'message)
                     (lambda (fmt &rest args)
                       (push (apply #'format fmt args) messages)
                       nil))
                    ((symbol-function 'reporter-submit-bug-report)
                     (lambda (&rest _args) (error "mail report opened"))))
            (ecb-submit-problem-report)
            (setq killed (car kill-ring))))
      (setq kill-ring saved-kill))
    (list gh-args browsed messages gh-body killed)))

(ert-deftest ecb-submit-problem-report-files-with-gh-when-installed ()
  "An installed gh command files the report and does not open mail or a browser."
  (let ((result (ecb-help-test-submit-problem-report
                 '("ECB-test -- crash" "the layout breaks")
                 t "/usr/bin/gh")))
    (should (null (nth 1 result)))
    (should (member "--repo" (nth 0 result)))
    (should (member "ecb-org/ecb" (nth 0 result)))
    (should (member "--title" (nth 0 result)))
    (should (member "ECB-test -- crash" (nth 0 result)))
    (should (member "--body-file" (nth 0 result)))
    (should (cl-some (lambda (m) (string-match-p "Filed GitHub issue" m))
                     (nth 2 result)))))

(ert-deftest ecb-submit-problem-report-opens-browser-without-gh ()
  "Without gh, the command explains that and opens a new issue with the title filled in."
  (let ((result (ecb-help-test-submit-problem-report
                 '("ECB-test -- crash" "the layout breaks")
                 t nil)))
    (should (null (nth 0 result)))
    (should (string-match-p
             "https://github.com/ecb-org/ecb/issues/new\\?title="
             (nth 1 result)))
    (should (string-match-p "ECB-test" (nth 1 result)))
    (should (cl-some (lambda (m)
                       (and (string-match-p "gh is not installed" m)
                            (string-match-p "kill ring" m)))
                     (nth 2 result)))))

(ert-deftest ecb-submit-problem-report-does-not-file-when-declined ()
  "Declining the confirmation does not call gh or the browser."
  (let ((result (ecb-help-test-submit-problem-report
                 '("ECB-test -- crash" "the layout breaks")
                 nil "/usr/bin/gh")))
    (should (null (nth 0 result)))
    (should (null (nth 1 result)))))

(ert-deftest ecb-submit-problem-report-gh-body-contains-the-report ()
  "The file given to gh contains the description, versions, and variables."
  (let ((body (nth 3 (ecb-help-test-submit-problem-report
                      '("ECB-test -- crash" "the layout breaks")
                      t "/usr/bin/gh"))))
    (should (string-match-p "the layout breaks" body))
    (should (string-match-p (regexp-quote ecb-version) body))
    (should (string-match-p (regexp-quote emacs-version) body))
    (should (string-match-p
             (format "\\`ECB %s, JDEE [^\n]*, Emacs %s\n"
                     (regexp-quote ecb-version)
                     (regexp-quote emacs-version))
             body))
    (should-not (string-match-p "^max-specpdl-size:" body))
    (should-not (string-match-p "^ecb-max-specpdl-size-old:" body))
    (should (string-match-p "Variable values:" body))
    (should (string-match-p "ecb-layout-name:" body))))

(ert-deftest ecb-submit-problem-report-browser-copies-body-to-kill-ring ()
  "Without gh, the kill ring holds the same report the browser cannot carry."
  (let ((result (ecb-help-test-submit-problem-report
                 '("ECB-test -- crash" "secret path")
                 t nil)))
    (should (string-match-p "secret path" (nth 4 result)))
    (should (string-match-p "Variable values:" (nth 4 result)))
    (should (string-match-p (regexp-quote emacs-version) (nth 4 result)))))

(ert-deftest ecb-problem-report-url-encodes-title ()
  "A title with a space or ampersand is percent-encoded in the issue URL."
  (should (string=
           (ecb-problem-report-new-issue-url "A & B")
           "https://github.com/ecb-org/ecb/issues/new?title=A%20%26%20B")))

(ert-deftest ecb-submit-problem-report-falls-back-when-gh-fails ()
  "A failing gh command opens the browser and says the filing failed."
  (let ((result (ecb-help-test-submit-problem-report
                 '("ECB-test -- crash" "the layout breaks")
                 t "/usr/bin/gh"
                 1)))
    (should (nth 0 result))
    (should (string-match-p "issues/new\\?title=" (nth 1 result)))
    (should (cl-some (lambda (m)
                       (string-match-p "could not file the issue" m))
                     (nth 2 result)))
    (should (string-match-p "the layout breaks" (nth 4 result)))))

(ert-deftest ecb-problem-report-truncate-limits-body ()
  "A short report is unchanged, and a long one is cut to the GitHub limit."
  (should (string= (ecb-problem-report-truncate "short") "short"))
  (let ((exact (make-string ecb-problem-report-body-limit ?b)))
    (should (string= (ecb-problem-report-truncate exact) exact)))
  (let ((out (ecb-problem-report-truncate
              (make-string (1+ ecb-problem-report-body-limit) ?a))))
    (should (<= (length out) ecb-problem-report-body-limit))
    (should (string-suffix-p
             "[Report truncated to fit GitHub's issue body limit.]\n"
             out))))

(ert-deftest ecb-help-problem-report-post-hook-appends-messages ()
  (with-temp-buffer
    (insert "report body\n")
    (cl-letf (((symbol-function 'ecb-buffer-obj)
               (lambda (name) (get-buffer name))))
      (ecb-problem-report-post-hook))
    (should (string-match-p "report body" (buffer-string)))
    ;; the *Messages* content is appended after the body
    (should (string-match-p "Messages" (buffer-string)))))

(ert-deftest ecb-help-docs-say-info-manual-is-built ()
  "The install docs say to build info-help, and do not claim it ships.
Issue #30: README and the manual said the distribution already
contained info-help. A checkout does not. `make online-help' builds
it.
https://github.com/ecb-org/ecb/issues/30"
  (dolist (file '("README" "ecb.texi"))
    (with-temp-buffer
      (insert-file-contents (expand-file-name file ecb-test-root-dir))
      (should (string-match-p "make online-help" (buffer-string)))
      (should (string-match-p "info-help/ecb\\.info" (buffer-string)))
      (should-not (string-match-p "distribution contains a subdirectory"
                                  (buffer-string))))))

(ert-deftest ecb-help-info-handles-missing-file ()
  (let ((called nil))
    (cl-letf (((symbol-function 'info) (lambda (file) (setq called file))))
      (let ((err (should-error (ecb-info "/no/such/ecb.info"))))
        (should (string-match-p "make online-help"
                                (error-message-string err))))
      (should (null (ecb-info "/no/such/ecb.info" t)))
      (should (null called))
      (should (ecb-info (expand-file-name "ecb-util.el" ecb-test-root-dir)))
      (should called))))

(ert-deftest ecb-browse-html-file-uses-new-window-flag ()
  "HTML help passes `browse-url-new-window-flag' to `browse-url'.
`browse-url-new-window-p' was the Emacs 20 and XEmacs name."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb-help.el" ecb-test-root-dir))
    (should-not (string-match-p "browse-url-new-window-p" (buffer-string))))
  (require 'browse-url)
  (let ((html (make-temp-file "ecb-help" nil ".html"))
        (got nil))
    (unwind-protect
        (cl-letf (((symbol-function 'browse-url)
                   (lambda (url &optional new-window)
                     (setq got (list url new-window)))))
          (should (ecb-browse-html-file html))
          (should (equal got (list (concat "file://" html)
                                   browse-url-new-window-flag))))
      (delete-file html))))

(ert-deftest ecb-help-show-help-dispatches-format ()
  (let ((info-called nil) (html-called nil))
    (cl-letf (((symbol-function 'ecb-info)
               (lambda (f &rest _) (setq info-called f)))
              ((symbol-function 'ecb-browse-html-file)
               (lambda (f &rest _) (setq html-called f))))
      (let ((ecb-show-help-format 'info))
        (ecb-show-help)
        (should (string-match-p "ecb\\.info\\'" info-called)))
      (let ((ecb-show-help-format 'html))
        (ecb-show-help)
        (should (string-match-p "ecb\\.html\\'" html-called))))))

;;; ----------------------------------------------------------------------
;;; ecb-face
;;; ----------------------------------------------------------------------

(ert-deftest ecb-face-default-builds-display-specs ()
  (let ((spec (ecb-face-default 1.2 t nil nil "black" "white" "gray" "dimgray")))
    (should (= (length spec) 3))
    (should (equal (car (nth 0 spec)) '((class color) (background light))))
    (should (equal (car (nth 1 spec)) '((class color) (background dark))))
    (should (eq (car (nth 2 spec)) t))
    (let ((light (cadr (nth 0 spec))))
      (should (equal (plist-get light :height) 1.2))
      (should (eq (plist-get light :weight) 'bold))
      (should (null (plist-get light :slant)))
      (should (equal (plist-get light :foreground) "black"))
      (should (equal (plist-get light :background) "gray")))
    (should (equal (plist-get (cadr (nth 1 spec)) :foreground) "white"))))

(ert-deftest ecb-face-default-does-not-inherit-and-override ()
  "A display spec is either `:inherit' or explicit attributes.
Height 1 with an inherit face and no other attributes is inherit
alone. A color keeps the color and does not also inherit."
  (let ((pure (ecb-face-default 1.0 nil nil 'ecb-default-general-face))
        (colored (ecb-face-default nil nil nil 'ecb-default-general-face
                                   "grey" "gray")))
    (dolist (entry pure)
      (should (equal (cadr entry) '(:inherit ecb-default-general-face))))
    (dolist (entry colored)
      (let ((plist (cadr entry)))
        (should-not (plist-get plist :inherit))
        (when (equal (car entry) '((class color) (background light)))
          (should (equal (plist-get plist :foreground) "grey")))))))

(ert-deftest ecb-sources-general-face-has-one-customize-type ()
  "The sources general face option has one radio type, like the other buffers."
  (require 'ecb-face)
  (let ((types
         (with-temp-buffer
           (insert-file-contents
            (expand-file-name "ecb-face.el" ecb-test-root-dir))
           (goto-char (point-min))
           (re-search-forward "^(defcustom ecb-sources-general-face ")
           (goto-char (match-beginning 0))
             (let ((form (read (current-buffer)))
                 (found nil))
             (while form
               (when (eq (car form) :type)
                 (let ((value (cadr form)))
                   (push (if (eq (car-safe value) 'quote)
                             (cadr value)
                           value)
                         found)))
               (setq form (cdr form)))
             (nreverse found)))))
    (should (equal types
                   '((radio (const :tag "Use ecb-default-general-face"
                                   :value ecb-default-general-face)
                            (face :tag "Special face"
                                  :value ecb-sources-general-face)))))
    (should (equal (get 'ecb-sources-general-face 'custom-type)
                   (car types)))))

(ert-deftest ecb-face-all-faces-defined-and-options-point-to-faces ()
  (dolist (face '(ecb-default-general-face ecb-default-highlight-face
                  ecb-directory-face ecb-source-face ecb-method-face ecb-history-face
                  ecb-tag-header-face ecb-tree-guide-line-face ecb-bucket-node-face
                  ecb-mode-line-prefix-face ecb-mode-line-data-face ecb-mode-line-win-nr-face
                  ecb-method-non-semantic-face ecb-type-tag-class-face
                  ecb-type-tag-struct-face ecb-symboldef-symbol-face
                  ecb-analyse-general-face ecb-analyse-face))
    (should (facep face)))
  ;; every *-face option holds a defined face (or nil)
  (mapatoms
   (lambda (sym)
     (when (and (string-match-p "\\`ecb-.*-face\\'" (symbol-name sym))
                (get sym 'custom-type)
                (boundp sym))
       (let ((val (symbol-value sym)))
         (when (and val (not (eq val 'use-font-lock-face)))
           (should (facep val))))))))

(ert-deftest ecb-merge-face-into-text-preserves-text ()
  (let ((text (propertize "abc" 'face 'italic)))
    (should (eq (ecb-merge-face-into-text text nil) text))
    (should (null (ecb-merge-face-into-text nil 'bold)))
    (should (equal (ecb-merge-face-into-text text 'bold) "abc"))))

;;; ----------------------------------------------------------------------
;;; ecb-tod
;;; ----------------------------------------------------------------------

(defmacro ecb-tod-test-with-file (&rest body)
  "Run BODY with `ecb-tip-of-the-day-file' pointing at a temp file."
  (declare (indent 0) (debug t))
  `(ecb-test-with-temp-dir dir
     (let ((ecb-tip-of-the-day-file (expand-file-name "tod.el" dir)))
       ,@body)))

(ert-deftest ecb-tod-move-cursor-writes-and-wraps ()
  (ecb-tod-test-with-file
    (ecb-tod-move-cursor 0)
    (should (file-exists-p ecb-tip-of-the-day-file))
    (load-file ecb-tip-of-the-day-file)
    (should (= ecb-tod-cursor 1))
    (ecb-tod-move-cursor (1- (length ecb-tod-tip-list)))
    (load-file ecb-tip-of-the-day-file)
    (should (= ecb-tod-cursor 0))))

(ert-deftest ecb-show-tip-of-the-day-shows-and-advances ()
  (ecb-tod-test-with-file
    (let ((shown nil))
      (cl-letf (((symbol-function 'ecb-message-box)
                 (lambda (msg &rest _) (setq shown msg) t)))
        (let ((ecb-tip-of-the-day nil))
          (ecb-show-tip-of-the-day)
          (should (null shown)))
        (let ((ecb-tip-of-the-day t))
          (ecb-show-tip-of-the-day)
          (should (equal shown (nth 0 ecb-tod-tip-list)))
          (ecb-show-tip-of-the-day)
          (should (equal shown (nth 1 ecb-tod-tip-list))))))))

(ert-deftest ecb-tod-tips-are-non-empty-strings ()
  (should (> (length ecb-tod-tip-list) 10))
  (dolist (tip ecb-tod-tip-list)
    (should (stringp tip))
    (should (> (length tip) 0))))

;;; ----------------------------------------------------------------------
;;; ecb-speedbar (non-semantic tag helpers)
;;; ----------------------------------------------------------------------

(ert-deftest ecb-speedbar-decorate-tag ()
  (let ((txt (ecb-speedbar-decorate-tag '("name" . 10) 'bold)))
    (should (equal txt "name"))
    (should (eq (get-text-property 0 'face txt) 'bold)))
  (should (null (ecb-speedbar-decorate-tag '(42 . 10) 'bold))))

(ert-deftest ecb-speedbar-generic-list-types-use-the-ecb-prefix ()
  "The non-semantic tree matches Speedbar's list shapes under `ecb-' names."
  (require 'cl-lib)
  (should (cl-typep '("flat" . 10) 'ecb-speedbar-generic-list-tag))
  (should (cl-typep '("group" ("g-a" . 20)) 'ecb-speedbar-generic-list-group))
  (should (cl-typep '("posgroup" 40 ("p-a" . 50))
                    'ecb-speedbar-generic-list-positioned-group))
  (should-not (cl-typep '("flat" . 10) 'ecb-speedbar-generic-list-group)))

(ert-deftest ecb-create-non-semantic-tree-builds-nodes ()
  (let ((root (ecb-tree-node-new-root)))
    (ecb-create-non-semantic-tree
     root
     '(("flat" . 10)
       ("group" ("g-a" . 20) ("g-b" . 30))
       ("posgroup" 40 ("p-a" . 50))))
    (let ((children (ecb-tree-node->children root)))
      (should (equal (mapcar #'ecb-tree-node->name children) '("flat" "group" "posgroup")))
      ;; a flat tag carries a speedbar-generated semantic tag
      (should (ecb-speedbar-sb-tag-p (ecb-tree-node->data (nth 0 children))))
      (should (equal (semantic-tag-name (ecb-tree-node->data (nth 0 children))) "flat"))
      ;; a plain group has no data but children
      (should (null (ecb-tree-node->data (nth 1 children))))
      (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children (nth 1 children)))
                     '("g-a" "g-b")))
      ;; a positioned group has data and children
      (should (ecb-speedbar-sb-tag-p (ecb-tree-node->data (nth 2 children))))
      (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children (nth 2 children)))
                     '("p-a"))))))

(ert-deftest ecb-create-non-semantic-tree-rejects-malformed ()
  (should-error (ecb-create-non-semantic-tree (ecb-tree-node-new-root) '(42))))

(ert-deftest ecb-create-non-semantic-tree-initial-expand-option ()
  (with-temp-buffer
    (fundamental-mode)
    (let ((ecb-non-semantic-methods-initial-expand '(fundamental-mode)))
      (let ((root (ecb-tree-node-new-root)))
        (ecb-create-non-semantic-tree root '(("group" ("a" . 1))))
        (should (ecb-tree-node->expanded (car (ecb-tree-node->children root))))))
    (let ((ecb-non-semantic-methods-initial-expand nil))
      (let ((root (ecb-tree-node-new-root)))
        (ecb-create-non-semantic-tree root '(("group" ("a" . 1))))
        (should-not (ecb-tree-node->expanded (car (ecb-tree-node->children root))))))))

(ert-deftest ecb-get-tags-for-non-semantic-files-with-grouped-imenu ()
  "A grouped imenu index is returned as-is, without regrouping.
Regression test: `cl-return' used to sit in a plain `dolist', so this
index threw out of `ecb-get-tags-for-non-semantic-files'."
  (ecb-test-with-temp-project proj
    (with-current-buffer (find-file-noselect (expand-file-name "README.txt" proj))
      (unwind-protect
          (let ((ecb-non-semantic-exclude-modes nil))
            (setq-local imenu-create-index-function
                        (lambda () '(("Group" ("one" . 1) ("two" . 5)) ("flat" . 9))))
            (should (equal (mapcar #'car (ecb-get-tags-for-non-semantic-files))
                           '("Group" "flat"))))
        (kill-buffer)))))

(ert-deftest ecb-get-tags-for-non-semantic-files-flat-imenu ()
  (ecb-test-with-temp-project proj
    (with-current-buffer (find-file-noselect (expand-file-name "README.txt" proj))
      (unwind-protect
          (let ((ecb-non-semantic-exclude-modes nil))
            (setq-local imenu-create-index-function
                        (lambda () '(("alpha" . 1) ("beta" . 5))))
            (should (equal (mapcar #'car (ecb-get-tags-for-non-semantic-files))
                           '("alpha" "beta")))
            ;; excluded mode -> nil
            (let ((ecb-non-semantic-exclude-modes '(text-mode)))
              (should (null (ecb-get-tags-for-non-semantic-files)))))
        (kill-buffer)))))

(ert-deftest ecb-speedbar-active-p-without-speedbar ()
  (should-not (ecb-speedbar-active-p)))

;;; ----------------------------------------------------------------------
;;; ecb-speedbar advices
;;; ----------------------------------------------------------------------

(defconst ecb-speedbar-test-adviced-functions
  '(speedbar-click speedbar-frame-mode speedbar-get-focus
    dframe-mouse-set-point dframe-select-attached-frame)
  "Functions advised while the ECB speedbar integration is active.")

(defun ecb-speedbar-test-mouse-event (&optional position)
  "A mouse event at POSITION, or point, in the selected window.
Batch Emacs has no display positions, so this builds the posn list
`mouse-set-point' reads instead of calling `posn-at-point'."
  (let ((pos (or position (point))))
    (list 'down-mouse-1
          (list (selected-window) pos (cons 0 0) 0 nil pos))))

(defun ecb-speedbar-test-show-item (directory name)
  "Show a speedbar line for NAME in DIRECTORY and leave point on it.
`speedbar-line-file' reads the `speedbar-text' property, not the
visible text."
  (select-window (get-buffer-window ecb-speedbar-buffer-name))
  (setq default-directory (file-name-as-directory directory))
  (let ((inhibit-read-only t))
    (goto-char (point-max))
    (unless (bolp) (insert "\n"))
    (insert "0: [+] ")
    (let ((beg (point)))
      (insert name)
      (put-text-property beg (point) 'speedbar-text name))
    (insert "\n")
    (forward-line -1)
    (beginning-of-line))
  (should (equal (speedbar-line-file)
                 (concat (file-name-as-directory directory) name))))

(defun ecb-speedbar-test-remember-edit-window ()
  "Point the attached-frame helpers at the current edit window."
  (ecb-select-edit-window)
  (setq ecb-last-edit-window-with-point (selected-window)
        ecb-last-source-buffer (current-buffer)))

(ert-deftest ecb-speedbar-advices-follow-speedbar-activation ()
  "The speedbar advices turn on with a speedbar layout and off again after."
  (ecb-test-with-ecb _proj
    (dolist (fn ecb-speedbar-test-adviced-functions)
      (should-not (ecb-test-advised-p fn)))
    (ecb-layout-switch "left-dir-plus-speedbar")
    (dolist (fn ecb-speedbar-test-adviced-functions)
      (should (ecb-test-advised-p fn))))
  (dolist (fn ecb-speedbar-test-adviced-functions)
    (should-not (ecb-test-advised-p fn))))

(ert-deftest ecb-speedbar-get-focus-toggles-speedbar-and-edit-window ()
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-select-edit-window)
    (let (ran)
      (cl-letf (((symbol-function 'dframe-get-focus)
                 (lambda (&rest _) (setq ran t))))
        (speedbar-get-focus)
        (should-not ran)
        (should (equal (buffer-name) ecb-speedbar-buffer-name))
        (speedbar-get-focus)
        (should-not ran)
        (should (ecb-point-in-edit-window-number))))))

(ert-deftest ecb-speedbar-get-focus-not-ecb-runs-original ()
  (ecb-test-with-ecb _proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-select-edit-window)
    (let ((ecb-minor-mode nil)
          (ran nil))
      (cl-letf (((symbol-function 'dframe-get-focus)
                 (lambda (&rest _) (setq ran t)))
                ((symbol-function 'speedbar-timer-fn) #'ignore)
                ((symbol-function 'speedbar-reset-scanners) #'ignore))
        (speedbar-get-focus)
        (should ran)
        (should (ecb-point-in-edit-window-number))))))

(ert-deftest ecb-speedbar-frame-mode-is-disabled-while-ecb-active ()
  "A Lisp call is silent. A command invocation explains that it did nothing."
  (ecb-test-with-ecb _proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (let ((frames (frame-list))
          (ran nil)
          (msgs nil))
      (cl-letf (((symbol-function 'dframe-frame-mode)
                 (lambda (&rest _) (setq ran t)))
                ((symbol-function 'message)
                 (lambda (fmt &rest args)
                   (push (apply #'format fmt args) msgs))))
        (speedbar-frame-mode)
        (should-not ran)
        (should-not msgs)
        (call-interactively #'speedbar-frame-mode)
        (should-not ran)
        (should (cl-some (lambda (m)
                           (string-match-p
                            "takes no effect when running within ECB" m))
                         msgs))
        (should (equal (frame-list) frames))
        (should (eq speedbar-frame ecb-frame))))))

(ert-deftest ecb-speedbar-frame-mode-not-ecb-runs-original ()
  (ecb-test-with-ecb _proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (let ((ecb-minor-mode nil)
          (ran nil))
      (cl-letf (((symbol-function 'dframe-frame-mode)
                 (lambda (&rest _)
                   (setq ran t)
                   (setq speedbar-frame nil))))
        (speedbar-frame-mode)
        (should ran)))))

(ert-deftest ecb-speedbar-click-on-file-selects-edit-window ()
  (ecb-test-with-ecb proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-speedbar-test-show-item (expand-file-name "src" proj) "alpha.el")
    (speedbar-click (ecb-speedbar-test-mouse-event))
    (should (ecb-point-in-edit-window-number))))

(ert-deftest ecb-speedbar-click-on-directory-stays-in-speedbar ()
  (ecb-test-with-ecb proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-speedbar-test-show-item proj "src")
    (let ((speedbar (selected-window)))
      (speedbar-click (ecb-speedbar-test-mouse-event))
      (should (eq (selected-window) speedbar)))))

(ert-deftest ecb-speedbar-click-not-ecb-does-not-select-edit-window ()
  (ecb-test-with-ecb proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-speedbar-test-show-item (expand-file-name "src" proj) "alpha.el")
    (let ((ecb-minor-mode nil)
          (speedbar (selected-window)))
      (speedbar-click (ecb-speedbar-test-mouse-event))
      (should (eq (selected-window) speedbar)))))

(ert-deftest ecb-speedbar-mouse-set-point-follows-the-event ()
  "Without an image click the advice does what `mouse-set-point' does."
  (ecb-test-with-ecb _proj
    (ecb-layout-switch "left-dir-plus-speedbar")
    (select-window (get-buffer-window ecb-speedbar-buffer-name))
    (let ((inhibit-read-only t))
      (goto-char (point-max))
      (insert "\n0123456789abcdef\n")
      (goto-char (1- (point))))
    (let ((target (point))
          (event (ecb-speedbar-test-mouse-event)))
      (goto-char (point-min))
      (dframe-mouse-set-point event)
      (should (= (point) target)))))

(ert-deftest ecb-xemacs-only-comments-are-gone ()
  "Comments that only describe XEmacs behavior are gone.
The handle-image skip still records the XEmacs display bug, because
that branch still runs. The upgrade news keeps its historical note.
https://github.com/ecb-org/ecb/issues/107"
  (dolist (file '("ecb.el" "ecb-layout.el" "ecb-tree-buffer.el" "ecb-util.el"
                  "ecb-method-browser.el" "ecb-common-browser.el"
                  "ecb-file-browser.el" "ecb-compatibility.el" "ecb-help.el"
                  "ecb-upgrade.el"))
    (with-temp-buffer
      (insert-file-contents (expand-file-name file ecb-test-root-dir))
      (dolist (phrase '("only used for xemacs"
                        "XEmacs-sideeffect"
                        "tree-buffer-create-menu-xemacs"
                        "ecb-tree-buffer-create-menu-xemacs"
                        "max-lisp-eval-depth exceeded"
                        "vc-cvs-status"))
        (should-not (search-forward phrase nil t)))))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb-tree-buffer.el" ecb-test-root-dir))
    (should (search-forward "not able to display adjacent images" nil t)))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ecb.texi" ecb-test-root-dir))
    (should-not (search-forward "ECB as XEmacs-package" nil t))
    (should-not (search-forward "tree-buffer-enable-xemacs-image-bug-hack" nil t))
    (should-not (search-forward "ecb-tree-buffer-enable-xemacs-image-bug-hack" nil t))))

(ert-deftest ecb-speedbar-mouse-set-point-ignores-xemacs-glyph-functions ()
  "Image clicks follow the event. The XEmacs glyph branch is gone."
  (ecb-test-with-ecb _proj
    (ecb-select-edit-window)
    (insert "0123456789abcdef")
    (goto-char (point-min))
    (cl-letf (((symbol-function 'event-over-glyph-p) (lambda (_) t))
              ((symbol-function 'event-glyph-extent) (lambda (_) 'ext))
              ((symbol-function 'extent-end-position) (lambda (_) 8)))
      ;; advice is off in a layout without speedbar: the event position wins
      (dframe-mouse-set-point (ecb-speedbar-test-mouse-event))
      (should (= (point) (point-min)))
      (ecb-layout-switch "left-dir-plus-speedbar")
      (ecb-select-edit-window)
      (goto-char (point-min))
      ;; advice on: still the event position, not an extent end
      (dframe-mouse-set-point (ecb-speedbar-test-mouse-event))
      (should (= (point) (point-min))))))

(ert-deftest ecb-speedbar-attached-frame-advice-skips-when-hook-variable-exists ()
  "On Emacs the hook variable exists, so the after-advice does nothing.
The hook ECB installed is what selects the edit window."
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-speedbar-test-remember-edit-window)
    (let ((edit (selected-window)))
      (select-window (get-buffer-window ecb-speedbar-buffer-name))
      (remove-hook 'dframe-after-select-attached-frame-hook
                   'ecb-speedbar-dframe-select-attached-window)
      (unwind-protect
          (progn
            (dframe-select-attached-frame)
            (should (eq (selected-window)
                        (get-buffer-window ecb-speedbar-buffer-name))))
        (add-hook 'dframe-after-select-attached-frame-hook
                  'ecb-speedbar-dframe-select-attached-window))
      (dframe-select-attached-frame)
      (should (eq (selected-window) edit)))))

(ert-deftest ecb-speedbar-attached-frame-advice-selects-edit-window-without-hook ()
  "The after-advice is the fallback for an Emacs that has no such hook."
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-layout-switch "left-dir-plus-speedbar")
    (ecb-speedbar-test-remember-edit-window)
    (let ((edit (selected-window))
          (saved dframe-after-select-attached-frame-hook))
      (select-window (get-buffer-window ecb-speedbar-buffer-name))
      (unwind-protect
          (progn
            (makunbound 'dframe-after-select-attached-frame-hook)
            (dframe-select-attached-frame)
            (should (eq (selected-window) edit)))
        (setq dframe-after-select-attached-frame-hook saved)))))

;;; ----------------------------------------------------------------------
;;; ecb-compatibility
;;; ----------------------------------------------------------------------

(ert-deftest ecb-compatibility-advices-enabled-with-ecb ()
  (should (assq 'ecb-compatibility-advices ecb-adviced-function-sets))
  (ecb-test-with-ecb proj
    (ignore proj)
    (should (ecb-test-advised-p 'bs-show)))
  (should-not (ecb-test-advised-p 'bs-show)))

(ert-deftest ecb-ad-with-originals-restores-definitions ()
  (defun ecb-misc-test-orig () 'orig)
  (unwind-protect
      (progn
        (should (eq (ecb-ad-with-originals (ecb-misc-test-orig)
                      (fset 'ecb-misc-test-orig (lambda () 'changed))
                      (ecb-misc-test-orig))
                    'changed))
        ;; definition restored on exit
        (should (eq (ecb-misc-test-orig) 'orig))
        ;; unknown functions are tolerated
        (should (eq (ecb-ad-with-originals (ecb-misc-test-no-such-fn) 'ok) 'ok)))
    (fmakunbound 'ecb-misc-test-orig)))

(ert-deftest ecb-ediff-compatibility-hooks ()
  (let ((ediff-before-setup-hook nil)
        (ediff-quit-hook nil))
    (ecb-activate-ediff-compatibility)
    (should (memq 'ecb-ediff-before-setup-hook ediff-before-setup-hook))
    (ecb-deactivate-ediff-compatibility)
    (should-not (memq 'ecb-ediff-before-setup-hook ediff-before-setup-hook))))

(ert-deftest ecb-ediff-quit-hook-restores-window-config ()
  (ecb-test-with-ecb proj
    (ignore proj)
    (let ((ecb-run-ediff-in-ecb-frame t)
          (ecb-before-ediff-window-config nil))
      (ecb-ediff-before-setup-hook)
      (should ecb-before-ediff-window-config)
      (ecb-maximize-window-methods)
      (should (= (length (ecb-test-visible-ecb-buffers)) 1))
      (cl-letf (((symbol-function 'y-or-n-p) (lambda (&rest _) t)))
        (ecb-ediff-quit-hook))
      (should (> (length (ecb-test-visible-ecb-buffers)) 1))
      (should (null ecb-before-ediff-window-config)))))

;;; ----------------------------------------------------------------------
;;; ecb-winman-support
;;; ----------------------------------------------------------------------

(ert-deftest ecb-winman-advice-sets-exist ()
  (should (assq 'ecb-winman-escreen-adviced-functions ecb-adviced-function-sets))
  (should (assq 'ecb-winman-winring-adviced-functions ecb-adviced-function-sets))
  (should (assq 'ecb-winman-not-supported-function-advices ecb-adviced-function-sets)))

;; escreen and winring are not part of Emacs. These stubs exist only so the
;; advices can be enabled and called. A real library is left untouched.
(defvar ecb-winman-test-escreen-saved nil)
(defvar ecb-winman-test-winring-name nil)
(defvar ecb-winman-test-duplicate-ran nil)
(defvar ecb-winman-test-restore-ran nil)
(defvar ecb-winman-test-save-ran nil)
(defvar ecb-winman-test-initialized nil)
(unless (fboundp 'escreen-save-current-screen-configuration)
  (defun escreen-save-current-screen-configuration ()
    (setq ecb-winman-test-escreen-saved t)))
(unless (fboundp 'winring-name-of-current)
  (defun winring-name-of-current ()
    ecb-winman-test-winring-name))
(unless (fboundp 'winring-set-name)
  (defun winring-set-name (name &optional _frame)
    (setq ecb-winman-test-winring-name name)))
(unless (fboundp 'winring-duplicate-configuration)
  (defun winring-duplicate-configuration ()
    (setq ecb-winman-test-duplicate-ran t)))
(unless (fboundp 'winring-restore-configuration)
  (defun winring-restore-configuration ()
    (setq ecb-winman-test-restore-ran t)))
(unless (fboundp 'winring-save-current-configuration)
  (defun winring-save-current-configuration ()
    (setq ecb-winman-test-save-ran t)))
(unless (fboundp 'winring-initialize)
  (defun winring-initialize ()
    (setq ecb-winman-test-initialized t)))

(defun ecb-winman-test-error-text (fn)
  "Signal text from calling FN, or nil when FN returns."
  (condition-case err
      (progn (funcall fn) nil)
    (error (error-message-string err))))

(ert-deftest ecb-winman-winner-blocks-commands-in-the-ecb-frame ()
  "winner commands signal in the ECB frame and stay blocked after deactivation.
The set is permanent, so deactivation does not remove the advice."
  (require 'winner)
  (ecb-disable-advices 'ecb-winman-not-supported-function-advices t)
  (dolist (fn '(winner-mode winner-redo winner-undo))
    (should-not (ecb-test-advised-p fn)))
  (should (string-match-p "Winner mode is turned off"
                          (ecb-winman-test-error-text 'winner-undo)))
  (ecb-test-with-ecb _proj
    (dolist (fn '(winner-mode winner-redo winner-undo))
      (should (ecb-test-advised-p fn))
      (should (string-match-p "use winner-mode functions"
                              (ecb-winman-test-error-text fn))))
    (should-not winner-mode))
  (should (ecb-test-advised-p 'winner-undo))
  (should (string-match-p "use winner-mode functions"
                          (ecb-winman-test-error-text 'winner-undo))))

(ert-deftest ecb-winman-winner-runs-original-off-the-ecb-frame ()
  (require 'winner)
  (ecb-test-with-ecb _proj
    (let ((ecb-frame nil))
      ;; These are winner's own messages. The ECB refusal did not run.
      (should (string-match-p "Winner mode is turned off"
                              (ecb-winman-test-error-text 'winner-undo)))
      (should (string-match-p "not a .*winner-undo"
                              (ecb-winman-test-error-text 'winner-redo))))))

(ert-deftest ecb-winman-escreen-save-deactivates-ecb ()
  (ecb-test-with-ecb _proj
    (setq ecb-winman-test-escreen-saved nil)
    (ecb-enable-advices 'ecb-winman-escreen-adviced-functions)
    (unwind-protect
        (progn
          (escreen-save-current-screen-configuration)
          (should-not ecb-minor-mode)
          (should ecb-winman-test-escreen-saved))
      (ecb-disable-advices 'ecb-winman-escreen-adviced-functions t))))

(ert-deftest ecb-winman-escreen-save-leaves-ecb-off-its-frame ()
  (ecb-test-with-ecb _proj
    (setq ecb-winman-test-escreen-saved nil)
    (ecb-enable-advices 'ecb-winman-escreen-adviced-functions)
    (unwind-protect
        (let ((ecb-frame nil))
          (escreen-save-current-screen-configuration)
          (should ecb-minor-mode)
          (should ecb-winman-test-escreen-saved))
      (ecb-disable-advices 'ecb-winman-escreen-adviced-functions t))))

(ert-deftest ecb-winman-escreen-goto-hook-activates-the-ecb-screen ()
  (ecb-test-with-ecb _proj
    (ecb-deactivate)
    (should-not ecb-minor-mode)
    (setq escreen-current-screen-number (1+ ecb-winman-escreen-number))
    (ecb-winman-escreen-goto-escreen-hook)
    (should-not ecb-minor-mode)
    (setq escreen-current-screen-number ecb-winman-escreen-number)
    (ecb-winman-escreen-goto-escreen-hook)
    (should ecb-minor-mode)))

(defun ecb-winman-test-with-winring (body)
  "Enable the winring advices around BODY and then force them off."
  (setq ecb-winman-test-winring-name nil
        ecb-winman-test-duplicate-ran nil
        ecb-winman-test-restore-ran nil
        ecb-winman-test-save-ran nil
        ecb-winman-test-initialized nil
        ecb-winman-winring-ecb-frame nil)
  (ecb-enable-advices 'ecb-winman-winring-adviced-functions)
  (unwind-protect
      (funcall body)
    (ecb-disable-advices 'ecb-winman-winring-adviced-functions t)))

(ert-deftest ecb-winman-winring-set-name-activates-ecb ()
  (ecb-test-with-ecb _proj
    (ecb-winman-test-with-winring
     (lambda ()
       (ecb-deactivate)
       (should-not ecb-minor-mode)
       (winring-set-name ecb-winman-winring-name)
       (should ecb-minor-mode)
       (should (eq ecb-winman-winring-ecb-frame (selected-frame)))
       (ecb-deactivate)
       (setq ecb-winman-test-winring-name "other")
       (winring-set-name "other")
       (should-not ecb-minor-mode)))))

(ert-deftest ecb-winman-winring-duplicate-rejects-the-ecb-configuration ()
  (ecb-test-with-ecb _proj
    (ecb-winman-test-with-winring
     (lambda ()
       (setq ecb-winman-test-winring-name ecb-winman-winring-name)
       (should (string-match-p "can not be duplicated"
                               (ecb-winman-test-error-text
                                'winring-duplicate-configuration)))
       (should-not ecb-winman-test-duplicate-ran)
       (setq ecb-winman-test-winring-name "other")
       (winring-duplicate-configuration)
       (should ecb-winman-test-duplicate-ran)))))

(ert-deftest ecb-winman-winring-restore-deactivates-ecb ()
  (ecb-test-with-ecb _proj
    (ecb-winman-test-with-winring
     (lambda ()
       (setq ecb-winman-test-winring-name ecb-winman-winring-name)
       (winring-restore-configuration)
       (should-not ecb-minor-mode)
       (should ecb-winman-test-restore-ran)))))

(ert-deftest ecb-winman-winring-save-deactivates-ecb-on-its-frame ()
  (ecb-test-with-ecb _proj
    (ecb-winman-test-with-winring
     (lambda ()
       (winring-save-current-configuration)
       (should-not ecb-minor-mode)
       (should ecb-winman-test-save-ran)
       (ecb-activate)
       (setq ecb-winman-test-save-ran nil)
       (let ((ecb-frame nil))
         (winring-save-current-configuration)
         (should ecb-minor-mode)
         (should ecb-winman-test-save-ran))))))

(ert-deftest ecb-winman-winring-initialize-names-the-ecb-configuration ()
  (ecb-test-with-ecb _proj
    (ecb-winman-test-with-winring
     (lambda ()
       (winring-initialize)
       (should ecb-winman-test-initialized)
       (should (equal ecb-winman-test-winring-name ecb-winman-winring-name))
       (should (eq ecb-winman-winring-ecb-frame (selected-frame)))
       (should ecb-minor-mode)))))

(ert-deftest ecb-winman-enable-without-library-errors-cleanly ()
  (cl-letf (((symbol-function 'locate-library) (lambda (&rest _) nil)))
    (should-error (ecb-winman-escreen-enable-support))
    (should-error (ecb-winman-winring-enable-support)))
  ;; disabling is always safe
  (ecb-winman-escreen-disable-support)
  (ecb-winman-winring-disable-support)
  (should-not (ecb-test-advised-p 'escreen-save-current-screen-configuration)))

;;; ----------------------------------------------------------------------
;;; ecb-create-layout (pure helpers)
;;; ----------------------------------------------------------------------

(ert-deftest ecb-create-layout-buf-types-management ()
  (let ((ecb-create-layout-buf-types nil))
    (ecb-create-layout-add-to-buf-types "methods")
    (ecb-create-layout-add-to-buf-types "directories")
    (ecb-create-layout-add-to-buf-types "not-a-type")
    (ecb-create-layout-add-to-buf-types 'methods)
    (should (equal ecb-create-layout-buf-types '("directories" "methods")))
    (ecb-create-layout-remove-from-buf-type "directories")
    (should (equal ecb-create-layout-buf-types '("methods")))))

(ert-deftest ecb-create-layout-all-buf-types-have-setters ()
  (dolist (type ecb-create-layout-all-buf-types)
    (should (fboundp (intern (format "ecb-set-%s-buffer" type))))))

(ert-deftest ecb-create-layout-gen-lisp-accumulates ()
  (let ((ecb-create-layout-generated-lisp nil))
    (ecb-create-layout-gen-lisp '(a))
    (ecb-create-layout-gen-lisp '(b))
    (should (equal ecb-create-layout-generated-lisp '((b) (a))))
    (ecb-create-layout-gen-lisp-for-buffer-type "methods")
    (should (equal (car ecb-create-layout-generated-lisp)
                   '(if (fboundp 'ecb-set-methods-buffer)
                        (ecb-set-methods-buffer)
                      (ecb-set-default-ecb-buffer))))))

(ert-deftest ecb-create-layout-buffer-type-and-factor-properties ()
  (with-temp-buffer
    (insert "x")
    (should (null (ecb-create-layout-buffer-type)))
    (ecb-create-layout-set-buffer-type "methods")
    (ecb-create-layout-set-buffer-factor 0.5)
    (should (equal (ecb-create-layout-buffer-type) "methods"))
    (should (equal (ecb-create-layout-buffer-factor) 0.5))))

(defun ecb-create-layout-test-delete-named-frame (name)
  "Enable the layout advices, delete a stand-in frame named NAME, and return a plist.
Batch Emacs cannot open a frame, so `delete-frame' is a stand-in for the
duration of the call. The plist records whether cancel and activation ran.
The real `delete-frame' is restored afterwards."
  (let ((ecb-create-layout-frame-deleted nil)
        (canceled nil)
        (activated nil)
        (original (symbol-function 'delete-frame))
        (frame (if (equal name ecb-create-layout-frame-name)
                   'layout-frame
                 'other-frame)))
    (unwind-protect
        (progn
          (fset 'delete-frame (lambda (&optional _frame) nil))
          (ecb-enable-advices 'ecb-create-layout-advices)
          (cl-letf (((symbol-function 'frame-parameter)
                     (lambda (object prop)
                       (and (eq prop 'name)
                            (if (eq object 'layout-frame)
                                ecb-create-layout-frame-name
                              "other"))))
                    ((symbol-function 'ecb-create-layout-cancel)
                     (lambda (&rest _) (setq canceled t)))
                    ((symbol-function 'ecb-activate)
                     (lambda (&rest _) (setq activated t))))
            (delete-frame frame))
          (list :canceled canceled
                :activated activated
                :flag ecb-create-layout-frame-deleted
                :before (advice-member-p
                         #'ecb-advice-delete-frame-before-create-layout
                         'delete-frame)
                :after (advice-member-p
                        #'ecb-advice-delete-frame-after-create-layout
                        'delete-frame)))
      (advice-remove 'delete-frame
                     #'ecb-advice-delete-frame-before-create-layout)
      (advice-remove 'delete-frame
                     #'ecb-advice-delete-frame-after-create-layout)
      (fset 'delete-frame original))))

(ert-deftest ecb-create-layout-delete-frame-advices-start-inactive ()
  (should (assq 'ecb-create-layout-advices ecb-adviced-function-sets))
  (should-not (advice-member-p #'ecb-advice-delete-frame-before-create-layout
                               'delete-frame))
  (should-not (advice-member-p #'ecb-advice-delete-frame-after-create-layout
                               'delete-frame)))

(ert-deftest ecb-create-layout-delete-other-frame-does-not-cancel ()
  (let ((result (ecb-create-layout-test-delete-named-frame "not-the-layout-frame")))
    (should-not (plist-get result :canceled))
    (should-not (plist-get result :activated))
    (should-not (plist-get result :flag))
    ;; The after advice removes itself after any deletion.
    (should (plist-get result :before))
    (should-not (plist-get result :after))))

(ert-deftest ecb-create-layout-delete-layout-frame-cancels-and-reactivates ()
  (let ((result (ecb-create-layout-test-delete-named-frame
                 ecb-create-layout-frame-name)))
    (should (plist-get result :canceled))
    (should (plist-get result :activated))
    (should-not (plist-get result :flag))
    (should (plist-get result :before))
    (should-not (plist-get result :after))))

(ert-deftest ecb-create-layout-clear-all-removes-only-the-before-advice ()
  (let ((ecb-create-layout-frame nil)
        (ecb-create-layout-old-global-map (current-global-map))
        (ecb-create-layout-old-minor-mode-map-alist minor-mode-map-alist)
        (ecb-create-layout-old-hscroll auto-hscroll-mode)
        (ecb-create-layout-old-before-frame-h before-make-frame-hook)
        (ecb-create-layout-old-after-frame-h after-make-frame-functions)
        (ecb-create-layout-old-debug-on-error debug-on-error))
    (ecb-enable-advices 'ecb-create-layout-advices)
    (unwind-protect
        (progn
          (ecb-create-layout-clear-all)
          (should-not (advice-member-p
                       #'ecb-advice-delete-frame-before-create-layout
                       'delete-frame))
          (should (advice-member-p
                   #'ecb-advice-delete-frame-after-create-layout
                   'delete-frame)))
      (advice-remove 'delete-frame
                     #'ecb-advice-delete-frame-before-create-layout)
      (advice-remove 'delete-frame
                     #'ecb-advice-delete-frame-after-create-layout))))

(ert-deftest ecb-create-layout-file-header-and-save-readiness ()
  (with-temp-buffer
    (ecb-create-layout-insert-file-header)
    (should (string-match-p "ecb-user-layouts" (buffer-string)))
    (should (string-match-p "DO NOT EDIT" (buffer-string))))
  (let ((ecb-create-layout-buf-types nil))
    (cl-letf (((symbol-function 'ecb-create-layout-edit-window-selected-p) (lambda () t)))
      ;; nothing typed yet -> all types still available -> not ready
      (should-not (ecb-create-layout-ready-for-save-p)))))

;;; ----------------------------------------------------------------------
;;; ecb-buffertab / ecb-jde / ecb-eshell
;;; ----------------------------------------------------------------------

(ert-deftest ecb-buffertab-make-menu-lists-compilation-buffers ()
  (ecb-test-with-ecb proj
    (ignore proj)
    (get-buffer-create "*Help*")
    (let ((menu (ecb-buffertab-make-menu "Compilation")))
      (should (memq 'keymap menu))
      (should (member "Compilation" menu))
      (should (cl-some (lambda (e) (and (consp e) (equal (car-safe (car e)) "*Help*")))
                       menu)))))

(ert-deftest ecb-buffertab-make-menu-is-a-valid-keymap ()
  "Menu entries are appended, so the result stays a keymap.
Regression test: APPEND sat outside `add-to-list', entries were
prepended, and the list no longer started with `keymap'."
  (ecb-test-with-ecb proj
    (ignore proj)
    (get-buffer-create "*Help*")
    (let ((menu (ecb-buffertab-make-menu "Compilation")))
      (should (keymapp menu))
      (should (equal (cadr menu) "Compilation")))))

(ert-deftest ecb-buffertab-map-is-a-keymap-variable ()
  "`ecb-buffertab-map' is a keymap variable, not a user option."
  (should (keymapp ecb-buffertab-map))
  (should (eq (lookup-key ecb-buffertab-map [header-line down-mouse-2])
              'ecb-buffertab-popup-menu))
  (should-not (custom-variable-p 'ecb-buffertab-map)))

(ert-deftest ecb-jde-source-path-hook-management ()
  (defvar jde-sourcepath)
  (let ((ecb-source-path-functions nil)
        (jde-sourcepath '("/a" "/b")))
    (cl-letf (((symbol-function 'jde-normalize-path) #'identity)
              ((symbol-function 'ecb-update-directories-buffer) #'ignore))
      (should (equal (ecb-jde-get-source-path) '("/a" "/b")))
      (let ((ecb-jde-set-directories-buffer-to-jde-sourcepath 'add))
        (ecb-jde-update-ecb-source-paths)
        (should (memq 'ecb-jde-get-source-path ecb-source-path-functions)))
      (let ((ecb-jde-set-directories-buffer-to-jde-sourcepath nil))
        (ecb-jde-update-ecb-source-paths)
        (should-not (memq 'ecb-jde-get-source-path ecb-source-path-functions)))
      (let ((ecb-jde-set-directories-buffer-to-jde-sourcepath 'replace)
            (ecb-source-path nil))
        (ecb-jde-update-ecb-source-paths)
        (should (equal ecb-source-path '("/a" "/b")))))))

(defmacro ecb-eshell-test-with-eshell (&rest body)
  "Run BODY with a disposable eshell bound to `esh'."
  (declare (indent 0) (debug (body)))
  `(let* ((eshell-dir (ecb-test-make-temp-dir "ecb-eshell"))
          (eshell-directory-name (file-name-as-directory eshell-dir))
          (eshell-buffer-name "*ecb-test-eshell*")
          (eshell-history-file-name nil)
          (eshell-last-dir-ring-file-name nil)
          (eshell-login-script nil)
          (eshell-rc-script nil)
          (eshell-modules-list '(eshell-dirs eshell-hist eshell-prompt))
          (existing (get-buffer eshell-buffer-name)))
     (when existing
       (let ((kill-buffer-query-functions nil))
         (kill-buffer existing)))
     (let ((esh (eshell)))
       (unwind-protect
           (progn ,@body)
         (let ((kill-buffer-query-functions nil))
           (when (buffer-live-p esh)
             (kill-buffer esh)))
         (delete-directory eshell-dir t)))))

(defun ecb-eshell-test-name-elem ()
  "The compilation-buffer entry the eshell advice registers."
  (cons (concat ".*" (regexp-quote eshell-buffer-name) ".*") t))

(ert-deftest ecb-eshell-advice-registers-the-compile-window ()
  "Calling eshell with a compile window records the buffer and the hooks."
  (ecb-test-with-ecb _proj
    (ecb-test-with-compile-window
      (let ((ecb-eshell-enlarge-when-eshell nil)
            (ecb-eshell-buffer-sync-delay 0.5))
        (ecb-eshell-test-with-eshell
          (should (buffer-live-p esh))
          (should (eq (window-buffer ecb-compile-window) esh))
          (should (memq esh ecb-eshell-buffer-list))
          (should (member (ecb-eshell-test-name-elem)
                          ecb-compilation-buffer-names-internal))
          (should (memq 'eshell-mode ecb-compilation-major-modes-internal))
          ;; eshell makes these hooks buffer-local. The advice adds to the
          ;; global value before `eshell' runs.
          (should (memq 'ecb-eshell-recenter
                        (default-value 'eshell-post-command-hook)))
          (should (memq 'ecb-eshell-fit-window-to-output
                        (default-value 'eshell-post-command-hook)))
          (should (memq 'ecb-eshell-precommand-hook
                        (default-value 'eshell-pre-command-hook)))
          (should (memq 'ecb-eshell-window-size-change window-size-change-functions))
          (should (assq 'ecb-eshell-buffer-sync ecb-idle-timer-alist)))))))

(ert-deftest ecb-eshell-advice-drops-registration-without-a-compile-window ()
  (ecb-test-with-ecb _proj
    (let ((ecb-compile-window-height nil)
          (ecb-eshell-enlarge-when-eshell nil)
          (eshell-buffer-name "*ecb-test-eshell*"))
      (add-to-list 'ecb-compilation-buffer-names-internal
                   (ecb-eshell-test-name-elem))
      (add-to-list 'ecb-compilation-major-modes-internal 'eshell-mode)
      (ecb-eshell-test-with-eshell
        (should-not (member (ecb-eshell-test-name-elem)
                            ecb-compilation-buffer-names-internal))
        (should-not (memq 'eshell-mode ecb-compilation-major-modes-internal))))))

(defun ecb-eshell-test-record-height (&rest args)
  "Record calls the eshell advice makes to the compile-window height command."
  (push args ecb-eshell-test-height-args))

(defvar ecb-eshell-test-height-args nil)

(ert-deftest ecb-eshell-advice-shows-and-can-enlarge-the-compile-window ()
  (ecb-test-with-ecb _proj
    (ecb-test-with-compile-window
      (ecb-toggle-compile-window -1)
      (should (eq (ecb-compile-window-state) 'hidden))
      (advice-add 'ecb-toggle-compile-window-height :before
                  #'ecb-eshell-test-record-height)
      (unwind-protect
          (progn
            (setq ecb-eshell-test-height-args nil)
            (let ((ecb-eshell-enlarge-when-eshell nil))
              (ecb-eshell-test-with-eshell
                (should (eq (ecb-compile-window-state) 'visible))
                (should (eq (window-buffer ecb-compile-window) esh))
                ;; Displaying the buffer can shrink the compile window.
                ;; The advice itself asks to enlarge only when the option is set.
                (should-not (member '(1) ecb-eshell-test-height-args))))
            (setq ecb-eshell-test-height-args nil)
            (let ((ecb-eshell-enlarge-when-eshell t))
              (ecb-eshell-test-with-eshell
                (should (member '(1) ecb-eshell-test-height-args)))))
        (advice-remove 'ecb-toggle-compile-window-height
                       #'ecb-eshell-test-record-height)))))

(ert-deftest ecb-eshell-without-integration-does-not-record-the-buffer ()
  (ecb-test-with-ecb _proj
    (ecb-eshell-deactivate-integration)
    (unwind-protect
        (let ((ecb-eshell-buffer-list nil))
          (ecb-eshell-test-with-eshell
            (should (buffer-live-p esh))
            (should-not (memq esh ecb-eshell-buffer-list))
            (should-not (memq 'ecb-eshell-recenter
                              (default-value 'eshell-post-command-hook)))
            (should-not (memq 'ecb-eshell-precommand-hook
                              (default-value 'eshell-pre-command-hook)))
            (should-not (memq 'ecb-eshell-window-size-change
                              window-size-change-functions))))
      (ecb-eshell-activate-integration))))

(ert-deftest ecb-eshell-integration-enables-and-disables-advices ()
  (should (assq 'ecb-eshell-adviced-functions ecb-adviced-function-sets))
  (ecb-eshell-activate-integration)
  (unwind-protect
      (should (ecb-test-advised-p 'eshell))
    (ecb-eshell-deactivate-integration))
  (should-not (ecb-test-advised-p 'eshell)))

(ert-deftest ecb-eshell-buffer-sync-noop-without-compile-window ()
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-window-sync)
    ;; no compile window -> nothing happens and nothing errors
    (should-not (ecb-compile-window-live-p))
    (ecb-eshell-buffer-sync t)))

(ert-deftest ecb-eshell-buffer-sync-changes-eshell-directory ()
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/alpha.el" proj))
    (ecb-window-sync)
    (ecb-test-with-compile-window
      (let* ((eshell-dir (ecb-test-make-temp-dir "ecb-eshell"))
             (eshell-directory-name (file-name-as-directory eshell-dir))
             (eshell-buffer-name "*ecb-test-eshell*")
             (eshell-history-file-name nil)
             (eshell-last-dir-ring-file-name nil)
             (eshell-login-script nil)
             (eshell-rc-script nil)
             (eshell-modules-list '(eshell-dirs eshell-hist eshell-prompt))
             (esh (save-window-excursion (eshell))))
        (unwind-protect
            (progn
              (should (memq esh ecb-eshell-buffer-list))
              (set-window-buffer ecb-compile-window esh)
              (ecb-eshell-buffer-sync t)
              (should (equal (file-truename (with-current-buffer esh default-directory))
                             (file-truename (file-name-as-directory
                                             (expand-file-name "src" proj))))))
          (let ((kill-buffer-query-functions nil))
            (kill-buffer esh))
          (delete-directory eshell-dir t))))))

;;; ----------------------------------------------------------------------
;;; ecb-semantic-wrapper / ecb-cedet-wrapper / ecb-semantic / ecb-autogen
;;; ----------------------------------------------------------------------

(ert-deftest ecb-semantic-wrapper-aliases-resolve-to-semantic-2 ()
  (dolist (alist (list ecb--semantic-function-alist
                       ecb--semantic-format-function-alist
                       ecb--semanticdb-function-alist))
    (dolist (elem alist)
      (let ((wrapper (intern (concat "ecb--" (symbol-name (cdr elem))))))
        (should (fboundp wrapper))
        ;; every semantic 2.X function must exist in this Emacs
        (should (fboundp (cdr elem)))
        (should (eq (indirect-function wrapper)
                    (indirect-function (cdr elem))))))))

(ert-deftest ecb-semantic-wrapper-alist-has-no-stale-entries ()
  "The superclass alias names the plural Semantic 2 function.
Regression test: the alist mapped to `semantic-tag-type-superclass',
which does not exist, so `ecb--semantic-tag-type-superclass' was void."
  (let ((entry (assoc 'semantic-token-type-parent-superclass
                      ecb--semantic-function-alist)))
    (should (eq (cdr entry) 'semantic-tag-type-superclasses))
    (should (fboundp 'semantic-tag-type-superclasses))
    (should (eq (indirect-function 'ecb--semantic-tag-type-superclasses)
                (indirect-function 'semantic-tag-type-superclasses)))))

(ert-deftest ecb-cedet-wrapper-function-list-available ()
  (dolist (fn ecb--cedet-function-list)
    (should (fboundp fn)))
  (dolist (fn ecb--semantic-format-function-list)
    (should (fboundp fn))))

(defun ecb-test-font-lock-face-form-quoted-p (form)
  "Return non-nil if FORM does not read an obsolete font-lock face variable.
A quoted face symbol is the value Font Lock evaluates."
  (cond
   ((memq form '(font-lock-keyword-face
                 font-lock-function-name-face
                 font-lock-variable-name-face))
    nil)
   ((and (consp form) (eq (car form) 'quote))
    t)
   ((consp form)
    (cl-every #'ecb-test-font-lock-face-form-quoted-p form))
   (t t)))

(ert-deftest ecb-font-lock-keywords-quote-face-symbols ()
  "Keyword faces are quoted symbols, so Font Lock does not read the variables.
`font-lock-keyword-face' and its siblings are obsolete as variables
as of Emacs 31.1."
  (dolist (keywords (list ecb-font-lock-keywords ecb-tree-buffer-font-lock-keywords))
    (dolist (entry keywords)
      (dolist (highlight (cdr entry))
        (should (ecb-test-font-lock-face-form-quoted-p (nth 1 highlight)))))))

(ert-deftest ecb-images-can-be-used-follows-display-images-p ()
  (setq ecb-images-can-be-used-init-p nil
        ecb-tree-buffer-images-can-be-used-init-p nil)
  (should (eq (ecb-images-can-be-used) (display-images-p)))
  (should (eq (ecb-tree-buffer-images-can-be-used) (display-images-p))))

(ert-deftest ecb-semantic-overlay-aliases-use-emacs-primitives ()
  (should (eq (indirect-function 'ecb--semantic-overlay-p)
              (indirect-function 'overlayp)))
  (should (eq (indirect-function 'ecb--semantic-overlay-live-p)
              (indirect-function 'overlay-buffer)))
  (should (eq (indirect-function 'ecb--semantic-tag-static-p)
              (indirect-function 'semantic-tag-static-p)))
  (should (eq (indirect-function 'ecb--semantic-tag-abstract-p)
              (indirect-function 'semantic-tag-abstract-p))))

(ert-deftest ecb-buffertab-faces-use-weight-and-slant ()
  (require 'ecb-buffertab)
  (should (equal (get 'ecb-buffertab-primary-face 'face-defface-spec)
                 '((t (:weight bold :foreground "black")))))
  (should (equal (get 'ecb-buffertab-secondary-face 'face-defface-spec)
                 '((t (:weight normal :foreground "black")))))
  (should (equal (get 'ecb-buffertab-secondary-mouse-face 'face-defface-spec)
                 '((t (:weight normal :foreground "black" :slant italic))))))

(ert-deftest ecb-removed-emacs-names-are-gone ()
  "Shipped Lisp no longer names Emacs variables and functions that are gone.
`eieio-version' and the font-lock face variables are obsolete.
`max-specpdl-size' has no effect. `make-image-specifier' and the old
Semantic tag predicates are not defined."
  (let ((forbidden
         '("eieio-version" "max-specpdl-size" "make-image-specifier"
           "semantic-nonterminal-static" "semantic-nonterminal-abstract"
           "semantic-tag-static" "semantic-tag-abstract"
           "semantic-overlay-p" "semantic-overlay-live-p")))
    (dolist (file (directory-files ecb-test-root-dir t "\\.el\\'"))
      (with-temp-buffer
        (insert-file-contents file)
        (with-syntax-table emacs-lisp-mode-syntax-table
          (dolist (name forbidden)
            (should-not
             (string-match-p (concat "\\_<" (regexp-quote name) "\\_>")
                             (buffer-string)))))))))

(ert-deftest ecb-cedet-require-maps-old-names ()
  (should (eq (ecb-cedet-require 'semantic) 'semantic))
  (should (featurep 'semantic))
  (should-error (ecb-cedet-require 'ecb-no-such-cedet-lib)))

(ert-deftest ecb-semantic-helpers-on-c-source ()
  (ecb-test-with-ecb proj
    (find-file (expand-file-name "src/gamma.c" proj))
    (ecb-window-sync)
    (let ((tag (car (semantic-find-tags-by-name "helper" (semantic-fetch-tags)))))
      (should tag)
      (should (ecb--semantic-tag-with-position-p tag))
      (should (equal (ecb--semantic-tag-name tag) "helper"))
      (should (eq (ecb--semantic-tag-class tag) 'function))
      (should (eq (ecb-semantic-tag-buffer tag) (current-buffer)))
      (should (= (ecb-semantic-tag-start tag)
                 (save-excursion (goto-char (point-min))
                                 (search-forward "static int helper")
                                 (match-beginning 0)))))))

(ert-deftest ecb-autogen-update-autoloads-generates-file ()
  (ecb-test-with-temp-dir dir
    ;; work on a copy of the two sources that carry autoload cookies
    (dolist (f '("ecb.el" "ecb-util.el"))
      (copy-file (expand-file-name f ecb-test-root-dir) (expand-file-name f dir)))
    (let ((default-directory (file-name-as-directory dir))
          (out (expand-file-name ecb-autogen-file dir)))
      (ecb-update-autoloads)
      (should (file-exists-p out))
      (ecb-test-kill-buffers-under dir)
      (with-temp-buffer
        (insert-file-contents out)
        (should (string-match-p "ecb-activate" (buffer-string)))
        (should (string-match-p "ecb-byte-compile" (buffer-string)))))))

(ert-deftest ecb-autogen-does-not-install-find-file-hook ()
  "Loading ecb-autogen.el leaves `find-file-hook' alone.
Regression test: a non-interactive load used to set the hook to nil."
  (let ((marker (lambda () nil))
        (saved find-file-hook))
    (add-hook 'find-file-hook marker)
    (unwind-protect
        (progn
          (load (expand-file-name "ecb-autogen.el" ecb-test-root-dir) nil t)
          (should (memq marker find-file-hook)))
      (setq find-file-hook saved))))

(provide 'ecb-misc-modules-test)
;;; ecb-misc-modules-test.el ends here
