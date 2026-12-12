;;; ecb-tree-buffer-test.el --- tests for ecb-tree-buffer.el -*- lexical-binding: t -*-

;; Copyright (C) 2026 Ryan Ware

;; Author: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Claude:claude-fable-5-1
;; Assisted-by: Grok:grok-4.7

;;; Commentary:
;;
;; Covers the pure tree-node data layer and the rendering layer of
;; ecb-tree-buffer.el using a real buffer in batch mode.

;;; Code:

(require 'ecb-test-helpers)
(require 'ecb-tree-buffer)

;;; ----------------------------------------------------------------------
;;; Sequence helpers
;;; ----------------------------------------------------------------------

(ert-deftest ecb-tree-buffer-copy-list-copies-structure ()
  (let* ((orig (list 1 2 3))
         (copy (ecb-tree-buffer-copy-list orig)))
    (should (equal orig copy))
    (should-not (eq orig copy))))

(ert-deftest ecb-tree-buffer-member-default-and-custom-test ()
  (should (equal (ecb-tree-buffer-member 2 '(1 2 3)) '(2 3)))
  (should-not (ecb-tree-buffer-member 9 '(1 2 3)))
  (should (equal (ecb-tree-buffer-member "B" '("a" "b" "c")
                                     (lambda (a b) (string= (downcase a) b)))
                 '("b" "c")))
  (let ((sym (list 'x)))
    (should (eq (car (ecb-tree-buffer-member sym (list (list 'x) sym) 'eq)) sym))))

(ert-deftest ecb-tree-buffer-position-returns-index ()
  (should (= (ecb-tree-buffer-position '(a b c) 'b) 1))
  (should-not (ecb-tree-buffer-position '(a b c) 'z))
  (should (= (ecb-tree-buffer-position [a b c] 'c) 2)))

(ert-deftest ecb-tree-buffer-first-and-last ()
  (should (eq (ecb-tree-buffer-first '(a b c)) 'a))
  (should (eq (ecb-tree-buffer-last '(a b c)) 'c))
  (should (eq (ecb-tree-buffer-first [x y]) 'x))
  (should (eq (ecb-tree-buffer-last [x y]) 'y))
  (should-not (ecb-tree-buffer-first nil))
  (should-not (ecb-tree-buffer-last [])))

(ert-deftest ecb-tree-buffer-set-and-remove-elt ()
  (should (equal (ecb-tree-buffer-set-elt (list 1 2 3) 1 'x) '(1 x 3)))
  (should (equal (ecb-tree-buffer-remove-elt (list 1 2 3) 1) '(1 3)))
  (should (equal (ecb-tree-buffer-remove-elt (list 1 2 3) 0) '(2 3)))
  (should (equal (ecb-tree-buffer-remove-elt (list 1 2 3) 2) '(1 2))))

;;; ----------------------------------------------------------------------
;;; tree-node data layer
;;; ----------------------------------------------------------------------

(defun ecb-tree-buffer-test--make-tree ()
  "Return a root node with a small, deterministic tree below it.
root
  A (type 0, data \"a\")
    A1 (type 1, data \"a1\")
    A2 (type 1, data \"a2\")
      A2x (type 2, data \"a2x\")
  B (type 0, data \"b\", leaf)
  C (type 0, data \"c\")"
  (let* ((root (ecb-tree-node-new-root))
         (a (ecb-tree-node-new "A" 0 "a" nil root))
         (a1 (ecb-tree-node-new "A1" 1 "a1" t a))
         (a2 (ecb-tree-node-new "A2" 1 "a2" nil a))
         (a2x (ecb-tree-node-new "A2x" 2 "a2x" t a2))
         (b (ecb-tree-node-new "B" 0 "b" t root))
         (c (ecb-tree-node-new "C" 0 "c" nil root)))
    (ignore a1 a2x b c)
    root))

(ert-deftest ecb-tree-node-new-sets-slots-and-parent-link ()
  (let* ((root (ecb-tree-node-new-root))
         (n (ecb-tree-node-new "name" 7 'data nil root 'beginning '(1 ">>" 3))))
    (should (ecb-tree-node-p n))
    (should (string= (ecb-tree-node->name n) "name"))
    (should (= (ecb-tree-node->type n) 7))
    (should (eq (ecb-tree-node->data n) 'data))
    (should (ecb-tree-node->expandable n))
    (should-not (ecb-tree-node->expanded n))
    (should (eq (ecb-tree-node->parent n) root))
    (should (eq (ecb-tree-node->shrink-name n) 'beginning))
    (should (equal (ecb-tree-node->shrink-name-spec n) '(1 ">>" 3)))
    (should (memq n (ecb-tree-node->children root)))))

(ert-deftest ecb-tree-node-new-not-expandable-flag ()
  (let ((n (ecb-tree-node-new "leaf" 0 nil t)))
    (should-not (ecb-tree-node->expandable n))
    (should-not (ecb-tree-node->parent n))
    (should (equal (ecb-tree-node->shrink-name-spec n) '(0 "..." 5)))))

(ert-deftest ecb-tree-node-ids-are-unique-and-increasing ()
  (let ((a (ecb-tree-node-new "a" 0 nil))
        (b (ecb-tree-node-new "b" 0 nil))
        (c (ecb-tree-node-new "c" 0 nil)))
    (should (< (ecb-tree-node->id a) (ecb-tree-node->id b) (ecb-tree-node->id c)))
    (should (= (length (cl-remove-duplicates (list (ecb-tree-node->id a)
                                                   (ecb-tree-node->id b)
                                                   (ecb-tree-node->id c))))
               3))))

(ert-deftest ecb-tree-node-new-root-has-type-minus-one ()
  (let ((root (ecb-tree-node-new-root)))
    (should (= (ecb-tree-node->type root) -1))
    (should (string= (ecb-tree-node->name root) "root"))
    (should (ecb-tree-node->expandable root))
    (should-not (ecb-tree-node->parent root))))

(ert-deftest ecb-tree-buffer-set-root-marks-root-expanded ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((root (ecb-tree-node-new-root)))
      (should-not (ecb-tree-node->expanded root))
      (ecb-tree-buffer-set-root root)
      (should (ecb-tree-node->expanded root)))))

(ert-deftest ecb-tree-node-add-children-single-and-list-and-at-beginning ()
  (let ((root (ecb-tree-node-new-root))
        (x (ecb-tree-node-new "x" 0 nil))
        (y (ecb-tree-node-new "y" 0 nil))
        (z (ecb-tree-node-new "z" 0 nil)))
    (ecb-tree-node-add-children root x)
    (ecb-tree-node-add-children root (list y))
    (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children root)) '("x" "y")))
    (ecb-tree-node-add-children root z t)
    (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children root)) '("z" "x" "y")))
    (dolist (n (list x y z)) (should (eq (ecb-tree-node->parent n) root)))
    (should-error (ecb-tree-node-add-children root 42))))

(ert-deftest ecb-tree-node-remove-child-clears-parent ()
  (let* ((root (ecb-tree-buffer-test--make-tree))
         (b (ecb-tree-node-find-child-by-name root "B")))
    (ecb-tree-node-remove-child root b)
    (should-not (ecb-tree-node->parent b))
    (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children root)) '("A" "C")))))

(ert-deftest ecb-tree-node-sort-children-sorts-in-place ()
  (let ((root (ecb-tree-buffer-test--make-tree)))
    (ecb-tree-node-sort-children root (lambda (l r) (string> (ecb-tree-node->name l) (ecb-tree-node->name r))))
    (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children root)) '("C" "B" "A")))))

(ert-deftest ecb-tree-node-find-child-by-name ()
  (let ((root (ecb-tree-buffer-test--make-tree)))
    (should (string= (ecb-tree-node->name (ecb-tree-node-find-child-by-name root "B")) "B"))
    (should-not (ecb-tree-node-find-child-by-name root "A1"))
    (should-not (ecb-tree-node-find-child-by-name root "nope"))))

(ert-deftest ecb-tree-node-find-child-by-data-and-name ()
  ;; data comparison goes through the data-equal-fn of the current
  ;; tree-buffer, so this needs a tree-buffer context.
  (ecb-tree-buffer-test-with-buffer buf
   (let* ((root (ecb-tree-buffer-test--make-tree))
         (a (ecb-tree-node-find-child-by-name root "A")))
    (should (eq (ecb-tree-node-find-child-by-data/name root "b")
                (ecb-tree-node-find-child-by-name root "B")))
    (should (eq (ecb-tree-node-find-child-by-data/name a "a2" "A2")
                (ecb-tree-node-find-child-by-name a "A2")))
    ;; data matches but name does not
    (should-not (ecb-tree-node-find-child-by-data/name a "a2" "wrong"))
    ;; only direct children are searched
    (should-not (ecb-tree-node-find-child-by-data/name root "a2x")))))

(ert-deftest ecb-tree-node-remove-child-by-data-name-returns-cell-and-unlinks ()
  (ecb-tree-buffer-test-with-buffer buf
   (let* ((root (ecb-tree-buffer-test--make-tree))
         (b (ecb-tree-node-find-child-by-name root "B"))
         (removed (ecb-tree-node-remove-child-by-data/name root "b")))
    (should (eq (car removed) b))
    (should-not (cdr removed))
    (should-not (ecb-tree-node->parent b))
    (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children root)) '("A" "C")))
    ;; removing the first child updates the children slot of the parent
    (ecb-tree-node-remove-child-by-data/name root "a")
    (should (equal (mapcar #'ecb-tree-node->name (ecb-tree-node->children root)) '("C")))
    (should-not (ecb-tree-node-remove-child-by-data/name root "does-not-exist")))))

(ert-deftest ecb-tree-node-indent-level-counts-ancestors ()
  ;; level 0 is defined relative to the root of the current tree-buffer
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A"))
           (a2 (ecb-tree-node-find-child-by-name a "A2"))
           (a2x (ecb-tree-node-find-child-by-name a2 "A2x")))
      (should (= (ecb-tree-node-indent-level a) 0))
      (should (= (ecb-tree-node-indent-level a2) 1))
      (should (= (ecb-tree-node-indent-level a2x) 2)))))

(ert-deftest ecb-tree-node-update-replaces-slots ()
  (let ((n (ecb-tree-node-new "old" 0 'olddata)))
    (ecb-tree-node-update n "new" 5 'newdata nil 'end)
    (should (string= (ecb-tree-node->name n) "new"))
    (should (= (ecb-tree-node->type n) 5))
    (should (eq (ecb-tree-node->data n) 'newdata))
    (should-not (ecb-tree-node->expandable n))
    (should (eq (ecb-tree-node->shrink-name n) 'end))))

(ert-deftest ecb-tree-node-toggle-expanded ()
  (let ((n (ecb-tree-node-new "n" 0 nil)))
    (should-not (ecb-tree-node->expanded n))
    (ecb-tree-node-toggle-expanded n)
    (should (ecb-tree-node->expanded n))
    (ecb-tree-node-toggle-expanded n)
    (should-not (ecb-tree-node->expanded n))))

(ert-deftest ecb-tree-node-map-subtree-is-depth-first-and-skips-root ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A")))
      ;; the root of the current tree-buffer is skipped ...
      (should (equal (ecb-tree-node-map-subtree root #'ecb-tree-node->name)
                     '("A" "A1" "A2" "A2x" "B" "C")))
      ;; ... any other start node is included
      (should (equal (ecb-tree-node-map-subtree a #'ecb-tree-node->name)
                     '("A" "A1" "A2" "A2x")))))
  ;; outside a tree-buffer there is no root, so the start node is included
  (with-temp-buffer
    (let ((root (ecb-tree-buffer-test--make-tree)))
      (should (equal (ecb-tree-node-map-subtree root #'ecb-tree-node->name)
                     '("root" "A" "A1" "A2" "A2x" "B" "C"))))))

(ert-deftest ecb-tree-node-search-subtree-by-data-and-id ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A"))
           (a2 (ecb-tree-node-find-child-by-name a "A2"))
           (a2x (ecb-tree-node-find-child-by-name a2 "A2x")))
      (should (eq (ecb-tree-node-search-subtree-by-data root "a2x") a2x))
      (should (eq (ecb-tree-node-search-subtree-by-data a "a2") a2))
      (should-not (ecb-tree-node-search-subtree-by-data a "c"))
      (should (eq (ecb-tree-node-search-subtree-by-id root (ecb-tree-node->id a2x)) a2x))
      (should-not (ecb-tree-node-search-subtree-by-id root -999)))))

;;; ----------------------------------------------------------------------
;;; Rendering layer
;;; ----------------------------------------------------------------------

(defvar ecb-tree-buffer-test--expanded-calls nil)

(defun ecb-tree-buffer-test--populate (buffer)
  "Fill tree-buffer BUFFER with the standard test tree and redisplay it."
  (with-current-buffer buffer
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-new "A" 0 "a" nil root)))
      (ecb-tree-node-new "A1" 1 "a1" t a)
      (let ((a2 (ecb-tree-node-new "A2" 1 "a2" nil a)))
        (ecb-tree-node-new "A2x" 2 "a2x" t a2))
      (ecb-tree-node-new "B" 0 "b" t root)
      (ecb-tree-node-new "C" 0 "c" nil root)
      (ecb-tree-buffer-update))))

(defmacro ecb-tree-buffer-test-with-buffer (var &rest body)
  "Create an ASCII-guide tree-buffer bound to VAR, populate it, run BODY."
  (declare (indent 1))
  `(let ((,var nil)
         (ecb-tree-buffer-test--expanded-calls nil))
     (unwind-protect
         (progn
           (setq ,var (ecb-tree-buffer-create
                       "*ecb-tree-buffer-test*"
                       :frame (selected-frame)
                       :mouse-action-trigger 'button-release
                       :is-click-valid-fn (lambda (&rest _) t)
                       :node-selected-fn (lambda (&rest _) nil)
                       :node-expanded-fn (lambda (node &rest _)
                                           (push (ecb-tree-node->name node)
                                                 ecb-tree-buffer-test--expanded-calls))
                       :node-collapsed-fn (lambda (&rest _) nil)
                       :node-mouse-over-fn (lambda (&rest _) "")
                       :mouse-highlight-fn nil
                       :node-data-equal-fn #'equal
                       :maybe-empty-node-types '(0)
                       :leaf-node-types '(1 2)
                       :menu-creator nil
                       :menu-titles nil
                       :modeline-menu-creator nil
                       :sticky-parent-p nil
                       :trunc-lines t
                       :read-only t
                       :tree-indent 2
                       :incr-search-p t
                       :incr-search-additional-pattern nil
                       :arrow-navigation 'expand-collapse
                       :hor-scroll-step nil
                       :default-images-dir nil
                       :additional-images-dir nil
                       :image-file-prefix nil
                       :tree-style 'ascii-guides
                       :ascii-guide-face nil
                       :type-facer nil
                       :expand-symbol-before-p t
                       :highlight-node-face 'highlight
                       :general-face nil
                       :after-create-hook nil
                       :after-update-hook nil))
           (ecb-tree-buffer-test--populate ,var)
           (with-current-buffer ,var
             ,@body))
       (when ,var (ecb-tree-buffer-destroy (buffer-name ,var))))))

(ert-deftest ecb-tree-buffer-create-registers-buffer-and-root ()
  (ecb-tree-buffer-test-with-buffer buf
    (should (memq buf tree-buffers))
    (should (ecb-tree-node-p (ecb-tree-buffer-get-root)))
    (should (= (ecb-tree-node->type (ecb-tree-buffer-get-root)) -1))
    (should (ecb-tree-buffer-spec-p ecb-tree-buffer-spec))
    (should buffer-read-only)))

(ert-deftest ecb-tree-buffer-stickyline-ignores-a-scrolled-other-window ()
  "Creating a sticky tree buffer does not read another window's start.
Basic setup creates the buffer while the user's window is still
selected. A scrolled `window-start' signaled `args-out-of-range' with
data `(1 POSITION)'."
  (let ((big (generate-new-buffer "ecb-sticky-big"))
        (name " *ecb-sticky-test*"))
    (unwind-protect
        (progn
          (with-current-buffer big
            (insert (make-string 20000 ?x) "\n"))
          (switch-to-buffer big)
          (set-window-start (selected-window) 14000)
          (ecb-tree-buffer-create name
                              :frame (selected-frame)
                              :sticky-parent-p t
                              :tree-style 'ascii-guides
                              :expand-symbol-before-p t
                              :tree-indent 2)
          (with-current-buffer name
            (should (equal header-line-format ""))))
      (when (buffer-live-p big) (kill-buffer big))
      (when (get-buffer name) (ecb-tree-buffer-destroy name)))))

(ert-deftest ecb-tree-buffer-destroy-removes-buffer ()
  (let ((name "*ecb-tree-buffer-destroy-test*"))
    (ecb-tree-buffer-create name :frame (selected-frame) :node-data-equal-fn #'equal
                        :tree-style 'ascii-guides :expand-symbol-before-p t
                        :tree-indent 2)
    (should (get-buffer name))
    (ecb-tree-buffer-destroy name)
    (should-not (get-buffer name))
    (should-not (cl-some (lambda (b) (and (buffer-live-p b) (string= (buffer-name b) name)))
                         tree-buffers))
    ;; destroying a non tree-buffer is a no-op
    (with-temp-buffer
      (ecb-tree-buffer-destroy (buffer-name))
      (should (buffer-live-p (current-buffer))))))

(ert-deftest ecb-tree-buffer-update-renders-only-top-level-when-collapsed ()
  (ecb-tree-buffer-test-with-buffer buf
    (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf)) '("A" "B" "C")))
    (should (= (ecb-tree-buffer-number-of-displayed-nodes) 3))
    (let ((lines (ecb-test-tree-buffer-lines (buffer-name buf))))
      ;; A and C are expandable (closed), B is a not-expandable type 0 node
      ;; and so is shown with the empty symbol.
      (should (string-match-p "^\\[\\+\\] A$" (nth 0 lines)))
      (should (string-match-p "^\\[x\\] B$" (nth 1 lines)))
      (should (string-match-p "^\\[\\+\\] C$" (nth 2 lines))))))

(ert-deftest ecb-tree-buffer-expand-node-levels ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A")))
      ;; level 0 on A: expand A itself only
      (ecb-tree-buffer-expand-node a 0)
      (ecb-tree-buffer-update)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf))
                     '("A" "A1" "A2" "B" "C")))
      ;; the node-expanded-fn is consulted for every not-yet-expanded
      ;; expandable node that is visited, A itself included.
      (should (member "A" ecb-tree-buffer-test--expanded-calls))
      ;; level 1 on A: A and its direct children
      (ecb-tree-buffer-expand-node a 1)
      (ecb-tree-buffer-update)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf))
                     '("A" "A1" "A2" "A2x" "B" "C")))
      ;; negative level collapses
      (ecb-tree-buffer-expand-node a -1)
      (ecb-tree-buffer-update)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf))
                     '("A" "B" "C")))
      ;; expanding the root itself is a no-op by contract
      (ecb-tree-buffer-expand-node root 5)
      (ecb-tree-buffer-update)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf))
                     '("A" "B" "C"))))))

(ert-deftest ecb-tree-buffer-expand-node-honours-predicates ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A")))
      ;; expand-pred refuses to expand A2
      (ecb-tree-buffer-expand-node a 3 (lambda (node _lvl) (not (string= (ecb-tree-node->name node) "A2"))))
      (ecb-tree-buffer-update)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf))
                     '("A" "A1" "A2" "B" "C")))
      ;; collapse-pred refuses to collapse A when asked to collapse everything
      (ecb-tree-buffer-expand-node a -1 nil (lambda (node _lvl) (not (string= (ecb-tree-node->name node) "A"))))
      (ecb-tree-buffer-update)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf))
                     '("A" "A1" "A2" "B" "C"))))))

(ert-deftest ecb-tree-buffer-indentation-and-guides ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((a (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "A")))
      (ecb-tree-buffer-expand-node a 1)
      (ecb-tree-buffer-update)
      (let ((lines (ecb-test-tree-buffer-lines (buffer-name buf))))
        (should (= (length (cl-remove-if #'string-empty-p lines)) 6))
        ;; Children are indented relative to their parent.
        (should (< (string-match-p "A1" (nth 1 lines))
                   (string-match-p "A2x" (nth 3 lines))))
        (should (string-match-p "A1" (nth 1 lines)))
        (should (string-match-p "A2" (nth 2 lines)))
        (should (string-match-p "A2x" (nth 3 lines)))))))

(ert-deftest ecb-tree-buffer-get-node-at-point-per-line ()
  (ecb-tree-buffer-test-with-buffer buf
    (goto-char (point-min))
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point)) "A"))
    (forward-line 1)
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point)) "B"))
    (forward-line 1)
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point)) "C"))
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point (point-min))) "A"))))

(ert-deftest ecb-tree-buffer-displayed-node-nr-and-linenr ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((b (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B")))
      (should (= (ecb-tree-buffer-displayed-node-nr b) 1))
      (should (= (ecb-tree-buffer-displayed-node-linenr b) 2))
      (should (eq (ecb-tree-buffer-nth-displayed-node 1) b)))))

(ert-deftest ecb-tree-buffer-find-displayed-node-by-data-name ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A"))
           (b (ecb-tree-node-find-child-by-name root "B")))
      (should (eq (ecb-tree-buffer-find-displayed-node-by-data/name "b") b))
      (should (eq (ecb-tree-buffer-find-displayed-node-by-data/name "b" "B") b))
      (should-not (ecb-tree-buffer-find-displayed-node-by-data/name "b" "X"))
      ;; hidden (collapsed) nodes are not displayed
      (should-not (ecb-tree-buffer-find-displayed-node-by-data/name "a1"))
      (ecb-tree-buffer-expand-node a 0)
      (ecb-tree-buffer-update)
      (should (ecb-tree-buffer-find-displayed-node-by-data/name "a1"))
      ;; start-node restricts the search to nodes from that point on
      (should-not (ecb-tree-buffer-find-displayed-node-by-data/name "a" nil b))
      (should (ecb-tree-buffer-find-displayed-node-by-data/name "c" nil b)))))

(ert-deftest ecb-tree-buffer-search-displayed-node-list ()
  (ecb-tree-buffer-test-with-buffer buf
    (should (string= (ecb-tree-node->name
                      (ecb-tree-buffer-search-displayed-node-list
                       (lambda (n) (= (ecb-tree-node->type n) 0))))
                     "A"))
    (should-not (ecb-tree-buffer-search-displayed-node-list (lambda (_n) nil)))))

(ert-deftest ecb-tree-buffer-node-name-start-and-end-points ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((b (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B"))
           (start (ecb-tree-buffer-get-node-name-start-point b))
           (end (ecb-tree-buffer-get-node-name-end-point b)))
      (should (string= (buffer-substring-no-properties start end) "B"))
      (should (= (ecb-tree-buffer-get-node-name-start-column b)
                 (save-excursion (goto-char start) (current-column))))
      (should (ecb-tree-buffer-point-at-node-name-p b start))
      (should-not (ecb-tree-buffer-point-at-node-name-p b (1- start))))))

(ert-deftest ecb-tree-buffer-highlight-node-moves-overlay ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((b (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B")))
      (should (ecb-tree-buffer-highlight-node-by-data/name "b" nil nil t))
      (should (eq (nth 2 ecb-tree-buffer-highlighted-node) b))
      (should (= (overlay-start ecb-tree-buffer-highlight-overlay)
                 (ecb-tree-buffer-get-node-name-start-point b)))
      (should (= (overlay-end ecb-tree-buffer-highlight-overlay)
                 (ecb-tree-buffer-get-node-name-end-point b)))
      ;; highlighting survives a redisplay
      (ecb-tree-buffer-update)
      (should (= (overlay-start ecb-tree-buffer-highlight-overlay)
                 (ecb-tree-buffer-get-node-name-start-point
                  (ecb-tree-buffer-find-displayed-node-by-data/name "b"))))
      ;; unknown data removes the highlight and returns nil
      (should-not (ecb-tree-buffer-highlight-node-by-data/name "zzz" nil nil t))
      (should-not (overlay-buffer ecb-tree-buffer-highlight-overlay))
      ;; nil data removes it too
      (ecb-tree-buffer-highlight-node-by-data/name "b" nil nil t)
      (should-not (ecb-tree-buffer-highlight-node-by-data/name nil))
      (should-not (overlay-buffer ecb-tree-buffer-highlight-overlay)))))

(ert-deftest ecb-tree-buffer-highlighted-node-matches-data-name-p ()
  (ecb-tree-buffer-test-with-buffer buf
    (ecb-tree-buffer-highlight-node-by-data/name "b" "B" nil t)
    (should (ecb-tree-buffer-highlighted-node-matches-data/name-p "b" "B"))
    (should-not (ecb-tree-buffer-highlighted-node-matches-data/name-p "c" "C"))))

(ert-deftest ecb-tree-buffer-remove-node-with-redisplay ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((b (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B")))
      (ecb-tree-buffer-remove-node b t)
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf)) '("A" "C")))
      (should-not (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B"))
      (should (= (length (cl-remove-if #'string-empty-p
                                       (ecb-test-tree-buffer-lines (buffer-name buf))))
                 2)))))

(ert-deftest ecb-tree-buffer-remove-node-empty-parent-types ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((root (ecb-tree-buffer-get-root))
           (a (ecb-tree-node-find-child-by-name root "A"))
           (a2 (ecb-tree-node-find-child-by-name a "A2"))
           (a2x (ecb-tree-node-find-child-by-name a2 "A2x")))
      ;; A2x is the only child of A2 (type 1); removing it with type 1 in
      ;; EMPTY-PARENT-TYPES removes A2 too.  A (type 0) still has A1 so it
      ;; stays.
      (ecb-tree-buffer-remove-node a2x nil '(1))
      (should-not (ecb-tree-node-find-child-by-name a "A2"))
      (should (ecb-tree-node-find-child-by-name a "A1"))
      (should (ecb-tree-node-find-child-by-name root "A"))
      ;; root is never removed
      (ecb-tree-buffer-remove-node root nil)
      (should (eq (ecb-tree-buffer-get-root) root)))))

(ert-deftest ecb-tree-buffer-clear-tree-empties-root ()
  (ecb-tree-buffer-test-with-buffer buf
    (ecb-tree-buffer-clear-tree)
    (should-not (ecb-tree-node->children (ecb-tree-buffer-get-root)))
    (ecb-tree-buffer-update)
    (should (ecb-tree-buffer-empty-p))
    (should (= (ecb-tree-buffer-number-of-displayed-nodes) 0))))

(ert-deftest ecb-tree-buffer-update-node-changes-display ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((b (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B")))
      (ecb-tree-buffer-update-node b "Bee" nil 0 "bee" nil t)
      (should (string= (ecb-tree-node->name b) "Bee"))
      (should (equal (ecb-tree-node->data b) "bee"))
      (should (cl-some (lambda (l) (string-match-p "Bee" l))
                       (ecb-test-tree-buffer-lines (buffer-name buf)))))))

(ert-deftest ecb-tree-buffer-set-root-replaces-tree ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((new-root (ecb-tree-node-new-root)))
      (ecb-tree-node-new "Only" 0 "only" t new-root)
      (ecb-tree-buffer-set-root new-root)
      (ecb-tree-buffer-update)
      (should (eq (ecb-tree-buffer-get-root) new-root))
      (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf)) '("Only"))))))

(ert-deftest ecb-tree-buffer-data-store-round-trip ()
  (ecb-tree-buffer-test-with-buffer buf
    (ecb-tree-buffer-set-data-store '(1 2 3))
    (should (equal (ecb-tree-buffer-get-data-store) '(1 2 3)))))

(ert-deftest ecb-tree-buffer-real-style-falls-back-to-ascii-in-batch ()
  (ecb-tree-buffer-test-with-buffer buf
    ;; In batch there is no image support so 'image must degrade.
    (should (memq (ecb-tree-buffer-real-style 'image) '(ascii-guides ascii-no-guides)))
    (should (eq (ecb-tree-buffer-real-style 'ascii-no-guides) 'ascii-no-guides))))

(ert-deftest ecb-tree-buffer-add-image-icon-maybe-keeps-string-in-batch ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((s (ecb-tree-buffer-add-image-icon-maybe 0 1 "x name" "open")))
      (should (string= (substring-no-properties s) "x name")))))

(ert-deftest ecb-tree-buffer-node-display-name-no-shrink-when-fits ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((b (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "B")))
      (should (string= (ecb-tree-buffer-node-display-name b) "B"))
      (should (string= (ecb-tree-node->displayed-name b) "B")))))

(ert-deftest ecb-tree-buffer-node-display-name-shrinks-from-beginning ()
  (ecb-tree-buffer-test-with-buffer buf
    (let* ((long (make-string 300 ?n))
           (n (ecb-tree-node-new long 1 "long" t (ecb-tree-buffer-get-root) 'beginning)))
      (ecb-tree-buffer-update)
      (let ((shown (ecb-tree-buffer-node-display-name n)))
        (should (< (length shown) (length long)))
        (should (string-prefix-p "..." shown))))))

(ert-deftest ecb-tree-buffer-node-display-name-shrinks-at-end-for-expandable ()
  ;; shrink 'end only applies when the expand symbol comes after the name,
  ;; so this needs its own buffer with :expand-symbol-before-p nil.
  (let ((name "*ecb-tree-buffer-shrink-end-test*")
        (long (make-string 300 ?e)))
    (unwind-protect
        (let ((buf (ecb-tree-buffer-create name :frame (selected-frame)
                                       :node-data-equal-fn #'equal
                                       :tree-style 'ascii-guides
                                       :expand-symbol-before-p nil
                                       :tree-indent 2)))
          (with-current-buffer buf
            (let ((n (ecb-tree-node-new long 0 "long" nil (ecb-tree-buffer-get-root) 'end)))
              (ecb-tree-buffer-update)
              (let ((shown (ecb-tree-buffer-node-display-name n)))
                (should (< (length shown) (length long)))
                (should (string-suffix-p "..." shown))))))
      (ecb-tree-buffer-destroy name))))

(ert-deftest ecb-tree-buffer-find-common-substring ()
  (ecb-tree-buffer-test-with-buffer buf
    (should (string= (ecb-tree-buffer-find-common-substring '("foobar" "foobaz" "fooqux") "foo" t)
                     "foo"))
    (should (string= (ecb-tree-buffer-find-common-substring '("foobar" "foobaz") "foo" t)
                     "fooba"))
    (should (eq (ecb-tree-buffer-find-common-substring '("foo") "foo" t) t))))

(ert-deftest ecb-tree-buffer-gen-searchpattern-indent-prefix ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((pat (ecb-tree-buffer-gen-searchpattern-indent-prefix)))
      (should (stringp pat))
      (should (string-prefix-p "^" pat))
      (should (string-suffix-p "*" pat)))
    (should (string-suffix-p "\\{2\\}" (ecb-tree-buffer-gen-searchpattern-indent-prefix 2)))))

(ert-deftest ecb-tree-buffer-incremental-search-narrows-to-matching-node ()
  (ecb-tree-buffer-test-with-buffer buf
    (goto-char (point-min))
    ;; Simulate typing "C" by binding last-command-event.
    (let ((last-command-event ?C))
      (ecb-tree-buffer-incremental-node-search))
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point)) "C"))
    (should (string= (downcase ecb-tree-buffer-incr-searchpattern) "c"))
    ;; a non-matching key is appended to the pattern but point stays put
    (let ((last-command-event ?Z))
      (ecb-tree-buffer-incremental-node-search))
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point)) "C"))
    (should (string= (downcase ecb-tree-buffer-incr-searchpattern) "cz"))
    ;; backspace removes the last char again
    (let ((last-command-event 'backspace))
      (ecb-tree-buffer-incremental-node-search))
    (should (string= (downcase ecb-tree-buffer-incr-searchpattern) "c"))
    ;; home clears the pattern
    (let ((last-command-event 'home))
      (ecb-tree-buffer-incremental-node-search))
    (should (string= ecb-tree-buffer-incr-searchpattern ""))))

(ert-deftest ecb-tree-buffer-terminal-del-removes-last-search-char ()
  "Terminal DEL removes the last incremental-search character.
Issue #34: a terminal Backspace sends character 127.  That key is
bound to the search command and shortens the pattern, as the
graphical `backspace' and `delete' keys do.
https://github.com/ecb-org/ecb/issues/34"
  (ecb-tree-buffer-test-with-buffer buf
    (goto-char (point-min))
    (let ((last-command-event ?C))
      (ecb-tree-buffer-incremental-node-search))
    (should (eq (lookup-key ecb-tree-buffer-key-map (kbd "DEL"))
                #'ecb-tree-buffer-incremental-node-search))
    (should (eq (lookup-key ecb-tree-buffer-key-map [backspace])
                #'ecb-tree-buffer-incremental-node-search))
    (should (eq (lookup-key ecb-tree-buffer-key-map [delete])
                #'ecb-tree-buffer-incremental-node-search))
    (let ((last-command-event ?\d))
      (ecb-tree-buffer-incremental-node-search))
    (should (string= ecb-tree-buffer-incr-searchpattern ""))))

(ert-deftest ecb-tree-buffer-tab-pressed-toggles-expansion ()
  (ecb-tree-buffer-test-with-buffer buf
    (goto-char (point-min))
    (ecb-tree-buffer-tab-pressed)
    (should (ecb-tree-node->expanded (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "A")))
    (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf)) '("A" "A1" "A2" "B" "C")))
    (goto-char (point-min))
    (ecb-tree-buffer-tab-pressed)
    (should (equal (ecb-test-tree-buffer-node-names (buffer-name buf)) '("A" "B" "C")))))

(ert-deftest ecb-tree-buffer-count-subnodes-to-display ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((a (ecb-tree-node-find-child-by-name (ecb-tree-buffer-get-root) "A")))
      (should (= (ecb-tree-buffer-count-subnodes-to-display a) 0))
      (ecb-tree-buffer-expand-node a 0)
      (should (= (ecb-tree-buffer-count-subnodes-to-display a) 2))
      (ecb-tree-buffer-expand-node a 1)
      (should (= (ecb-tree-buffer-count-subnodes-to-display a) 3)))))

(ert-deftest ecb-tree-buffer-node-data-equal-p-uses-spec-function ()
  (ecb-tree-buffer-test-with-buffer buf
    (should (ecb-tree-buffer-node-data-equal-p "x" "x"))
    (should-not (ecb-tree-buffer-node-data-equal-p "x" "y"))))

(ert-deftest ecb-tree-buffer-insert-text-mouse-face-does-not-bind-mouse-highlight ()
  "The highlight argument is a local flag, not the Emacs `mouse-highlight' option."
  (with-temp-buffer
    (let ((mouse-highlight 'before)
          (seen nil))
      (ecb-tree-buffer-insert-text "node"
                               (lambda (_pos _text)
                                 (setq seen mouse-highlight))
                               nil
                               t)
      (should (eq seen 'before))
      (should (eq mouse-highlight 'before))
      (should (eq (get-text-property (point-min) 'mouse-face) 'highlight)))))

(ert-deftest ecb-tree-buffer-create-menu-builds-keymap ()
  (ecb-tree-buffer-test-with-buffer buf
    (let ((menu (ecb-tree-buffer-create-menu '((ignore "Item one")
                                           ("---")
                                           ("Sub" (ignore "Sub item"))))))
      (should (keymapp menu)))))

(ert-deftest ecb-tree-buffer-goto-line-and-current-line ()
  (ecb-tree-buffer-test-with-buffer buf
    (ecb-tree-buffer-goto-line 2)
    (should (= (ecb-tree-buffer-current-line) 2))
    (should (string= (ecb-tree-node->name (ecb-tree-buffer-get-node-at-point)) "B"))))

(provide 'ecb-tree-buffer-test)
;;; ecb-tree-buffer-test.el ends here
