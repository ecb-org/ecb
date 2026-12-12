;;; ecb-tree-buffer.el --- functions for tree buffers -*- lexical-binding: t -*-

;; Copyright (C) 2000 - 2005 Jesper Nordenberg,
;;                           Klaus Berndl,
;;                           Kevin A. Burton,
;;                           Free Software Foundation, Inc.
;; Copyright (C) 2026 Ryan Ware

;; Author: Jesper Nordenberg <mayhem@home.se>
;;         Klaus Berndl <klaus.berndl@sdm.de>
;;         Ryan Ware <ware@opensourceware.me>
;; Maintainer: Ryan Ware <ware@opensourceware.me>
;; Assisted-by: Grok:grok-4.7
;; Keywords: browser, code, programming, tools, tree
;; Created: 2000

;; This program is free software; you can redistribute it and/or modify it under
;; the terms of the GNU General Public License as published by the Free Software
;; Foundation; either version 2, or (at your option) any later version.

;; This program is distributed in the hope that it will be useful, but WITHOUT
;; ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
;; FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
;; details.

;; You should have received a copy of the GNU General Public License along with
;; GNU Emacs; see the file COPYING.  If not, write to the Free Software
;; Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.

;; $Id$

;;; Commentary:

;; Internal tree library shipped with ECB.  It is not a separate package.
;; Names use the `ecb-tree-buffer-' and `ecb-tree-node-' prefixes.
;; The previous `tree-buffer-' and `tree-node-' names are obsolete aliases.

;;; History
;;
;; For the ChangeLog of this file see the CVS-repository. For a complete
;; history of the ECB-package see the file NEWS.

;;; Code:


(eval-when-compile
  ;; to avoid compiler grips
  (require 'cl-lib))

;; Emacs
(defvar header-line-format)
(defvar message-log-max)
(defvar message-truncate-lines)
(defvar cursor-in-non-selected-windows)

;; Previous names. Callers and saved customizations keep working.
;; New code uses the `ecb-' names above.
(define-obsolete-variable-alias 'tree-buffer-debug-mode 'ecb-tree-buffer-debug-mode "2.53")
(define-obsolete-variable-alias 'tree-node-id 'ecb-tree-node-id "2.53")
(define-obsolete-variable-alias 'tree-node-id-init-value 'ecb-tree-node-id-init-value "2.53")
(define-obsolete-variable-alias 'tree-buffer-root 'ecb-tree-buffer-root "2.53")
(define-obsolete-variable-alias 'tree-buffer-displayed-nodes 'ecb-tree-buffer-displayed-nodes "2.53")
(define-obsolete-variable-alias 'tree-buffer-frame 'ecb-tree-buffer-frame "2.53")
(define-obsolete-variable-alias 'tree-buffer-key-map 'ecb-tree-buffer-key-map "2.53")
(define-obsolete-variable-alias 'tree-buffer-highlighted-node 'ecb-tree-buffer-highlighted-node "2.53")
(define-obsolete-variable-alias 'tree-buffer-highlight-overlay 'ecb-tree-buffer-highlight-overlay "2.53")
(define-obsolete-variable-alias 'tree-buffer-general-overlay 'ecb-tree-buffer-general-overlay "2.53")
(define-obsolete-variable-alias 'tree-buffer-spec 'ecb-tree-buffer-spec "2.53")
(define-obsolete-variable-alias 'tree-buffer-hscroll-number 'ecb-tree-buffer-hscroll-number "2.53")
(define-obsolete-variable-alias 'tree-buffer-sticky-parent-node-function 'ecb-tree-buffer-sticky-parent-node-function "2.53")
(define-obsolete-variable-alias 'tree-buffer-indent-with-images 'ecb-tree-buffer-indent-with-images "2.53")
(define-obsolete-variable-alias 'tree-buffer-indent-w/o-images-before-min 'ecb-tree-buffer-indent-w/o-images-before-min "2.53")
(define-obsolete-variable-alias 'tree-buffer-indent-w/o-images-after-min 'ecb-tree-buffer-indent-w/o-images-after-min "2.53")
(define-obsolete-variable-alias 'tree-buffer-incr-searchpattern-expand-prefix 'ecb-tree-buffer-incr-searchpattern-expand-prefix "2.53")
(define-obsolete-variable-alias 'tree-buffer-incr-searchpattern 'ecb-tree-buffer-incr-searchpattern "2.53")
(define-obsolete-variable-alias 'tree-buffer-last-incr-searchpattern 'ecb-tree-buffer-last-incr-searchpattern "2.53")
(define-obsolete-variable-alias 'tree-buffer-incr-searchpattern-indent-prefix 'ecb-tree-buffer-incr-searchpattern-indent-prefix "2.53")
(define-obsolete-variable-alias 'tree-buffer-data-store 'ecb-tree-buffer-data-store "2.53")
(define-obsolete-variable-alias 'tree-buffer-local-image-cache 'ecb-tree-buffer-local-image-cache "2.53")
(define-obsolete-variable-alias 'tree-buffer-images-can-be-used-init-p 'ecb-tree-buffer-images-can-be-used-init-p "2.53")
(define-obsolete-variable-alias 'tree-buffer-image-properties-emacs 'ecb-tree-buffer-image-properties-emacs "2.53")
(define-obsolete-variable-alias 'tree-buffer-image-formats 'ecb-tree-buffer-image-formats "2.53")
(define-obsolete-variable-alias 'tree-buffer-expand-symbol-length 'ecb-tree-buffer-expand-symbol-length "2.53")
(define-obsolete-variable-alias 'tree-buffer-tree-image-names 'ecb-tree-buffer-tree-image-names "2.53")
(define-obsolete-variable-alias 'tree-buffer-syntax-table 'ecb-tree-buffer-syntax-table "2.53")
(define-obsolete-variable-alias 'tree-buffer-font-lock-keywords 'ecb-tree-buffer-font-lock-keywords "2.53")
(define-obsolete-function-alias 'tree-buffer-facep 'ecb-tree-buffer-facep "2.53")
(define-obsolete-function-alias 'tree-buffer-line-beginning-pos 'ecb-tree-buffer-line-beginning-pos "2.53")
(define-obsolete-function-alias 'tree-buffer-line-end-pos 'ecb-tree-buffer-line-end-pos "2.53")
(define-obsolete-function-alias 'tree-buffer-frame-char-width 'ecb-tree-buffer-frame-char-width "2.53")
(define-obsolete-function-alias 'tree-buffer-window-display-height 'ecb-tree-buffer-window-display-height "2.53")
(define-obsolete-function-alias 'tree-buffer-event-window 'ecb-tree-buffer-event-window "2.53")
(define-obsolete-function-alias 'tree-buffer-event-buffer 'ecb-tree-buffer-event-buffer "2.53")
(define-obsolete-function-alias 'tree-buffer-event-point 'ecb-tree-buffer-event-point "2.53")
(define-obsolete-function-alias 'tree-buffer-mouse-set-point 'ecb-tree-buffer-mouse-set-point "2.53")
(define-obsolete-function-alias 'tree-buffer-event-to-key 'ecb-tree-buffer-event-to-key "2.53")
(define-obsolete-function-alias 'tree-buffer-make-overlay 'ecb-tree-buffer-make-overlay "2.53")
(define-obsolete-function-alias 'tree-buffer-overlay-put 'ecb-tree-buffer-overlay-put "2.53")
(define-obsolete-function-alias 'tree-buffer-overlay-move 'ecb-tree-buffer-overlay-move "2.53")
(define-obsolete-function-alias 'tree-buffer-overlay-delete 'ecb-tree-buffer-overlay-delete "2.53")
(define-obsolete-function-alias 'tree-buffer-overlay-kill 'ecb-tree-buffer-overlay-kill "2.53")
(define-obsolete-function-alias 'tree-buffer-run-with-idle-timer 'ecb-tree-buffer-run-with-idle-timer "2.53")
(define-obsolete-function-alias 'tree-buffer-cancel-timer 'ecb-tree-buffer-cancel-timer "2.53")
(define-obsolete-function-alias 'tree-buffer-copy-list 'ecb-tree-buffer-copy-list "2.53")
(define-obsolete-function-alias 'tree-buffer-member 'ecb-tree-buffer-member "2.53")
(define-obsolete-function-alias 'tree-buffer-position 'ecb-tree-buffer-position "2.53")
(define-obsolete-function-alias 'tree-buffer-last 'ecb-tree-buffer-last "2.53")
(define-obsolete-function-alias 'tree-buffer-first 'ecb-tree-buffer-first "2.53")
(define-obsolete-function-alias 'tree-buffer-set-elt 'ecb-tree-buffer-set-elt "2.53")
(define-obsolete-function-alias 'tree-buffer-remove-elt 'ecb-tree-buffer-remove-elt "2.53")
(define-obsolete-function-alias 'tree-buffer-aset 'ecb-tree-buffer-aset "2.53")
(define-obsolete-function-alias 'tree-buffer-nolog-message 'ecb-tree-buffer-nolog-message "2.53")
(define-obsolete-function-alias 'tree-buffer-current-line 'ecb-tree-buffer-current-line "2.53")
(define-obsolete-function-alias 'tree-buffer-goto-line 'ecb-tree-buffer-goto-line "2.53")
(define-obsolete-function-alias 'tree-buffer-debug-error 'ecb-tree-buffer-debug-error "2.53")
(define-obsolete-function-alias 'tree-node-id-init 'ecb-tree-node-id-init "2.53")
(define-obsolete-function-alias 'tree-node-id-next 'ecb-tree-node-id-next "2.53")
(define-obsolete-function-alias 'tree-node-new 'ecb-tree-node-new "2.53")
(define-obsolete-function-alias 'tree-node-indentlength 'ecb-tree-node-indentlength "2.53")
(define-obsolete-function-alias 'tree-node-linelength 'ecb-tree-node-linelength "2.53")
(define-obsolete-function-alias 'tree-node-toggle-expanded 'ecb-tree-node-toggle-expanded "2.53")
(define-obsolete-function-alias 'tree-node-indent-level 'ecb-tree-node-indent-level "2.53")
(define-obsolete-function-alias 'tree-node-new-root 'ecb-tree-node-new-root "2.53")
(define-obsolete-function-alias 'tree-node-update 'ecb-tree-node-update "2.53")
(define-obsolete-function-alias 'tree-node-add-children 'ecb-tree-node-add-children "2.53")
(define-obsolete-function-alias 'tree-node-sort-children 'ecb-tree-node-sort-children "2.53")
(define-obsolete-function-alias 'tree-node-remove-child 'ecb-tree-node-remove-child "2.53")
(define-obsolete-function-alias 'tree-node-find-child-by-data/name 'ecb-tree-node-find-child-by-data/name "2.53")
(define-obsolete-function-alias 'tree-node-remove-child-by-data/name 'ecb-tree-node-remove-child-by-data/name "2.53")
(define-obsolete-function-alias 'tree-node-find-child-by-name 'ecb-tree-node-find-child-by-name "2.53")
(define-obsolete-function-alias 'tree-node-search-subtree-by-data 'ecb-tree-node-search-subtree-by-data "2.53")
(define-obsolete-function-alias 'tree-node-search-subtree-by-id 'ecb-tree-node-search-subtree-by-id "2.53")
(define-obsolete-function-alias 'tree-node-map-subtree 'ecb-tree-node-map-subtree "2.53")
(define-obsolete-function-alias 'tree-buffer-initialize-displayed-nodes 'ecb-tree-buffer-initialize-displayed-nodes "2.53")
(define-obsolete-function-alias 'tree-buffer-number-of-displayed-nodes 'ecb-tree-buffer-number-of-displayed-nodes "2.53")
(define-obsolete-function-alias 'tree-buffer-nth-displayed-node 'ecb-tree-buffer-nth-displayed-node "2.53")
(define-obsolete-function-alias 'tree-buffer-find-displayed-node-by-data/name 'ecb-tree-buffer-find-displayed-node-by-data/name "2.53")
(define-obsolete-function-alias 'tree-buffer-search-displayed-node-list 'ecb-tree-buffer-search-displayed-node-list "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-node-nr 'ecb-tree-buffer-displayed-node-nr "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-node-linenr 'ecb-tree-buffer-displayed-node-linenr "2.53")
(define-obsolete-function-alias 'tree-buffer-add-to-displayed-nodes 'ecb-tree-buffer-add-to-displayed-nodes "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-nodes-remove-nth 'ecb-tree-buffer-displayed-nodes-remove-nth "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-nodes-remove-node 'ecb-tree-buffer-displayed-nodes-remove-node "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-nodes-replace-nth 'ecb-tree-buffer-displayed-nodes-replace-nth "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-nodes-replace-node 'ecb-tree-buffer-displayed-nodes-replace-node "2.53")
(define-obsolete-function-alias 'tree-buffer-set-displayed-nodes 'ecb-tree-buffer-set-displayed-nodes "2.53")
(define-obsolete-function-alias 'tree-buffer-displayed-nodes-copy 'ecb-tree-buffer-displayed-nodes-copy "2.53")
(define-obsolete-function-alias 'tree-buffer-map-displayed-nodes 'ecb-tree-buffer-map-displayed-nodes "2.53")
(define-obsolete-function-alias 'tree-buffer-highlighted-node-matches-data/name-p 'ecb-tree-buffer-highlighted-node-matches-data/name-p "2.53")
(define-obsolete-function-alias 'tree-buffer-spec-new 'ecb-tree-buffer-spec-new "2.53")
(define-obsolete-function-alias 'tree-buffer-set-data-store 'ecb-tree-buffer-set-data-store "2.53")
(define-obsolete-function-alias 'tree-buffer-get-data-store 'ecb-tree-buffer-get-data-store "2.53")
(define-obsolete-function-alias 'tree-buffer-images-can-be-used 'ecb-tree-buffer-images-can-be-used "2.53")
(define-obsolete-function-alias 'tree-buffer-create-image 'ecb-tree-buffer-create-image "2.53")
(define-obsolete-function-alias 'tree-buffer-image-type-available-p 'ecb-tree-buffer-image-type-available-p "2.53")
(define-obsolete-function-alias 'tree-buffer-real-style 'ecb-tree-buffer-real-style "2.53")
(define-obsolete-function-alias 'tree-buffer-ascii-symbol-4-image-name 'ecb-tree-buffer-ascii-symbol-4-image-name "2.53")
(define-obsolete-function-alias 'tree-buffer-add-image-icon-maybe 'ecb-tree-buffer-add-image-icon-maybe "2.53")
(define-obsolete-function-alias 'tree-buffer-image-cache-get 'ecb-tree-buffer-image-cache-get "2.53")
(define-obsolete-function-alias 'tree-buffer-image-cache-put 'ecb-tree-buffer-image-cache-put "2.53")
(define-obsolete-function-alias 'tree-buffer-find-image 'ecb-tree-buffer-find-image "2.53")
(define-obsolete-function-alias 'tree-buffer-get-node-name-start-column 'ecb-tree-buffer-get-node-name-start-column "2.53")
(define-obsolete-function-alias 'tree-buffer-get-node-name-start-point 'ecb-tree-buffer-get-node-name-start-point "2.53")
(define-obsolete-function-alias 'tree-buffer-get-node-name-end-point 'ecb-tree-buffer-get-node-name-end-point "2.53")
(define-obsolete-function-alias 'tree-buffer-point-at-expand-symbol-p 'ecb-tree-buffer-point-at-expand-symbol-p "2.53")
(define-obsolete-function-alias 'tree-buffer-point-at-node-name-p 'ecb-tree-buffer-point-at-node-name-p "2.53")
(define-obsolete-function-alias 'tree-buffer-get-node-at-point 'ecb-tree-buffer-get-node-at-point "2.53")
(define-obsolete-function-alias 'tree-buffer-select 'ecb-tree-buffer-select "2.53")
(define-obsolete-function-alias 'tree-buffer-node-data-equal-p 'ecb-tree-buffer-node-data-equal-p "2.53")
(define-obsolete-function-alias 'tree-buffer-get-node-facer 'ecb-tree-buffer-get-node-facer "2.53")
(define-obsolete-function-alias 'tree-buffer-pos-hor-visible-p 'ecb-tree-buffer-pos-hor-visible-p "2.53")
(define-obsolete-function-alias 'tree-buffer-get-event-column 'ecb-tree-buffer-get-event-column "2.53")
(define-obsolete-function-alias 'tree-buffer-hscroll 'ecb-tree-buffer-hscroll "2.53")
(define-obsolete-function-alias 'tree-buffer-mouse-hscroll 'ecb-tree-buffer-mouse-hscroll "2.53")
(define-obsolete-function-alias 'tree-buffer-count-subnodes-to-display 'ecb-tree-buffer-count-subnodes-to-display "2.53")
(define-obsolete-function-alias 'tree-buffer-recenter 'ecb-tree-buffer-recenter "2.53")
(define-obsolete-function-alias 'tree-buffer-remove-highlight 'ecb-tree-buffer-remove-highlight "2.53")
(define-obsolete-function-alias 'tree-buffer-highlight-node-by-data/name 'ecb-tree-buffer-highlight-node-by-data/name "2.53")
(define-obsolete-function-alias 'tree-buffer-help-echo-fn 'ecb-tree-buffer-help-echo-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-merge-face 'ecb-tree-buffer-merge-face "2.53")
(define-obsolete-function-alias 'tree-buffer-insert-text 'ecb-tree-buffer-insert-text "2.53")
(define-obsolete-function-alias 'tree-buffer-node-display-name 'ecb-tree-buffer-node-display-name "2.53")
(define-obsolete-function-alias 'tree-buffer-insert-node-display 'ecb-tree-buffer-insert-node-display "2.53")
(define-obsolete-function-alias 'tree-buffer-gen-guide-strings 'ecb-tree-buffer-gen-guide-strings "2.53")
(define-obsolete-function-alias 'tree-buffer-add-node 'ecb-tree-buffer-add-node "2.53")
(define-obsolete-function-alias 'tree-buffer-update-node 'ecb-tree-buffer-update-node "2.53")
(define-obsolete-function-alias 'tree-buffer-clear-tree 'ecb-tree-buffer-clear-tree "2.53")
(define-obsolete-function-alias 'tree-buffer-remove-node 'ecb-tree-buffer-remove-node "2.53")
(define-obsolete-function-alias 'tree-buffer-build-tree-buffer-display 'ecb-tree-buffer-build-tree-buffer-display "2.53")
(define-obsolete-function-alias 'tree-buffer-display-in-general-face 'ecb-tree-buffer-display-in-general-face "2.53")
(define-obsolete-function-alias 'tree-buffer-empty-p 'ecb-tree-buffer-empty-p "2.53")
(define-obsolete-function-alias 'tree-buffer-run-after-update-hook 'ecb-tree-buffer-run-after-update-hook "2.53")
(define-obsolete-function-alias 'tree-buffer-update 'ecb-tree-buffer-update "2.53")
(define-obsolete-function-alias 'tree-buffer-scroll-window 'ecb-tree-buffer-scroll-window "2.53")
(define-obsolete-function-alias 'tree-buffer-expand-node 'ecb-tree-buffer-expand-node "2.53")
(define-obsolete-function-alias 'tree-buffer-expand-node-internal 'ecb-tree-buffer-expand-node-internal "2.53")
(define-obsolete-function-alias 'tree-buffer-set-root 'ecb-tree-buffer-set-root "2.53")
(define-obsolete-function-alias 'tree-buffer-get-root 'ecb-tree-buffer-get-root "2.53")
(define-obsolete-function-alias 'tree-buffer-gen-searchpattern-indent-prefix 'ecb-tree-buffer-gen-searchpattern-indent-prefix "2.53")
(define-obsolete-function-alias 'tree-buffer-find-common-substring 'ecb-tree-buffer-find-common-substring "2.53")
(define-obsolete-function-alias 'tree-buffer-incremental-node-search 'ecb-tree-buffer-incremental-node-search "2.53")
(define-obsolete-function-alias 'tree-buffer-create-menu-emacs 'ecb-tree-buffer-create-menu-emacs "2.53")
(define-obsolete-function-alias 'tree-buffer-create-menu 'ecb-tree-buffer-create-menu "2.53")
(define-obsolete-function-alias 'tree-buffer-create-menus 'ecb-tree-buffer-create-menus "2.53")
(define-obsolete-function-alias 'tree-buffer-show-node-menu-keyboard 'ecb-tree-buffer-show-node-menu-keyboard "2.53")
(define-obsolete-function-alias 'tree-buffer-popup-menu 'ecb-tree-buffer-popup-menu "2.53")
(define-obsolete-function-alias 'tree-buffer-show-node-menu 'ecb-tree-buffer-show-node-menu "2.53")
(define-obsolete-function-alias 'tree-buffer-show-modeline-menu 'ecb-tree-buffer-show-modeline-menu "2.53")
(define-obsolete-function-alias 'tree-buffer-defpopup-command 'ecb-tree-buffer-defpopup-command "2.53")
(define-obsolete-function-alias 'tree-buffer-tab-pressed 'ecb-tree-buffer-tab-pressed "2.53")
(define-obsolete-function-alias 'tree-buffer-arrow-pressed 'ecb-tree-buffer-arrow-pressed "2.53")
(define-obsolete-function-alias 'tree-buffer-sticky-default-indent-string 'ecb-tree-buffer-sticky-default-indent-string "2.53")
(define-obsolete-function-alias 'tree-buffer-stickynode-header-line-format 'ecb-tree-buffer-stickynode-header-line-format "2.53")
(define-obsolete-function-alias 'tree-buffer-goto-sticky-node 'ecb-tree-buffer-goto-sticky-node "2.53")
(define-obsolete-function-alias 'tree-buffer-stickynode-fetch-stickyline 'ecb-tree-buffer-stickynode-fetch-stickyline "2.53")
(define-obsolete-function-alias 'tree-buffer-create-mouse-key 'ecb-tree-buffer-create-mouse-key "2.53")
(define-obsolete-function-alias 'tree-buffer-create 'ecb-tree-buffer-create "2.53")
(define-obsolete-function-alias 'tree-buffer-destroy 'ecb-tree-buffer-destroy "2.53")
(define-obsolete-function-alias 'tree-node-p 'ecb-tree-node-p "2.53")
(define-obsolete-function-alias 'tree-buffer-spec-p 'ecb-tree-buffer-spec-p "2.53")
(define-obsolete-function-alias 'tree-node->name 'ecb-tree-node->name "2.53")
(define-obsolete-function-alias 'tree-node->type 'ecb-tree-node->type "2.53")
(define-obsolete-function-alias 'tree-node->data 'ecb-tree-node->data "2.53")
(define-obsolete-function-alias 'tree-node->children 'ecb-tree-node->children "2.53")
(define-obsolete-function-alias 'tree-node->parent 'ecb-tree-node->parent "2.53")
(define-obsolete-function-alias 'tree-node->shrink-name 'ecb-tree-node->shrink-name "2.53")
(define-obsolete-function-alias 'tree-node->shrink-name-spec 'ecb-tree-node->shrink-name-spec "2.53")
(define-obsolete-function-alias 'tree-node->expandable 'ecb-tree-node->expandable "2.53")
(define-obsolete-function-alias 'tree-node->expanded 'ecb-tree-node->expanded "2.53")
(define-obsolete-function-alias 'tree-node->displayed-name 'ecb-tree-node->displayed-name "2.53")
(define-obsolete-function-alias 'tree-node->indentstr 'ecb-tree-node->indentstr "2.53")
(define-obsolete-function-alias 'tree-node->id 'ecb-tree-node->id "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->tree-indent 'ecb-tree-buffer-spec->tree-indent "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->menu-creator 'ecb-tree-buffer-spec->menu-creator "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->menu-titles 'ecb-tree-buffer-spec->menu-titles "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->modeline-menu-creator 'ecb-tree-buffer-spec->modeline-menu-creator "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->sticky-parent-p 'ecb-tree-buffer-spec->sticky-parent-p "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->sticky-indent-string 'ecb-tree-buffer-spec->sticky-indent-string "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->sticky-parent-fn 'ecb-tree-buffer-spec->sticky-parent-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->type-facer 'ecb-tree-buffer-spec->type-facer "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->expand-symbol-before-p 'ecb-tree-buffer-spec->expand-symbol-before-p "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->mouse-action-trigger 'ecb-tree-buffer-spec->mouse-action-trigger "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->is-click-valid-fn 'ecb-tree-buffer-spec->is-click-valid-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->node-selected-fn 'ecb-tree-buffer-spec->node-selected-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->node-expanded-fn 'ecb-tree-buffer-spec->node-expanded-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->node-collapsed-fn 'ecb-tree-buffer-spec->node-collapsed-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->node-mouse-over-fn 'ecb-tree-buffer-spec->node-mouse-over-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->mouse-highlight-fn 'ecb-tree-buffer-spec->mouse-highlight-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->node-data-equal-fn 'ecb-tree-buffer-spec->node-data-equal-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->after-update-hook 'ecb-tree-buffer-spec->after-update-hook "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->maybe-empty-node-types 'ecb-tree-buffer-spec->maybe-empty-node-types "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->leaf-node-types 'ecb-tree-buffer-spec->leaf-node-types "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->general-face 'ecb-tree-buffer-spec->general-face "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->incr-search-additional-pattern 'ecb-tree-buffer-spec->incr-search-additional-pattern "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->incr-search-p 'ecb-tree-buffer-spec->incr-search-p "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->reduce-tree-for-incr-search-fn 'ecb-tree-buffer-spec->reduce-tree-for-incr-search-fn "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->hor-scroll-step 'ecb-tree-buffer-spec->hor-scroll-step "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->default-images-dir 'ecb-tree-buffer-spec->default-images-dir "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->additional-images-dir 'ecb-tree-buffer-spec->additional-images-dir "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->image-file-prefix 'ecb-tree-buffer-spec->image-file-prefix "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->style 'ecb-tree-buffer-spec->style "2.53")
(define-obsolete-function-alias 'tree-buffer-spec->ascii-guide-face 'ecb-tree-buffer-spec->ascii-guide-face "2.53")


;; miscellaneous differences

 ;; GNU Emacs
(defalias 'ecb-tree-buffer-facep 'facep)
(defalias 'ecb-tree-buffer-line-beginning-pos 'line-beginning-position)
(defalias 'ecb-tree-buffer-line-end-pos 'line-end-position)
(defalias 'ecb-tree-buffer-frame-char-width 'frame-char-width)
(defalias 'ecb-tree-buffer-window-display-height 'window-text-height)

(defun ecb-tree-buffer-event-window (event)
  (posn-window (event-start event)))

(defun ecb-tree-buffer-event-buffer (event)
  (window-buffer (ecb-tree-buffer-event-window event)))

(defun ecb-tree-buffer-event-point (event)
  (posn-point (event-start event)))

(defalias 'ecb-tree-buffer-mouse-set-point 'mouse-set-point)

(defun ecb-tree-buffer-event-to-key (event)
  (let ((type (event-basic-type event)))
    (cl-case type
      ((mouse-1 mouse-2 mouse-3) 'mouse-release)
      ((down-mouse-1 down-mouse-2 down-mouse-3) 'mouse-press)
      (otherwise (event-basic-type event)))))

;; overlay/extend stuff

(defalias 'ecb-tree-buffer-make-overlay   'make-overlay)
(defalias 'ecb-tree-buffer-overlay-put    'overlay-put)
(defalias 'ecb-tree-buffer-overlay-move   'move-overlay)
(defalias 'ecb-tree-buffer-overlay-delete 'delete-overlay)
(defalias 'ecb-tree-buffer-overlay-kill   'delete-overlay)

;; timer stuff

(defalias 'ecb-tree-buffer-run-with-idle-timer 'run-with-idle-timer)
(defalias 'ecb-tree-buffer-cancel-timer 'cancel-timer)


;; basic utilities

(defun ecb-tree-buffer-copy-list (list)
  "Return a copy of a LIST, which may be a dotted list.
The elements of the list are not copied, just the list structure itself."
  (if (fboundp 'copy-sequence)
      (copy-sequence list)
    (if (consp list)
        (let ((res nil))
          (while (consp list) (push (pop list) res))
          (prog1 (nreverse res) (setcdr res list)))
      (car list))))

(defun ecb-tree-buffer-member (item list &optional test-fcn)
  "Find the first occurrence of ITEM in LIST.
Return the sublist of LIST whose car is ITEM. Comparison is done with `equal'
unless TEST-FCN is not nil: In this case TEST-FCN will be used to compare ITEM
with the elements of LIST. If TEST-FCN is `eq' then `memq' is called for
optimization."
  (if test-fcn
      (if (eq test-fcn 'eq)
          ;; some optimization
          (memq item list)
        (progn
          (while (and list (not (funcall test-fcn item (car list))))
            (setq list (cdr list)))
          list))
    (member item list)))

(defun ecb-tree-buffer-position (seq elem &optional test-fcn)
  "Return the position of ELEM within SEQ counting from 0. Comparison is done
with `equal' unless TEST-FCN is not nil: In this case TEST-FCN will be used to
compare ITEM with the elements of SEQ."
  (if (listp seq)
      (let ((pos (- (length seq) (length (ecb-tree-buffer-member elem seq test-fcn)))))
        (if (= pos (length seq))
            nil
          pos))
    (catch 'found
      (dotimes (i (length seq))
        (if (funcall (or test-fcn 'equal) elem (aref seq i))
            (throw 'found i)))
      nil)))

(defun ecb-tree-buffer-last (seq)
  "Return the last elem of the sequence SEQ."
  (if (listp seq)
      (car (last seq))
    (if (> (length seq) 0)
        (aref seq (1- (length seq)))
      nil)))

(defun ecb-tree-buffer-first (seq)
  "Return the first elem of the sequence SEQ."
  (if (listp seq)
      (car seq)
    (if (> (length seq) 0)
        (aref seq 0)
      nil)))


(defun ecb-tree-buffer-set-elt (seq n val)
  "Set VAL as new N-th element of SEQ. SEQ can be any sequence. SEQ will be
changed because this is desctructive function. SEQ is returned.
N is an argument."
  (if (listp seq)
      (setcar (nthcdr n seq) val)
    (aset seq n val))
  seq)

(defun ecb-tree-buffer-remove-elt (seq n)
  "Remove N-th element from SEQ. SEQ can be any sequence. SEQ will be
changed because this is desctructive function. SEQ is returned.
N is an argument."
  (delq 'ecb-tree-buffer-remove-marker
        (ecb-tree-buffer-set-elt seq n 'ecb-tree-buffer-remove-marker)))

(defsubst ecb-tree-buffer-aset (array idx newelt)
  "Same as `aset' but returns changed ARRAY.
IDX is an argument.
NEWELT is an argument."
  (aset array idx newelt)
  array)

(defun ecb-tree-buffer-nolog-message (&rest args)
  "Works exactly like `message' but does not log the message
ARGS is an argument."
  (let ((msg (cond ((or (null args)
                        (null (car args)))
                    nil)
                   ((null (cdr args))
                    (car args))
                   (t
                    (apply 'format args)))))
    ;; Now message is either nil or the formated string.
    ;; Emacs way of preventing log messages.
    (let ((message-log-max nil)
          (message-truncate-lines nil))
      (if msg
          (message "%s" msg)
        (message nil)))
    msg))

(defsubst ecb-tree-buffer-current-line ()
  "Return the current line-number - the first line in a buffer has number 1."
  (+ (count-lines 1 (point)) (if (= (current-column) 0) 1 0)))

(defun ecb-tree-buffer-goto-line (line)
  "Goto LINE, counting from line 1 at beginning of buffer.

This function doesn't set the mark."
  ;; Move to the specified line number in that buffer.
  (save-restriction
    (widen)
    (goto-char 1)
    (if (eq selective-display t)
        (re-search-forward "[\n\C-m]" nil 'end (1- line))
      (forward-line (1- line)))))

;; debugging

(defvar ecb-tree-buffer-debug-mode nil
  "If not nil then all functions of tree-buffer which are debug-able write
debug-messages to the message-log of Emacs. Ensure that this variable is opnlx
not nil if you want find or report an error!")

(defun ecb-tree-buffer-debug-error (&rest args)
  "Run ARGS through `format' and write it to the *Messages*-buffer.
Do nothing if `ecb-tree-buffer-debug-mode' is nil!"
  (when ecb-tree-buffer-debug-mode
    (message (concat (format "Tree-buffer-debug: [%s] "
                             (format-time-string "%H:%M:%S"))
                     (apply 'format args)))))

;; tree-node

;; Klaus Berndl <klaus.berndl@sdm.de>: hmmm, we can not uses this in
;; ecb-tree-node-new if we want an own id-gen for each tree-buffer (reason: not
;; all ecb-tree-node-new are called with the tree-buffer the current buffer, e.g.
;; ecb-add-tags runs not with method-buffer as current tree-buffer)...we can
;; it use if we use one id-gen for all tree-buffers....
(defvar ecb-tree-node-id nil)

(defconst ecb-tree-node-id-init-value -268435456)

(defun ecb-tree-node-id-init ()
  (setq ecb-tree-node-id ecb-tree-node-id-init-value))

(ecb-tree-node-id-init)

(defsubst ecb-tree-node-id-next ()
  (setq ecb-tree-node-id (1+ ecb-tree-node-id)))

(cl-defstruct (ecb-tree-node
              (:constructor -tree-node-new)
              (:copier nil)
              (:conc-name ecb-tree-node->))
  name
  type
  data
  children
  parent
  shrink-name
  shrink-name-spec
  expandable
  expanded
  displayed-name
  indentstr
  id)

(defun ecb-tree-node-new (name type data &optional not-expandable parent
                           shrink-name shrink-name-spec)
  "Create a new tree-node which can be displayed in a tree-buffer.
A tree-node can have the following slots:

  NAME: The name of the node. Regardless how the node is displayed; see
  SHRINK-NAME and DISPLAYED-NAME.

  TYPE: The type of the node; must currently be an interger!

  DATA: The data of the node; can be arbitrary lisp-structures.

  EXPANDED: If not nil then the node is currently expanded, means its children
  are visible.

  PARENT: The parent tree-node.

  SHRINK-NAME: Decides if the NAME can be shortened when displayed in a
  narrow tree buffer window. The following values are valid:
  - beginning: The NAME is truncated at the beginning so the end is always
    visible. The shrinking can be specified in more detail with
    SHRINK-NAME-SPEC (s.b.)
  - end: The NAME is truncated at the end. If the tree-node is EXPANDABLE the
    name is truncated so that the expand symbol is visible.
  - nil: The NAME is never truncated. In this case DISPLAYED-NAME is equal to
    NAME.

  SHRINK-NAME-SPEC: nil or a 3 element-list which defines exactly
  how to shrink the node-name from beginning. The first element
  is a 0-based starting position in the NAME where shrinking
  should start if the name has to be shrinked from beginning
  (see SHRINK-NAME) - if nil then 0 is used, i.e. shrinking
  starts at beginning of NAME. The second element is a string
  which is used as token to indicate the shrinking (e.g.
  \"-->\") - if nil then \"...\" is used. The third element is
  the number of chars of the node-name which should remain as
  visible (counted from the end of node-name) - if nil then 5 is
  used. This slot is ignored if SHRINK-NAME is `end' or nil.

  CHILDREN: List of children tree-nodes.

  EXPANDABLE: If not nil then the node is expandable means has children.

  INDENTSTR: Containes the full indentation-string for the node. So a single
  node can easily be redrawn.

  DISPLAYED-NAME: Contains the current displayed name of the node. The
  displayed name can be different from the NAME according to the value of
  SHRINK-NAME.

For all parameters except NOT-EXPANDABLE the description is available in the
slot-list above. If the first optional argument NOT-EXPANDABLE is set to not
nil then the slot EXPANDABLE will be set to nil; otherwise to t.

See Info node `(ecb)tree-buffer' for all details of using tree-nodes."
  (let* ((new-id (ecb-tree-node-id-next))
         (n (-tree-node-new :id new-id
                            :name name
                            :type type
                            :data data
                            :expandable (not not-expandable)
                            :parent parent
                            :shrink-name shrink-name
                            :shrink-name-spec (or shrink-name-spec
                                                  '(0 "..." 5))
                            :children nil
                            :expanded nil
                            :displayed-name nil
                            :indentstr nil)))
    (when (and parent (ecb-tree-node-p parent))
      (ecb-tree-node-add-children parent n))
    n))

(defsubst ecb-tree-node-indentlength (node)
  "Return the length of slot INDENTSTR.
NODE is an argument."
  (length (ecb-tree-node->indentstr node)))

(defsubst ecb-tree-node-linelength (node)
  "Return the length of the full node display in current tree-buffer.
This is the length of the indentation (slot INDENTSTR) plus the length of the
slot DISPLAYED-NAME of NODE."
  (+ (length (ecb-tree-node->displayed-name node))
     (ecb-tree-node-indentlength node)))

(defsubst ecb-tree-node-toggle-expanded (node)
  "Toggle the value of slot EXPANDED.
NODE is an argument."
  (setf (ecb-tree-node->expanded node) (not (ecb-tree-node->expanded node))))

(defun ecb-tree-node-indent-level (node)
  "Return indentation-level of NODE.
Top-level nodes (children of the root-node) have level 0."
  (let ((parent (ecb-tree-node->parent node)))
    (if (eq parent (ecb-tree-buffer-get-root))
        0
      (1+ (ecb-tree-node-indent-level parent)))))

(defun ecb-tree-node-new-root ()
  "Creates a new root node.
The root node has always NAME=\"root\", TYPE=-1 and DATA=nil. The root node
will not be displayed. Only the root-node is allowed to have as TYPE -1!"
  (ecb-tree-node-new "root" -1 nil))

(defun ecb-tree-node-update (node name type data expandable shrink-name)
  "Update NODE with setable datas.
Each of the arguments NAME, SHRINK-NAME, TYPE, DATA and EXPANDABLE can have
the special value `use-old-value'; this means that this attribute/slot of NODE
will not be updated."
  (unless (eq name 'use-old-value)
    (setf (ecb-tree-node->name node) name))
  (unless (eq shrink-name 'use-old-value)
    (setf (ecb-tree-node->shrink-name node) shrink-name))
  (unless (eq type 'use-old-value)
    (setf (ecb-tree-node->type node) type))
  (unless (eq data 'use-old-value)
    (setf (ecb-tree-node->data node) data))
  (unless (eq expandable 'use-old-value)
    (setf (ecb-tree-node->expandable node) expandable)))

(defun ecb-tree-node-add-children (node children &optional at-beginning)
  "Add new CHILDREN to the already existing children of NODE.
If the optional arg AT_BEGINNING is not nil then the new CHILDREN will be
added to the beginning of the existing children of NODE otherwise to the end
\(default). CHILDREN must be either a single tree-node object or a list of
tree-nodes."
  (let ((c-list (cl-typecase children
                  (ecb-tree-node (list children))
                  (list children)
                  (otherwise
                   (error "Children must be either a single tree-node or a list of tree-nodes.")))))
    ;; set NODE as parent of all new CHILDREN
    (dolist (c c-list)
      (setf (ecb-tree-node->parent c) node))
    ;; add the new CHILDREN to the existing ones
    (setf (ecb-tree-node->children node)
          (if at-beginning
              (append c-list (ecb-tree-node->children node))
            (append (ecb-tree-node->children node) c-list)))))

(defsubst ecb-tree-node-sort-children (node sortfn)
  "Run `sort' for the children of NODE with SORTFN as sorting-function.
SORTFN must be a function acceptable by `sort'. The sorted children-list
become the new children of NODE."
  (setf (ecb-tree-node->children node)
        (sort (ecb-tree-node->children node) sortfn)))

(defsubst ecb-tree-node-remove-child (node child)
  "Removes the CHILD from the childrens of NODE."
  (setf (ecb-tree-node->parent child) nil)
  (setf (ecb-tree-node->children node)
        (delq child (ecb-tree-node->children node))))

(defun ecb-tree-node-find-child-by-data/name (node child-data &optional child-name)
  "Finds the first child with the given CHILD-DATA.
CHILD-DATA will be compared with the data of each children of NODE by calling
`ecb-tree-buffer-node-data-equal-p'.
If CHILD-NAME is set then also the name of the child will be compared with
CHILD-NAME and must match."
  (catch 'exit
    (dolist (child (ecb-tree-node->children node))
      (when (and (ecb-tree-buffer-node-data-equal-p (ecb-tree-node->data child)
                                                child-data)
                 (or (null child-name)
                     (string= child-name (ecb-tree-node->name child))))
        (throw 'exit child)))))

(defun ecb-tree-node-remove-child-by-data/name (node child-data &optional child-name)
  "Removes the first child with the given CHILD-DATA.
Returns the removed child. CHILD-DATA will be compared with the data of each
children of NODE by calling `ecb-tree-buffer-node-data-equal-p'.
If CHILD-NAME is set then also the name of the child will be compared with
CHILD-NAME and must match."
  (catch 'exit
    (let ((last-cell nil)
	  (cell (ecb-tree-node->children node)))
      (while cell
	(when (and (ecb-tree-buffer-node-data-equal-p (ecb-tree-node->data (car cell))
                                                  child-data)
                   (or (null child-name)
                       (string= child-name (ecb-tree-node->name (car cell)))))
	  (if last-cell
	      (setcdr last-cell (cdr cell))
	    (setf (ecb-tree-node->children node) (cdr cell)))
	  (setcdr cell nil)
	  (setf (ecb-tree-node->parent (car cell)) nil)
	  (throw 'exit cell))
	(setq last-cell cell)
	(setq cell (cdr cell))))))

(defun ecb-tree-node-find-child-by-name (node child-name)
  "Return the first child of NODE with name CHILD-NAME."
  (catch 'exit
    (dolist (child (ecb-tree-node->children node))
      (when (equal (ecb-tree-node->name child) child-name)
        (throw 'exit child)))))

;; TODO: Klaus Berndl <klaus.berndl@sdm.de>: if the version with map-subtree
;; is too slow reuse the following code
;; (defun ecb-tree-node-search-subtree-by-data (start-node data)
;;   "Search the full subtree of START-NODE for the first (sub-)node with DATA.
;; The \"full subtree\" means the START-NODE itself, its children, their
;; grandchildren
;; etc. The search is done by a depth-first-search. Data-comparison is performed
;; with `ecb-tree-buffer-node-data-equal-p'."
;;   (if (ecb-tree-buffer-node-data-equal-p data (ecb-tree-node->data start-node))
;;       start-node
;;     (catch 'exit
;;       (dolist (child (ecb-tree-node->children start-node))
;; 	(let ((n (ecb-tree-node-search-subtree-by-data child data)))
;; 	  (when n
;; 	    (throw 'exit n)))))))

(defun ecb-tree-node-search-subtree-by-data (start-node data)
  "Search the full subtree of START-NODE for the first (sub-)node with DATA.
The \"full subtree\" means the START-NODE itself, its children, their
grandchildren
etc. The search is done by a depth-first-search. Data-comparison is performed
with `ecb-tree-buffer-node-data-equal-p'."
  (car (delq nil
             (ecb-tree-node-map-subtree start-node
                                    (function
                                     (lambda (n)
                                       (if (ecb-tree-buffer-node-data-equal-p
                                            data
                                            (ecb-tree-node->data n))
                                           n)))))))

;; TODO: Klaus Berndl <klaus.berndl@sdm.de>: if the version with map-subtree
;; is too slow reuse the following code
;; (defun ecb-tree-node-search-subtree-by-id (start-node node-id)
;;   "Search the full subtree of START-NODE for the first (sub-)node with NODE-ID.
;; The \"full subtree\" means the START-NODE itself, its children, their
;; grandchildren
;; etc. The search is done by a depth-first-search."
;;   (if (= node-id (ecb-tree-node->id start-node))
;;       start-node
;;     (catch 'exit
;;       (dolist (child (ecb-tree-node->children start-node))
;; 	(let ((n (ecb-tree-node-search-subtree-by-id child node-id)))
;; 	  (when n
;; 	    (throw 'exit n)))))))

(defun ecb-tree-node-search-subtree-by-id (start-node node-id)
  "Search the full subtree of START-NODE for the first (sub-)node with NODE-ID.
The \"full subtree\" means the START-NODE itself, its children, their
grandchildren
etc. The search is done by a depth-first-search."
  (car (delq nil
             (ecb-tree-node-map-subtree start-node
                                    (function (lambda (n)
                                                (if (= node-id (ecb-tree-node->id n))
                                                    n)))))))

;; (defun ecb-tree-buffer-map-test ()
;;   (let ((id (ecb-overlay-get
;;              (ecb--semantic-tag-overlay
;;               (ecb--semantic-current-tag)) 'ECB-tree-node-id)))
;;     (ecb-exec-in-window ecb-methods-buffer-name
;;       (message (ecb-tree-node->name (ecb-tree-node-search-subtree-by-id
;;                                  (ecb-tree-buffer-get-root)
;;                                  id))))))

(defun ecb-tree-node-map-subtree (start-node map-fcn)
  "Apply MAP-FCN to full subtree of START-NODE and make a list of the results.
MAP-FCN is a function which gets a node of this subtree as argument.

Full subtree means the START-NODE itself and all its children and
all the grandchildren and so on; to each of these nodes MAP-FCN
is applied. If START-NODE is the root-node of current tree-buffer
then the START-NODE itself is not passed to MAP-FCN.

Often it is recommendable to apply a `delq' nil to the result
when the MAP-FCN does only perform for certain nodes, i.e. return
not nil only for certain nodes.

The subtree is walked by a depth-first-walk."
  (let ((result (unless (equal start-node (ecb-tree-buffer-get-root))
                  (mapcar map-fcn (list start-node)))))
    (dolist (child (ecb-tree-node->children start-node))
      (setq result
            (append result (ecb-tree-node-map-subtree child map-fcn))))
    result))

;; (defun ecb-tree-node-map-subtree-test ()
;;   (save-excursion
;;     (set-buffer ecb-methods-buffer-name)
;;     (let ((reslist (ecb-tree-node-map-subtree
;;                     (ecb-tree-buffer-get-root)
;;                     (function
;;                      (lambda (node)
;;                        (when (= (ecb-tree-node->type node)
;;                                 ecb-methods-nodetype-tag)
;;                          (ecb--semantic-tag-name (ecb-tree-node->data node))))))))
;;       reslist)))


;; ------- tree-buffer local variables ----------------------------------

(defvar ecb-tree-buffer-root nil
  "The (not displayed) root-node of each tree-buffer.
The value is buffer-local in each tree-buffer.")

(defvar ecb-tree-buffer-displayed-nodes nil
  "Contains all the current visible nodes of current tree-buffer in
top-to-bottom order. This variable is buffer-local in each tree-buffer!")

(defsubst ecb-tree-buffer-initialize-displayed-nodes ()
  "Initialize the `ecb-tree-buffer-displayed-nodes' with nil."
  (setq ecb-tree-buffer-displayed-nodes nil))

(defsubst ecb-tree-buffer-number-of-displayed-nodes ()
  "Return the number of current displayed nodes."
  (length ecb-tree-buffer-displayed-nodes))

(defsubst ecb-tree-buffer-nth-displayed-node (n)
  "Return the N-th displayed node of current tree-buffer.
Counts from 0 whereas the 0-th node is the topmost displayed node.
N is an argument."
  (nth n ecb-tree-buffer-displayed-nodes))

(defun ecb-tree-buffer-find-displayed-node-by-data/name (node-data &optional
                                                               node-name start-node)
  "Find the first displayed node in current tree-buffer having data NODA-DATA.
When START-NODE is nil then all currently visible nodes are searched beginning
with the first one otherwise START-NODE is the startpoint for the search.

If NODE-NAME is not nil then it must be A STRING and only a node
is found which has the same node-NAME.

If the search has success then the found node is returend.
NODE-DATA is an argument."
  (catch 'exit
    (let ((node-list (if (or (null start-node)
                             (eq start-node (ecb-tree-buffer-get-root)))
                         ecb-tree-buffer-displayed-nodes
                       ;; we need that sub-list of ecb-tree-buffer-displayed-nodes
                       ;; which has the start-node as first elem. But we can
                       ;; not calling `member' for this search because this
                       ;; can result in a stack-overflow in equal for large
                       ;; node-lists especially with complex-data (e.g.
                       ;; semantic tags). Therefore we use `memq'.
                       (or (ecb-tree-buffer-member start-node
                                               ecb-tree-buffer-displayed-nodes
                                               'eq)
                           ecb-tree-buffer-displayed-nodes))))
      (dolist (node node-list)
        (when (and (ecb-tree-buffer-node-data-equal-p (ecb-tree-node->data node)
                                                  node-data)
                   (or (null node-name)
                       (and (stringp node-name)
                            (string= (ecb-tree-node->name node) node-name))))
          (throw 'exit node))))))

(defun ecb-tree-buffer-search-displayed-node-list (search-fcn)
  "Call SEARCH-FCN for each currently visible node in current tree-buffer.
Return the first node for which SEARCH-FCN returns not nil."
  (catch 'exit
    (dolist (node ecb-tree-buffer-displayed-nodes)
      (when (funcall search-fcn node)
        (throw 'exit node)))))

(defun ecb-tree-buffer-displayed-node-nr (node)
  "Return the number of NODE in the node-sequence of current tree-buffer.
Nodes are compared by `eq'! Number is counted from 0 whereas the topmost
displayed node ha number 0."
  (ecb-tree-buffer-position ecb-tree-buffer-displayed-nodes node 'eq))

(defun ecb-tree-buffer-displayed-node-linenr (node)
  "Return the line-number of NODE in current tree-buffer.
Nodes are compared by `eq'."
  (1+ (ecb-tree-buffer-displayed-node-nr node)))

(defsubst ecb-tree-buffer-add-to-displayed-nodes (node)
  "Add NODE at the end of the displayed nodes
`ecb-tree-buffer-displayed-nodes'."
  (setq ecb-tree-buffer-displayed-nodes
        (append ecb-tree-buffer-displayed-nodes (list node))))

(defsubst ecb-tree-buffer-displayed-nodes-remove-nth (n)
  "Remove the N-th node from the displayed nodes
`ecb-tree-buffer-displayed-nodes'.
N is an argument."
  (ecb-tree-buffer-remove-elt ecb-tree-buffer-displayed-nodes n))

(defsubst ecb-tree-buffer-displayed-nodes-remove-node (node)
  "Remove NODE from the displayed nodes `ecb-tree-buffer-displayed-nodes'.
N is an argument."
  (setq ecb-tree-buffer-displayed-nodes
        (delq node ecb-tree-buffer-displayed-nodes)))

(defsubst ecb-tree-buffer-displayed-nodes-replace-nth (n new-node)
  "Replace the N-th node with NEW-NODE in `ecb-tree-buffer-displayed-nodes'.
Return the updated list.
N is an argument."
  (ecb-tree-buffer-set-elt ecb-tree-buffer-displayed-nodes n new-node))

(defun ecb-tree-buffer-displayed-nodes-replace-node (node new-node)
  "Replace NODE with NEW-NODE in `ecb-tree-buffer-displayed-nodes'.
Return the updated list."
  (let ((memq-list (ecb-tree-buffer-member node ecb-tree-buffer-displayed-nodes 'eq)))
    (if memq-list
        (setcar memq-list new-node)))
  ecb-tree-buffer-displayed-nodes)

(defsubst ecb-tree-buffer-set-displayed-nodes (displayed-nodes)
  "Set `ecb-tree-buffer-displayed-nodes' to DISPLAYED-NODES.
DISPLAYED-NODES which has to be a list of node-objects. Replaces the old list
of displayed-nodes."
  (setq ecb-tree-buffer-displayed-nodes displayed-nodes))

(defsubst ecb-tree-buffer-displayed-nodes-copy ()
  "Return a copy of the displayed-nodes-list `ecb-tree-buffer-displayed-nodes'.
Only the list-structure is copied not the elements itself."
  (ecb-tree-buffer-copy-list ecb-tree-buffer-displayed-nodes))

(defsubst ecb-tree-buffer-map-displayed-nodes (function)
  "Apply function to each node of `ecb-tree-buffer-displayed-nodes'.
Make a list of the results. The result is a list just as long as
`ecb-tree-buffer-displayed-nodes'.
FUNCTION is an argument."
  (mapcar (function (lambda (n)
                      (funcall function n)))
          ecb-tree-buffer-displayed-nodes))

;; rest of tree-buffer local variables

(defvar ecb-tree-buffer-frame nil
  "The frame the tree-buffer lives in.
The value is buffer-local in current tree-buffer.")

(defvar ecb-tree-buffer-key-map nil
  "The local keymap of current tree-buffer.
The value is buffer-local in current tree-buffer.")

(defvar ecb-tree-buffer-highlighted-node nil
  "The data of that node which is currently highlighted.
It's a list with three elements: The first element is the data-slot of the
node, the second one is the name-slot and the third one is the node object
itself.

This variable is only set by `ecb-tree-buffer-highlight-node-by-data/name'.

The value is buffer-local in current tree-buffer.")

(defun ecb-tree-buffer-highlighted-node-matches-data/name-p (data name)
  "return not nil iff currently highlighted node matches passed data and name.

Currently highlighted node is stored in `ecb-tree-buffer-highlighted-node'.
DATA is an argument.
NAME is an argument."
  (and (ecb-tree-buffer-node-data-equal-p data (nth 0 ecb-tree-buffer-highlighted-node))
       ;; if stored name is nil then it has not been set by
       ;; `ecb-tree-buffer-highlight-node-by-data/name' and is therefore not
       ;; valid to compare. If set it must match the passed name.
       (or (null (nth 1 ecb-tree-buffer-highlighted-node))
           (and (stringp name)
                (string= name (nth 1 ecb-tree-buffer-highlighted-node))))))


(defvar ecb-tree-buffer-highlight-overlay nil
  "Overlay used for highlighting current node.
The value is buffer-local in current tree-buffer.")

(defvar ecb-tree-buffer-general-overlay nil
  "Overlay used for displaying the whole content.
The value is buffer-local in current tree-buffer.")

(defvar ecb-tree-buffer-spec nil
  "A buffer-local object of type `ecb-tree-spec'.")

(defvar ecb-tree-buffer-hscroll-number 0
  "Current value of horizontal ecb-tree-buffer-scrolling'.
The value is buffer-local in current tree-buffer.")

(defvar ecb-tree-buffer-sticky-parent-node-function nil
  "Function used to get that parent node which should be sticky.
This function gets as argument a node and should either return nil (if there
is not suitable parent node) or node. This node will be display as sticky in
the header-line of the tree-buffer.")

;; tree-buffer specification
;;
;; Emacs 29 copies the type name into each generated accessor docstring
;; and warns when that line is wider than 80 characters.  The longest
;; slot makes the `ecb-tree-buffer-spec' spelling 83 characters, so the
;; type name stays short.  Accessors keep the `ecb-tree-buffer-spec->'
;; prefix.

(cl-defstruct (ecb-tree-spec
               (:constructor -tree-buffer-spec-new)
               (:copier nil)
               (:predicate ecb-tree-buffer-spec-p)
               (:conc-name ecb-tree-buffer-spec->))
  (tree-indent nil :read-only t)
  (menu-creator nil :read-only t)
  (menu-titles nil :read-only t)
  (modeline-menu-creator nil :read-only t)
  (sticky-parent-p nil :read-only t)
  (sticky-indent-string nil :read-only t)
  (sticky-parent-fn nil :read-only t)
  (type-facer nil :read-only t)
  (expand-symbol-before-p nil :read-only t)
  (mouse-action-trigger nil :read-only t)
  (is-click-valid-fn nil :read-only t)
  (node-selected-fn nil :read-only t)
  (node-expanded-fn nil :read-only t)
  (node-collapsed-fn nil :read-only t)
  (node-mouse-over-fn nil :read-only t)
  (mouse-highlight-fn nil :read-only t)
  (node-data-equal-fn nil :read-only t)
  (after-update-hook nil :read-only t)
  (maybe-empty-node-types nil :read-only t)
  (leaf-node-types nil :read-only t)
  (general-face nil :read-only t)
  (incr-search-additional-pattern nil :read-only t)
  (incr-search-p nil :read-only t)
  (reduce-tree-for-incr-search-fn nil :read-only t)
  (hor-scroll-step nil :read-only t)
  (default-images-dir nil :read-only t)
  (additional-images-dir nil :read-only t)
  (image-file-prefix nil :read-only t)
  (style nil :read-only t)
  (ascii-guide-face nil :read-only t))

;; Read while building a tree-buffer spec, so they are defined first.
(defconst ecb-tree-buffer-indent-with-images 3)
(defconst ecb-tree-buffer-indent-w/o-images-before-min 3)
(defconst ecb-tree-buffer-indent-w/o-images-after-min 2)

(cl-defun ecb-tree-buffer-spec-new (&key
                              tree-indent
                              menu-creator
                              menu-titles
                              modeline-menu-creator
                              sticky-parent-p
                              sticky-indent-string
                              sticky-parent-fn
                              type-facer
                              expand-symbol-before-p
                              mouse-action-trigger
                              is-click-valid-fn
                              node-selected-fn
                              node-expanded-fn
                              node-collapsed-fn
                              node-mouse-over-fn
                              mouse-highlight-fn
                              node-data-equal-fn
                              after-update-hook
                              maybe-empty-node-types
                              leaf-node-types
                              general-face
                              incr-search-additional-pattern
                              incr-search-p
                              reduce-tree-for-incr-search-fn
                              hor-scroll-step
                              default-images-dir
                              additional-images-dir
                              image-file-prefix
                              style
                              ascii-guide-face)
  "Creates and returns a new specification object for current tree-buffer.

The arguments are key-arguments of the form :arg-name arg-value, so for
example a call looks like (ecb-tree-buffer-spec-new :menu-creator `creator'...)
The key-arguments can be arranged in any arbitrary order but all of them are
not-optional! The key-arg-name is always a : followed by the lowercase version
of the mentioned argument (e.g. MENU-CREATOR --> :menu-creator)

See `ecb-tree-buffer-create' for a description of the arguments.
TREE-INDENT is an argument."
  (let ((my-style (ecb-tree-buffer-real-style style)))
    (-tree-buffer-spec-new :menu-creator menu-creator
                           :menu-titles menu-titles
                           :modeline-menu-creator modeline-menu-creator
                           :sticky-parent-p sticky-parent-p
                           :sticky-indent-string sticky-indent-string
                           :sticky-parent-fn sticky-parent-fn
                           :type-facer type-facer
                           :mouse-action-trigger mouse-action-trigger
                           :is-click-valid-fn is-click-valid-fn
                           :node-selected-fn node-selected-fn
                           :node-expanded-fn node-expanded-fn
                           :node-collapsed-fn node-collapsed-fn
                           :node-mouse-over-fn node-mouse-over-fn
                           :mouse-highlight-fn mouse-highlight-fn
                           :node-data-equal-fn node-data-equal-fn
                           :after-update-hook
                           (if (functionp after-update-hook)
                               (list after-update-hook)
                             after-update-hook)
                           :maybe-empty-node-types maybe-empty-node-types
                           :leaf-node-types leaf-node-types
                           :general-face general-face
                           :incr-search-additional-pattern incr-search-additional-pattern
                           :incr-search-p incr-search-p
                           :reduce-tree-for-incr-search-fn
                           (or (and (functionp reduce-tree-for-incr-search-fn)
                                    reduce-tree-for-incr-search-fn)
                               'ignore)
                           :hor-scroll-step hor-scroll-step
                           :default-images-dir default-images-dir
                           :additional-images-dir additional-images-dir
                           :image-file-prefix image-file-prefix
                           :style my-style
                           :expand-symbol-before-p (if (equal 'image my-style)
                                                       t
                                                     expand-symbol-before-p)
                           :tree-indent
                           (cond ((equal 'image my-style)
                                  ecb-tree-buffer-indent-with-images)
                                 (expand-symbol-before-p
                                  (if (< tree-indent
                                         ecb-tree-buffer-indent-w/o-images-before-min)
                                      ecb-tree-buffer-indent-w/o-images-before-min
                                    tree-indent))
                                 (t ;; after
                                  (if (< tree-indent
                                         ecb-tree-buffer-indent-w/o-images-after-min)
                                      ecb-tree-buffer-indent-w/o-images-after-min
                                    tree-indent)))
                           :ascii-guide-face ascii-guide-face)))

;; incremental search in a tree-buffer

(defconst ecb-tree-buffer-incr-searchpattern-expand-prefix
  "\\(\\[[^][]+\\] ?\\)?\\[?"
  "The prefix ignores all expand/collapse-buttons: [+], [x], rsp. [-]")

(defvar ecb-tree-buffer-incr-searchpattern nil
  "Current search pattern when a inremental search is active.
The value is buffer-local in current tree-buffer.")

(defvar ecb-tree-buffer-last-incr-searchpattern nil
  "Most recent used search-pattern for incremental search.
Used to compared with the value of `ecb-tree-buffer-incr-searchpattern'.
The value is buffer-local in current tree-buffer.")

;; This can not be part of `ecb-tree-buffer-spec' because then a call to
;; `ecb-tree-buffer-gen-searchpattern-indent-prefix' would be necessary *before*
;; the ecb-tree-buffer-spec object is created and this would cause a cyclic
;; dependency in `ecb-tree-buffer-real-style'.
(defvar ecb-tree-buffer-incr-searchpattern-indent-prefix nil
  "Prefix-pattern which ignores all not interesting basic stuff of a displayed
tag at incr. search. The following contents of a displayed tag are ignored
by this pattern:
- beginning spaces and guide characters (|`-)
This prefix is computed by `ecb-tree-buffer-gen-searchpattern-indent-prefix'!
The value is buffer-local in current tree-buffer.")

;; --- ecb-tree-buffer-local data-storage with get- and set-function --------

(defvar ecb-tree-buffer-data-store nil
  "Arbitrary data-storage which is buffer-local for each tree-buffer.
Use `ecb-tree-buffer-set-data-store' and
`ecb-tree-buffer-get-data-store' to set and get the data.")

(defsubst ecb-tree-buffer-set-data-store (data)
  "Set `ecb-tree-buffer-data-store' to DATA."
  (setq ecb-tree-buffer-data-store data))

(defsubst ecb-tree-buffer-get-data-store ()
  "Return the current value of `ecb-tree-buffer-data-store'."
  ecb-tree-buffer-data-store)

;; ------- image support ------------------------------------------------

(defvar ecb-tree-buffer-local-image-cache nil
  "Alist with car is one of the names in
`ecb-tree-buffer-tree-image-names' and cdr is an associated image-object.")

(defvar ecb-tree-buffer-images-can-be-used nil
  "INTERNAL - DO NOT USE AND CHANGE!")
(defvar ecb-tree-buffer-images-can-be-used-init-p nil
  "INTERNAL - DO NOT USE AND CHANGE!")

(defun ecb-tree-buffer-images-can-be-used ()
  "Not nil if images can be used with current Emacs setup."
  (if ecb-tree-buffer-images-can-be-used-init-p
      ecb-tree-buffer-images-can-be-used
    (setq ecb-tree-buffer-images-can-be-used-init-p t)
    (setq ecb-tree-buffer-images-can-be-used (display-images-p))))

(defvar ecb-tree-buffer-image-properties-emacs
  '(:ascent center :mask (heuristic t))
  "Properties of GNU Emacs images.")

(defconst ecb-tree-buffer-image-formats
  '((xpm ".xpm") (png ".png") (gif ".gif") (jpeg ".jpg" ".jpeg")
    (xbm ".xbm")))

(defconst ecb-tree-buffer-expand-symbol-length 3)

(defconst ecb-tree-buffer-tree-image-names
  '(("open"      . ((after . "[-]") (before . "[-]")))
    ("close"     . ((after . "[+]") (before . "[+]")))
    ("empty"     . ((after . "[x]") (before . "[x]")))
    ("leaf"      . ((after . "*")   (before . "*")))
    ("guide"     . ((after . "|")   (before . " |")))
    ("no-guide"  . ((after . " ")   (before . "  ")))
    ("end-guide" . ((after . "`")   (before . " `")))
    ("handle"    . ((after . "-")   (before . "-")))
    ("no-handle" . ((after . " ")   (before . " "))))
  "This alist contains all allowed tree-image-names and their corresponding
ascii-representation. Currently allowed names for tree-images and current
ascii-symbols are: open, close, empty, leaf, guide, noguide, end-guide,
handle, no-handle. See the value of this constant for the ascii-symbols
related to the names.")

(defsubst ecb-tree-buffer-create-image (file type)
  (apply 'create-image
         `(,file ,type nil
                 ,@ecb-tree-buffer-image-properties-emacs)))
(defsubst ecb-tree-buffer-image-type-available-p (type)
  "Return non-nil if image type TYPE is available.
Image types are symbols like `xbm' or `jpeg'."
  (image-type-available-p type))

(defun ecb-tree-buffer-real-style (&optional style)
  "Return the currently used style of the tree-buffer. If X)Emacs allows
displaying images then this is simply the value of the slot STYLE of
`ecb-tree-buffer-spec'. Otherwise the style `image' is replaced by
`ascii-guides'.
If the optional arg STYLE is not nil then this is used instead of the slot
STYLE of `ecb-tree-buffer-spec'. Allowed values of STYLE are nil, `image',
`ascii-guides', ascii-no-guides."
  (let ((my-style (or style (ecb-tree-buffer-spec->style ecb-tree-buffer-spec))))
    (if (ecb-tree-buffer-images-can-be-used)
        my-style
      (if (equal my-style 'image)
          'ascii-guides
        my-style))))

(defsubst ecb-tree-buffer-ascii-symbol-4-image-name (name)
  "Return the ascii-symbol which displays the tree-image NAME. This is done
according to the value of the slot EXPAND-SYMBOL-BEFORE-P of
`ecb-tree-buffer-spec'. It always returns a copy of the registered string in
`ecb-tree-buffer-tree-image-names'!"
  (let ((sym (if (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec)
                 'before
               'after)))
    ;; Klaus Berndl <klaus.berndl@sdm.de>: If there are performance issues
    ;; concerning the ecb-tree-buffer-redisplay then maybe this copy-sequence is
    ;; the reason. But must be profiled! If yes, then an alternative could be
    ;; not to return copies but references and write a function which removes
    ;; all text-properties from the strings in `ecb-tree-buffer-tree-image-names'.
    ;; This function has either to be called once or within
    ;; `ecb-tree-buffer-create'. But for the moment we use copies.
    ;; Background: Without copies or without removing the text-properties from
    ;; the strings in `ecb-tree-buffer-tree-image-names' before using tree-buffers
    ;; we also get some images if we switch from image- to ascii-display
    ;; without restarting emacs.
    (copy-sequence
     (cdr (assoc sym (cdr (assoc name ecb-tree-buffer-tree-image-names)))))))


(defun ecb-tree-buffer-add-image-icon-maybe (start len str image-icon)
  "Add IMAGE-ICON to STR between START (incl.) and START+LEN (excl.). If
IMAGE-ICON is not nil (which must be an image-object in the sense of
Emacs) then add this image to STR otherwise do nothing. Normally
IMAGE-ICON should be either nil or an image-object returned by
`ecb-tree-buffer-find-image'. Always return STR. If IMAGE-ICON is nil or
`ecb-tree-buffer-real-style' returns not `image' then START and LEN are ignored!
If an image is added then two text-properties are added to the full length of
STR: `ecb-tree-buffer-image-start' which holds START as value and
`ecb-tree-buffer-image-length' which holds LEN as value."
  (when (equal 'image (ecb-tree-buffer-real-style))
    ;; There is a giant pile of code dependent on the underlying text.
    ;; Leaving that text tangible means that code does not have to change.
    (when image-icon
      (add-text-properties start (+ start len)
                           (list 'display image-icon
                                 'rear-nonsticky (list 'display))
                           str)
      (add-text-properties 0 (length str)
                           (list 'ecb-tree-buffer-image-start start
                                 'ecb-tree-buffer-image-length len)
                           str)))
  str)

(defsubst ecb-tree-buffer-image-cache-get (tree-image-name)
  (cdr (assoc tree-image-name
              ecb-tree-buffer-local-image-cache)))

(defsubst ecb-tree-buffer-image-cache-put (tree-image-name image)
  (setq ecb-tree-buffer-local-image-cache
        (cons (cons tree-image-name image)
              ecb-tree-buffer-local-image-cache)))

(defun ecb-tree-buffer-find-image (tree-image-name)
  "Return an image-object for the TREE-IMAGE-NAME. The needed image-file with
name \"<prefix><TREE-IMAGE-NAME>.<a supported image-file-extension>\" is first
searched in the dir of slot ADDITIONAL-IMAGES-DIR of `ecb-tree-buffer-spec' (if
not nil) and then - if there is no image found for this name - in the dir of
slot DEFAULT-IMAGES-DIR of `ecb-tree-buffer-spec'. <prefix> is the value of the
slot IMAGE-FILE-PREFIX of `ecb-tree-buffer-spec'. All found and created
image-objectes will be cached so every image is only created once! Returns the
image-object for TREE-IMAGE-NAME."
  (and (equal 'image (ecb-tree-buffer-real-style))
       ;; Klaus Berndl <klaus.berndl@sdm.de>: This comes from the XEmacs-bug
       ;; not able to display adjacent images.
       (not (member tree-image-name '("handle" "no-handle")))
       (or (ecb-tree-buffer-image-cache-get tree-image-name)
           (let ((dirs (mapcar #'expand-file-name
                               (if (ecb-tree-buffer-spec->additional-images-dir
                                    ecb-tree-buffer-spec)
                                   (list (ecb-tree-buffer-spec->additional-images-dir
                                          ecb-tree-buffer-spec)
                                         (ecb-tree-buffer-spec->default-images-dir
                                          ecb-tree-buffer-spec))
                                 (list (ecb-tree-buffer-spec->default-images-dir
                                        ecb-tree-buffer-spec)))))
                 (fmt-specs ecb-tree-buffer-image-formats)
                 fmt fmt-exts file file-name image loc-dirs)
             (while (and fmt-specs (not file))
               (setq fmt (car (car fmt-specs))
                     fmt-exts (cdr (car fmt-specs))
                     fmt-specs (cdr fmt-specs))
               (when (ecb-tree-buffer-image-type-available-p fmt)
                 (while (and fmt-exts (not file))
                   (setq loc-dirs dirs)
                   (while (and loc-dirs (not file))
                     (setq file-name (concat (car loc-dirs) "/"
                                             (ecb-tree-buffer-spec->image-file-prefix
                                              ecb-tree-buffer-spec)
                                             tree-image-name
                                             (car fmt-exts)))
                     (when (file-readable-p file-name)
                       (setq file file-name))
                     (setq loc-dirs (cdr loc-dirs)))
                   (setq fmt-exts (cdr fmt-exts)))))
             (when file
               (setq image (ecb-tree-buffer-create-image file fmt))
               (ecb-tree-buffer-image-cache-put tree-image-name
                                            image)
               image)))))

;; ------ tree-buffer global variables -----------------------------------

(defvar tree-buffers nil)

(defvar ecb-tree-buffer-syntax-table nil
  "Syntax-table used in a tree-buffer.")

(if ecb-tree-buffer-syntax-table
    nil
  (setq ecb-tree-buffer-syntax-table (make-syntax-table))
  ;; turn off paren matching around here.
  (modify-syntax-entry ?\' " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\" " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\( " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\) " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\{ " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\} " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\[ " " ecb-tree-buffer-syntax-table)
  (modify-syntax-entry ?\] " " ecb-tree-buffer-syntax-table))

;; ------- utilities --------------------------------------------------

(defun ecb-tree-buffer-get-node-name-start-column (node)
  "Returns the buffer column where the name of the node starts.
NODE is an argument."
  (+ (ecb-tree-node-indentlength node)
     (if (and (ecb-tree-buffer-spec->expand-symbol-before-p
               ecb-tree-buffer-spec)
              (or (ecb-tree-node->expandable node)
                  (member (ecb-tree-node->type node)
                          (ecb-tree-buffer-spec->maybe-empty-node-types
                           ecb-tree-buffer-spec))))
         (if (not (equal 'image (ecb-tree-buffer-real-style)))
             4 3)
       0)
     (if (and (ecb-tree-buffer-spec->expand-symbol-before-p
               ecb-tree-buffer-spec)
              (not (ecb-tree-node->expandable node))
              (member (ecb-tree-node->type node)
                      (ecb-tree-buffer-spec->leaf-node-types ecb-tree-buffer-spec)))
         (if (not (equal 'image (ecb-tree-buffer-real-style)))
             2 1)
       0)))


(defun ecb-tree-buffer-get-node-name-start-point (node)
  "Returns the buffer point where the name of the NODE starts."
  (let ((linenr (ecb-tree-buffer-displayed-node-linenr node)))
    (ecb-tree-buffer-debug-error "ecb-tree-buffer-get-node-name-start-point: Cur-buf: %s, linenr: %d"
                             (current-buffer) linenr)
    (when linenr
      (save-mark-and-excursion
        (ecb-tree-buffer-goto-line linenr)
        (beginning-of-line)
        (+ (point) (ecb-tree-buffer-get-node-name-start-column node))))))

(defun ecb-tree-buffer-get-node-name-end-point (node)
  "Returns the buffer point where the name of the NODE ends."
  (ecb-tree-buffer-debug-error "ecb-tree-buffer-get-node-name-end-point: Cur-buf: %s"
                           (current-buffer))
  (+ (ecb-tree-buffer-get-node-name-start-point node)
     (length (ecb-tree-node->displayed-name node))))

(defun ecb-tree-buffer-point-at-expand-symbol-p (node p)
  "Return not nil if point P is located at the expand-symbol of NODE."
  (ecb-tree-buffer-debug-error "ecb-tree-buffer-point-at-expand-symbol-p: Cur-buf: %s, p: %d, exp-sym-before: %s"
                           (current-buffer)
                           p (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec))
  (when (or (ecb-tree-node->expandable node)
            ;; TODO: Klaus Berndl <klaus.berndl@sdm.de>: maybe it would be
            ;; better to handle such nodes as if point can not stay at the
            ;; empty-symbol...
            (member (ecb-tree-node->type node)
                    (ecb-tree-buffer-spec->maybe-empty-node-types ecb-tree-buffer-spec)))
    (let ((start-point (ecb-tree-buffer-get-node-name-start-point node))
          (end-point (ecb-tree-buffer-get-node-name-end-point node)))
      (if (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec)
          (and (>= p (- start-point 4))
               (< p (1- start-point)))
        (and (> p end-point)
             (<= p (+ end-point 4)))))))

(defun ecb-tree-buffer-point-at-node-name-p (node p)
  "Return not nil if point P is located at the displayed-name of NODE."
  (ecb-tree-buffer-debug-error "ecb-tree-buffer-point-at-node-name-p: Cur-buf: %s, p: %d"
                           (current-buffer) p)
  (and (>= p (ecb-tree-buffer-get-node-name-start-point node))
       (< p (ecb-tree-buffer-get-node-name-end-point node))))

(defun ecb-tree-buffer-get-node-at-point (&optional p)
  "Returns the node at point P. If p is nil the current point is used."
  (save-mark-and-excursion
    (if p (goto-char p))
    (ecb-tree-buffer-nth-displayed-node (1- (ecb-tree-buffer-current-line)))))

(defun ecb-tree-buffer-select (mouse-button additional-key-list)
  "If the callback-function in slot IS-CLICK-VALID-FN of `ecb-tree-buffer-spec'
returns nil then nothing is done. Otherwise: If either the MOUSE-BUTTON is 0
or point is as the node-name then the callback-function in slot
NODE-SELECTED-FN is called with the needed arguments (see
`ecb-tree-buffer-create'). If point is at the expand/collape-button depending of
the expansion-state either the callback in slot NODE-EXPANDED-FN or
NODE-COLLAPSED-FN is called (for parameters see again `ecb-tree-buffer-create').
None of these callbacks must modify the slot EXPANDED of the passed node
because this is done automatically by this function.
ADDITIONAL-KEY-LIST is either nil or a list of additonal keys pressed. If not
nil only the symbols `shift', `control' and `meta' are recognized."
  (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
    (let ((shift-pressed (member 'shift additional-key-list))
          (control-pressed (member 'control additional-key-list))
          (meta-pressed (member 'meta additional-key-list)))
      (when (and (ecb-tree-buffer-spec->is-click-valid-fn ecb-tree-buffer-spec)
                 (funcall (ecb-tree-buffer-spec->is-click-valid-fn ecb-tree-buffer-spec)
                          mouse-button shift-pressed control-pressed meta-pressed
                          (buffer-name)))
        (ecb-tree-buffer-debug-error "ecb-tree-buffer-select-1: Cur-buf: %s"
                                 (current-buffer))
        (let ((node (ecb-tree-buffer-get-node-at-point)))
          (when node
            (ecb-tree-buffer-debug-error "ecb-tree-buffer-select-2: Cur-buf: %s"
                                     (current-buffer))
            (ecb-tree-buffer-debug-error "ecb-tree-buffer-select-3: Cur-buf: %s"
                                     (current-buffer))
            (cond ((or (= mouse-button 0)
                       (ecb-tree-buffer-point-at-node-name-p node (point)))
                   (setq ecb-tree-buffer-incr-searchpattern "")
                   (when (ecb-tree-buffer-spec->node-selected-fn ecb-tree-buffer-spec)
                     (funcall (ecb-tree-buffer-spec->node-selected-fn ecb-tree-buffer-spec)
                              node mouse-button shift-pressed control-pressed meta-pressed
                              (buffer-name))))
                  ((ecb-tree-buffer-point-at-expand-symbol-p node (point))
                   (when (and (not (ecb-tree-node->expanded node))
                              (ecb-tree-buffer-spec->node-expanded-fn ecb-tree-buffer-spec))
                     (funcall (ecb-tree-buffer-spec->node-expanded-fn ecb-tree-buffer-spec)
                              node mouse-button
                              shift-pressed control-pressed meta-pressed
                              (buffer-name)))
                   (when (ecb-tree-node->expandable node)
                     (when (and (ecb-tree-node->expanded node)
                                (ecb-tree-buffer-spec->node-collapsed-fn ecb-tree-buffer-spec))
                       (funcall (ecb-tree-buffer-spec->node-collapsed-fn ecb-tree-buffer-spec)
                                node mouse-button
                                shift-pressed control-pressed meta-pressed
                                (buffer-name)))
                     (ecb-tree-node-toggle-expanded node))
                   ;; Update the tree-buffer with optimized display of NODE
                   (ecb-tree-buffer-update node)))))))))


(defun ecb-tree-buffer-node-data-equal-p (node-data-1 node-data-2)
  "Calls the function stored in slot NODE-DATA-EQUAL-FN of
`ecb-tree-buffer-spec'
to test NODE-DATA-1 and NODE-DATA-2 for equality."
  (and node-data-1 node-data-2
       ;; if this comparison-function runs into an error we handle this as
       ;; non-equality!
       (ignore-errors
         (funcall (ecb-tree-buffer-spec->node-data-equal-fn ecb-tree-buffer-spec)
                  node-data-1 node-data-2))))

(defun ecb-tree-buffer-get-node-facer (node)
  (let ((facer (cdr (assoc (ecb-tree-node->type node)
                           (ecb-tree-buffer-spec->type-facer ecb-tree-buffer-spec)))))
    (if facer
        facer
      nil)))

(defun ecb-tree-buffer-pos-hor-visible-p (pos window)
  "Return non nil if POS is horizontal visible in WINDOW otherwise nil."
  (save-mark-and-excursion
    (goto-char pos)
    (and (>= (- (current-column) (window-hscroll window)) 0)
         (< (- (current-column) (window-hscroll window))
            (window-width window)))))

(defun ecb-tree-buffer-get-event-column (e &optional include-fringe-scrollbar)
  "Return the clicked column on a char-base.
E is an argument.
INCLUDE-FRINGE-SCROLLBAR is an argument."
  (let* ((x-point (car (nth 2 (car (cdr e)))))
	 (pixels-per-10-col (/ (* 10 (frame-pixel-width))
			       (frame-width)))
	 (click-col (+ (/ (* 10 x-point) pixels-per-10-col)
                       (if include-fringe-scrollbar
                           (length (with-current-buffer (ecb-tree-buffer-event-buffer e)
                                     (ecb-tree-buffer-spec->sticky-indent-string
                                      ecb-tree-buffer-spec)))
                         0))))
    click-col))

(defun ecb-tree-buffer-hscroll (amount)
  (ignore-errors
    (let ((current-prefix-arg amount))
      (call-interactively 'scroll-left))))

;; Stolen from dframe.el from the speedbar-library.
(defun ecb-tree-buffer-mouse-hscroll (e)
  "Read a mouse event E from the mode line and scroll horizontally.
If the mouse is being clicked on the far left, or far right of the
mode-line, scroll that window."
  (interactive "e")
  (let* ((click-col (ecb-tree-buffer-get-event-column e t)))
    (save-selected-window
      (select-window (ecb-tree-buffer-event-window e))
      (cond ((< click-col 4)
             (ecb-tree-buffer-hscroll (- (ecb-tree-buffer-spec->hor-scroll-step ecb-tree-buffer-spec))))
            ((> click-col (- (window-width) 4))
             (ecb-tree-buffer-hscroll (ecb-tree-buffer-spec->hor-scroll-step ecb-tree-buffer-spec)))
            (t (ecb-tree-buffer-nolog-message
                "Click on the edge of the modeline to scroll left/right"))))
    ))

(defun ecb-tree-buffer-count-subnodes-to-display (node)
  "Returns the number of ALL subnodes of NODE which will currently be displayed
if NODE is expanded, means the number of all the children of NODE (if NODE is
expanded) plus recursive the number of the children of each expanded child.
Example:
[-] NODE
    [+] child 1
    [-] child 2
        [+] child 2.1
        [-] child 2.2
            [+] child 2.2.1
            [+] child 2.2.2
        [+] child 2.3
    [-] child 3
        [+] child 3.1
    [+] child 4
The result for NODE here is 10"
  (let ((result 0))
    (when (and (ecb-tree-node->expandable node)
               (ecb-tree-node->expanded node))
      (setq result (+ result (length (ecb-tree-node->children node))))
      (dolist (child (ecb-tree-node->children node))
        (setq result (+ result (ecb-tree-buffer-count-subnodes-to-display child)))))
    result))

(defun ecb-tree-buffer-recenter (node window)
  "If NODE is not visible then first recenter the window WINDOW so NODE is
best visible, means NODE is displayed in the middle of the window if possible.
If NODE is expanded then recenter the WINDOW so as much as possible subnodes
of NODE will be visible. If NODE is not expandable then WINDOW is always
displayed without empty-lines at the end, means WINDOW is always best filled."
  (let* ((node-points (save-excursion
                        (ecb-tree-buffer-goto-line (ecb-tree-buffer-displayed-node-linenr node))
                        (cons (ecb-tree-buffer-line-beginning-pos)
                              (ecb-tree-buffer-line-end-pos))))
         (node-point (car node-points))
         (point-lines-before (count-lines (point-min) node-point))
         (point-lines-after (1- (count-lines node-point (point-max)))))
    ;; first make point best visible, means display node in the middle of the
    ;; window if possible (if there are enough lines before/after the node).
    (when (not (pos-visible-in-window-p node-point window))
      (if (< node-point (window-start window))
          (set-window-start
           window
           (save-excursion
             (goto-char node-point)
             (forward-line
              (* -1 (min point-lines-before
                         (/ (ecb-tree-buffer-window-display-height window) 2))))
             (ecb-tree-buffer-line-beginning-pos)))
        (set-window-start window
                          (save-excursion
                            (goto-char (window-start window))
                            (forward-line
                             (- (+ 1
                                   (count-lines (window-start window) node-point)
                                   (min point-lines-after
                                        (/ (ecb-tree-buffer-window-display-height window) 2)))
                                (ecb-tree-buffer-window-display-height window)))
                            (ecb-tree-buffer-line-beginning-pos)))
        ))
    ;; now optimize the window display for displaying as much possible
    ;; subnodes of node.
    (if (ecb-tree-node->expanded node)
        (let ((exp-node-children-count (1+ (ecb-tree-buffer-count-subnodes-to-display node)))
              (point-window-line (count-lines (window-start window) node-point)))
          ;; if the current node is not already displayed in the first line of
          ;; the window (= condition 1) and if not all of it's children are
          ;; visible in the window then we can do some optimization.
          (if (and (save-excursion
                     (goto-char node-point)
                     (forward-line -1)
                     (pos-visible-in-window-p (point) window))
                   (not (save-excursion
                          (goto-char node-point)
                          (forward-line exp-node-children-count)
                          (pos-visible-in-window-p (point) window))))
              ;; optimize the display of NODE and it's children so as much as
              ;; possible are visible.
              (set-window-start window
                                (save-excursion
                                  (goto-char (window-start window))
                                  (forward-line
                                   (min point-window-line
                                        (- (+ 1
                                              ;; Cause of a bug in GNU Emacs
                                              ;; <= 21.3 we would need here an
                                              ;; extra +1 to display all
                                              ;; subnodes (otherwise the last
                                              ;; one is not displayed). But
                                              ;; this extra +1 would only be
                                              ;; needed if the tree-buffer is
                                              ;; not completely displayed in
                                              ;; the frames default font. But
                                              ;; we accept this because with
                                              ;; GNU Emacs >= 21.4 it seems to
                                              ;; be fixed.
                                              point-window-line
                                              exp-node-children-count)
                                           (ecb-tree-buffer-window-display-height window))))
                                  (ecb-tree-buffer-line-beginning-pos)))))
      ;; maybe there are empty lines in the window after the last non-empty
      ;; line. If they are we scroll until the whole window is filled with
      ;; non-empty lines.
      ;; TODO: Klaus Berndl <klaus.berndl@sdm.de>: can we reactivate this?
      ;; test it!
      (if nil; (not (ecb-tree-node->expandable node))
          (let ((w-height (ecb-tree-buffer-window-display-height window))
                (full-lines-in-window (count-lines (window-start window)
                                                   (window-end window t))))
            (if (< full-lines-in-window
                   w-height)
                (set-window-start window
                                  (save-excursion
                                    (goto-char (window-start window))
                                    (forward-line (- full-lines-in-window w-height))
                                    (ecb-tree-buffer-line-beginning-pos)))))))
      (ignore-errors (ecb-tree-buffer-hscroll -1000))
    ))

(defun ecb-tree-buffer-remove-highlight ()
  "Unhighlight the currently highlighted tree-node."
  (when ecb-tree-buffer-highlighted-node
    (ecb-tree-buffer-overlay-delete ecb-tree-buffer-highlight-overlay))
  (setq ecb-tree-buffer-highlighted-node nil))

(defun ecb-tree-buffer-highlight-node-by-data/name (node-data &optional node-name start-node
                                                          dont-make-visible)
  "Highlights in current tree-buffer the node which has as data NODE-DATA. If
START-NODE is nil or equal to the root-node then all nodes of current
tree-buffer are searched from beginning until the node with data NODE-DATA has
been found otherwise the search starts with START-NODE. If DONT-MAKE-VISIBLE
is true then no tree-buffer recentering has been done to make this node
visible.

If optional argument NODE-NAME is not nil then it must be string
and a node will only be highlighted if not only NODE-DATA matches
but also NODE-NAME.

If either NODE-DATA is nil or if the node belonging to NODE-DATA
\(and NODE-NAME, if set) can not be found because it is invisible
\(probably because its parent-node is not expanded) then no
highlighting takes place but the existing highlighting is removed
and nil is returned. Otherwise the node is highlighted and not
nil is returned."
  (if node-data
      (let ((node (ecb-tree-buffer-find-displayed-node-by-data/name node-data
                                                                node-name start-node))
            (w (get-buffer-window (current-buffer))))
        (if (null node)
            (progn
              ;; node can not be found because maybe the node is a subnode and
              ;; it's parent is not expanded --> then there is no node for
              ;; NODE-DATA; therefore we must remove the highlighting
              (ecb-tree-buffer-remove-highlight)
              nil)
          (setq ecb-tree-buffer-highlighted-node (list node-data node-name node))
          (save-current-buffer
            (ecb-tree-buffer-overlay-move ecb-tree-buffer-highlight-overlay
                                      (ecb-tree-buffer-get-node-name-start-point node)
                                      (ecb-tree-buffer-get-node-name-end-point node)))
          (when (not dont-make-visible)
            ;; make node visible if not and optimize the windows display for
            ;; the node.
            (ecb-tree-buffer-recenter node w))
          ;; we have highlighted the node so we return not nil.
          t))
    (ecb-tree-buffer-remove-highlight)
    nil))

(defun ecb-tree-buffer-help-echo-fn (win obj pos)
  "This function is the value of the `help-echo' property of each
tree-node. This is only used with GNU Emacs >= 21!
WIN is an argument.
OBJ is an argument.
POS is an argument."
  ;; OBJ is the buffer or string Emacs passes to a help-echo function.
  (ignore obj)
  (let* ((window win)
         (position pos)
         (buffer (window-buffer window))
         node)
    (with-current-buffer buffer
      (setq node (ecb-tree-buffer-get-node-at-point position))
      (and (ecb-tree-buffer-spec->node-mouse-over-fn ecb-tree-buffer-spec)
           node
           (funcall (ecb-tree-buffer-spec->node-mouse-over-fn ecb-tree-buffer-spec)
                    node window 'no-print)))))

(defun ecb-tree-buffer-merge-face (face start end &optional text)
  "Merge FACE either to a buffer-part or to TEXT.
In both cases START and END define the region which should be
faced. The FACE is merged, i.e. the values of all face-attributes
of FACE take effect and the values of all face-attributes of the
buffer-part or TEXT which are not set by FACE are preserved.

If always returns TEXT (if not nil then modified with FACE)."
  (if (null face)
      text
    (alter-text-property start end 'face
                         (lambda (current-face)
                           (let ((cf
                                  (cl-typecase current-face
;                                    (ecb-tree-buffer-face (list current-face))
                                    (list current-face)
                                    (otherwise nil)))
                                 (nf
                                  (cl-typecase face
;                                    (ecb-tree-buffer-face (list face))
                                    (list face)
                                    (otherwise nil))))
                             ;; we must add the new-face in front of
                             ;; current-face to get the right merge!
                             (if (member face cf)
                                 cf
                               (append nf cf))))
                         text)
    text))

(defun ecb-tree-buffer-insert-text (text &optional facer help-echo mouse-face)
  "Insert TEXT at point and faces it with FACER. FACER can be a face then the
text gets this face or it can be a function-symbol which is called to face the
inserted TEXT. Such a function gets two arguments: Point where TEXT has been
inserted and the TEXT itself.
MOUSE-FACE non-nil puts the `highlight' mouse face on TEXT. It does not bind
the Emacs option `mouse-highlight'.
HELP-ECHO is an argument."
  (when (stringp text)
    (let ((p (point)))
      (insert text)
      (if mouse-face
          (put-text-property p (point) 'mouse-face 'highlight))
      (if help-echo
          (put-text-property p (point) 'help-echo
                             'ecb-tree-buffer-help-echo-fn))
      (if facer
          (if (functionp facer)
              (funcall facer p text)
            (ecb-tree-buffer-merge-face facer p (point))))
      )))

(defun ecb-tree-buffer-node-display-name (node)
  "Computes that string which is used to display the name of NODE. The
display-name will be set in the slot DISPLAYED-NAME of NODE and also
returned."
  (let* ((ww (window-width))
	 (name (concat (ecb-tree-node->name node)))
         (display-name name)
         (shrink-token (or (nth 1 (ecb-tree-node->shrink-name-spec node))
                           "..."))
         (shrink-token-length (length shrink-token))
         (expand-length (if (ecb-tree-node->expandable node)
                            (+ (if (eq (ecb-tree-buffer-real-style) 'image)
                                   1
                                 ecb-tree-buffer-expand-symbol-length)
                               1)
                          0))
         (indent-length (if (eq (ecb-tree-buffer-real-style) 'image)
                            (floor (ecb-tree-node-indentlength node)
                                   (if (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec)
                                       ecb-tree-buffer-indent-w/o-images-before-min
                                     ecb-tree-buffer-indent-w/o-images-after-min))
                          (ecb-tree-node-indentlength node)))
         (name-shrink-start-pos (or (nth 0 (ecb-tree-node->shrink-name-spec node))
                                    0))
         (remaining-chars (or (nth 2 (ecb-tree-node->shrink-name-spec node))
                              5))
         (new-end-of-before-shrink-part name-shrink-start-pos)
         (width (+ indent-length expand-length (length name))))
;;     (when (and (equal (buffer-name) ecb-history-buffer-name)
;;                (= ecb-history-nodetype-bucket (ecb-tree-node->type node)))
;;       (message "node-disp: node:%s,name-l:%d,\nww:%d,ind-l:%d,exp-l:%d,start-p:%d,width:%d"
;;                name (length name) ww indent-length expand-length name-shrink-start-pos width)
;;       )
    ;; Truncate name if necessary
    (when (and (>= (- ww indent-length expand-length) (+ shrink-token-length
                                                         remaining-chars))
               (> width ww)
               ;; there should at least remain 5 visible chars of name
               (> (length name) (+ shrink-token-length (- width ww) remaining-chars)))
      (if (eq 'beginning (ecb-tree-node->shrink-name node))
          (progn
            (when (> name-shrink-start-pos 0)
              (when (< (- ww indent-length expand-length name-shrink-start-pos)
                       (+ shrink-token-length remaining-chars))
                (setq new-end-of-before-shrink-part
                      (- ww indent-length expand-length shrink-token-length remaining-chars))
                ;; now name-shrink-start-pos is exactly set so 3 + 5 chars can
                ;; be displayed from the rest
                (when (< new-end-of-before-shrink-part 3)
                  (setq new-end-of-before-shrink-part 0))))
            (setq display-name
                  (concat (substring name 0 new-end-of-before-shrink-part)
                          shrink-token
                          (substring name (max name-shrink-start-pos
                                               (+ (- width ww)
                                                  new-end-of-before-shrink-part
                                                  shrink-token-length))))))
	(if (and (not (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec))
		 (ecb-tree-node->expandable node)
		 (eq 'end (ecb-tree-node->shrink-name node)))
	    (setq display-name
                  (concat (substring name 0
                                     (- (+ shrink-token-length
                                           (- width ww))))
                          shrink-token)))))
    (setf (ecb-tree-node->displayed-name node) display-name)
    display-name))

(defun ecb-tree-buffer-insert-node-display (node &optional no-newline)
  "Insert NODE into the tree-buffer with all necessary buttons before or after
the name of the NODE. This function computes also the name how the NODE has to
be displayed and returns this name. If optional arg NO-NEWLINE is not nil then
no final newline is displayed after inserting the node. Otherwise always a
newline is inserted after the node."
  (let* ((node-type (ecb-tree-node->type node))
         (tree-image-name (if (and (ecb-tree-node->expanded node)
                                   (ecb-tree-node->expandable node))
                              "open"
                            (if (not (ecb-tree-node->expandable node))
                                (if (member node-type
                                            (ecb-tree-buffer-spec->maybe-empty-node-types
                                             ecb-tree-buffer-spec))
                                    "empty"
                                  (if (member node-type
                                              (ecb-tree-buffer-spec->leaf-node-types ecb-tree-buffer-spec))
                                      "leaf"
                                    nil))
                              "close")))
         (ascii-symbol (ecb-tree-buffer-ascii-symbol-4-image-name tree-image-name))
         (display-name (ecb-tree-buffer-node-display-name node))
         (mouse-highlight (or (equal t (ecb-tree-buffer-spec->mouse-highlight-fn ecb-tree-buffer-spec))
                              (and (ecb-tree-buffer-spec->mouse-highlight-fn ecb-tree-buffer-spec)
                                   (funcall (ecb-tree-buffer-spec->mouse-highlight-fn ecb-tree-buffer-spec)
                                            node)))))
    (when (and (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec)
	       ascii-symbol tree-image-name)
      (ecb-tree-buffer-insert-text
       (ecb-tree-buffer-add-image-icon-maybe
        0 (length ascii-symbol)
        ascii-symbol (ecb-tree-buffer-find-image tree-image-name))
       nil nil mouse-highlight)
      (if (not (equal 'image (ecb-tree-buffer-real-style)))
          (insert " ")))
    (ecb-tree-buffer-insert-text display-name
                             (ecb-tree-buffer-get-node-facer node)
                             t mouse-highlight)
    (when (and (not (ecb-tree-buffer-spec->expand-symbol-before-p ecb-tree-buffer-spec))
	       ascii-symbol)
      (insert " ")
      (ecb-tree-buffer-insert-text ascii-symbol nil nil mouse-highlight))
    (unless no-newline (insert "\n"))
    display-name))

(defun ecb-tree-buffer-gen-guide-strings ()
  "Returns a list with four elements - the correct guide-strings for current
tree-buffer: (guide-str-handle guide-str-no-handle guide-end-str no-guide-str)"
  (if (equal 'ascii-no-guides (ecb-tree-buffer-real-style))
      (make-list 4 (make-string (ecb-tree-buffer-spec->tree-indent
                                 ecb-tree-buffer-spec) ? ))
    (let* ((indent-fill-up (make-string
                            (- (ecb-tree-buffer-spec->tree-indent ecb-tree-buffer-spec)
                               (cond ((equal 'image (ecb-tree-buffer-real-style))
                                      ecb-tree-buffer-indent-with-images)
                                     ((ecb-tree-buffer-spec->expand-symbol-before-p
                                       ecb-tree-buffer-spec)
                                      ecb-tree-buffer-indent-w/o-images-before-min)
                                     (t
                                      ecb-tree-buffer-indent-w/o-images-after-min)))
                            ? ))
           (guide-str-handle (concat (ecb-tree-buffer-ascii-symbol-4-image-name
                                      "guide")
                                     (ecb-tree-buffer-ascii-symbol-4-image-name
                                      "handle")
                                     indent-fill-up))
           (guide-str-no-handle (concat (ecb-tree-buffer-ascii-symbol-4-image-name
                                         "guide")
                                        (ecb-tree-buffer-ascii-symbol-4-image-name
                                         "no-handle")
                                        indent-fill-up))
           (guide-end-str (concat (ecb-tree-buffer-ascii-symbol-4-image-name
                                   "end-guide")
                                  (ecb-tree-buffer-ascii-symbol-4-image-name
                                   "handle")
                                  indent-fill-up))
           (no-guide-str (concat (ecb-tree-buffer-ascii-symbol-4-image-name
                                  "no-guide")
                                 (ecb-tree-buffer-ascii-symbol-4-image-name
                                  "no-handle")
                                 indent-fill-up)))
      (list guide-str-handle guide-str-no-handle guide-end-str no-guide-str))))

(defun ecb-tree-buffer-add-node (node indent-str-first-segs indent-str-last-seg
                                  &optional last-children)
  "Insert NODE in current tree-buffer at point.
The indentation is the concatenation of INDENT-STR-FIRST-SEGS and
INDENT-STR-LAST-SEG. If LAST-CHILDREN is not nil then NODE is the last
children of its parent-node; this means it must be displayed with an
end-guide."
  ;; here we save the indentstr in the node itself - we do this as first step
  ;; so all following steps can use the indentstr from the node itself
  (when (ecb-tree-buffer-spec->ascii-guide-face ecb-tree-buffer-spec)
    (put-text-property 0 (length indent-str-first-segs)
                       'face (ecb-tree-buffer-spec->ascii-guide-face ecb-tree-buffer-spec)
                       indent-str-first-segs)
    (put-text-property 0 (length indent-str-last-seg)
                       'face (ecb-tree-buffer-spec->ascii-guide-face ecb-tree-buffer-spec)
                       indent-str-last-seg))
  (setf (ecb-tree-node->indentstr node)
        (concat indent-str-first-segs indent-str-last-seg))

  ;; insert the node indentation
  (insert (ecb-tree-node->indentstr node))
  ;; insert the node with all its symbols - either as image or ascii and add
  ;; the node to the `ecb-tree-buffer-displayed-nodes'
  (ecb-tree-buffer-insert-node-display node)
  (ecb-tree-buffer-add-to-displayed-nodes node)

  ;; compute the indentation-strings for the children and run recursive for
  ;; each child
  (when (ecb-tree-node->expanded node)
    (let* ((number-of-childs (length (ecb-tree-node->children node)))
           (counter 0)
           (guide-strings (ecb-tree-buffer-gen-guide-strings))
           (guide-str (nth 1 guide-strings))
           (guide-end-str (nth 2 guide-strings))
           (no-guide-str (nth 3 guide-strings))
           (indent-str-last-seg-copy (copy-sequence indent-str-last-seg))
           (next-indent-str-first-segs
            (if (= 0 (length indent-str-last-seg-copy))
                ""
              (concat indent-str-first-segs
                      (if last-children
                          (ecb-tree-buffer-add-image-icon-maybe
                           2 1
                           (ecb-tree-buffer-add-image-icon-maybe
                            0 2 no-guide-str
                            (ecb-tree-buffer-find-image "no-guide"))
                           (ecb-tree-buffer-find-image "no-handle"))
                        (ecb-tree-buffer-add-image-icon-maybe
                         2 1
                         (ecb-tree-buffer-aset
                          indent-str-last-seg-copy
                          (1- (cond ((equal 'image (ecb-tree-buffer-real-style))
                                     ecb-tree-buffer-indent-with-images)
                                    ((ecb-tree-buffer-spec->expand-symbol-before-p
                                      ecb-tree-buffer-spec)
                                     ecb-tree-buffer-indent-w/o-images-before-min)
                                    (t
                                     ecb-tree-buffer-indent-w/o-images-after-min)))
                          ? )
                         (ecb-tree-buffer-find-image "no-handle"))))))
           (next-indent-str-last-seg-std
            (ecb-tree-buffer-add-image-icon-maybe
             2 1
             (ecb-tree-buffer-add-image-icon-maybe
              0 2 guide-str
              (ecb-tree-buffer-find-image "guide"))
             (ecb-tree-buffer-find-image "handle")))
           (next-indent-str-last-seg-end
            (ecb-tree-buffer-add-image-icon-maybe
             2 1
             (ecb-tree-buffer-add-image-icon-maybe
              0 2 guide-end-str
              (ecb-tree-buffer-find-image "end-guide"))
             (ecb-tree-buffer-find-image "handle"))))
      (dolist (node (ecb-tree-node->children node))
        (setq counter (1+ counter))
        (ecb-tree-buffer-add-node node
                              next-indent-str-first-segs
                              (if (= counter number-of-childs )
                                  next-indent-str-last-seg-end
                                next-indent-str-last-seg-std)
                              (= counter number-of-childs ))))))

(defun ecb-tree-buffer-update-node (node name shrink-name type data expandable
                                     &optional redisplay)
  "This function updates the NODE with the new datas NAME, SHRINK-NAME, TYPE,
DATA and EXPANDABLE. If NODE is nil then the node at current point will be
updated. Each of the arguments NAME, SHRINK-NAME, TYPE, DATA and EXPANDABLE
can have the special value `use-old-value'; this means that attribute of NODE
will not be updated. If first optional arg REDISLAY is not nil then NODE will
be completely redisplayed according to its new data. Nil for REDISLAY makes
sense for example if the caller wants to update a bunch of nodes but wants to
update the display itself first at the end of all node-updates (for
efficiency). In that case the caller has to ensure that `ecb-tree-buffer-update'
is called after updating all needed nodes.
REDISPLAY is an argument."
  (let* ((my-node (or node (ecb-tree-buffer-get-node-at-point)))
         (node-line (when redisplay
                      ;; Klaus Berndl <klaus.berndl@sdm.de>: We could simply
                      ;; here call (ecb-tree-buffer-displayed-node-linenr
                      ;; my-node) but for best possible performance we just
                      ;; use the current linenumber if NODE is nil (means we
                      ;; stay already at the right point and there is no need
                      ;; to waste performance by searching a node we have
                      ;; already "found"...maybe paranoid ;-)
                      (if node
                          (ecb-tree-buffer-displayed-node-linenr node)
                        (ecb-tree-buffer-current-line))))
         (old-node-data (ecb-tree-node->data my-node))
         (old-node-name (ecb-tree-node->name my-node))
         (buffer-read-only nil))
    (ecb-tree-node-update my-node name type data expandable shrink-name)
    (when node-line ;; we want a redisplay
      (save-current-buffer
        (ecb-tree-buffer-goto-line node-line)
        (beginning-of-line)
        (delete-region (ecb-tree-buffer-line-beginning-pos)
                       (ecb-tree-buffer-line-end-pos))
        (insert (ecb-tree-node->indentstr my-node))
        (ecb-tree-buffer-insert-node-display my-node 'no-newline)
        ;; There is no need to update the displayed-node list because we have
        ;; already updated the node-object and this node-object is part of the
        ;; displayed-node list ==> this list is automatically up-to-date now.

        ;; rehighlight here the current highlighted node again - this is
        ;; necessary if we have unpdated and redisplayed the currently
        ;; highlighted node. For this check we have to compare the
        ;; old-node-data/name (before the update!) with that node-data/name
        ;; stored in `ecb-tree-buffer-highlighted-node' - but the rehighlight has
        ;; to be done with the new node-data/name (after the update) because the
        ;; node is already updated so the node is only findable via the new
        ;; node-data/name!
        (when (ecb-tree-buffer-highlighted-node-matches-data/name-p old-node-data old-node-name)
          (ecb-tree-buffer-highlight-node-by-data/name (ecb-tree-node->data my-node)
                                                   (ecb-tree-node->name my-node)
                                                   nil t))))
    ))

(defun ecb-tree-buffer-clear-tree ()
  "Clear current tree-buffer, i.e. remove all children of the root-node
REDISPLAY is an argument."
  (dolist (child (ecb-tree-node->children (ecb-tree-buffer-get-root)))
    (ecb-tree-buffer-remove-node child)))

(defun ecb-tree-buffer-remove-node (node &optional redisplay empty-parent-types)
  "Remove NODE from current tree-buffer. If NODE is nil then the node at
current point will be removed. If NODE equal the node returned by
`ecb-tree-buffer-get-root' then nothing will be done. If first optional arg
REDISLAY is not nil then NODE will be also completely removed from the
tree-display otherwise only from the internal tree-structure. If second
optional arg EMPTY-PARENT-TYPES is not nil and a list of node-types (see
`ecb-tree-buffer-create') and if the node-type of the parent of NODE is
contained
in EMPTY-PARENT-TYPES and if NODE is the only children of its parent then its
parent is recursively removed too.
REDISPLAY is an argument."
  (let ((my-node (or node (ecb-tree-buffer-get-node-at-point))))
    (when (and my-node (not (eq (ecb-tree-buffer-get-root) my-node)))
      (let* ((parent (ecb-tree-node->parent my-node))
             (parent-type (ecb-tree-node->type parent)))
        ;; If parent is the root-node then its type is always -1 (only the
        ;; root-node has type -1) and therefore then the recursion stops here
        ;; savely.
        (if (and (member parent-type empty-parent-types)
                 (= (length (ecb-tree-node->children parent)) 1))
            (ecb-tree-buffer-remove-node parent redisplay empty-parent-types)
          (ecb-tree-node-remove-child parent my-node)
          (when redisplay
            (let ((buffer-read-only nil)
                  (node-line (when redisplay
                               (if node
                                   (ecb-tree-buffer-displayed-node-linenr my-node)
                                 (ecb-tree-buffer-current-line)))))
              (when node-line
                (save-current-buffer
                  (ecb-tree-buffer-goto-line node-line)
                  (beginning-of-line)
                  (delete-region (ecb-tree-buffer-line-beginning-pos)
                                 (1+ (ecb-tree-buffer-line-end-pos))))
                (ecb-tree-buffer-displayed-nodes-remove-node my-node)
                ))))))))

(defun ecb-tree-buffer-build-tree-buffer-display ()
  "Rebuild the variable `ecb-tree-buffer-displayed-nodes' from the current
children of `ecb-tree-buffer-root'. This also builds the display of current
tree-buffer from scratch. This functions expects the current tree-buffer to be
empty!"
  (ecb-tree-buffer-initialize-displayed-nodes)
  (dolist (node (ecb-tree-node->children ecb-tree-buffer-root))
    (ecb-tree-buffer-add-node node "" "")))

(defun ecb-tree-buffer-display-in-general-face ()
  "Apply the face in slot GENERAL-FACE of `ecb-tree-buffer-spec' of current
tree-buffer to current tree-buffer."
  (when (ecb-tree-buffer-spec->general-face ecb-tree-buffer-spec)
    (ecb-tree-buffer-overlay-move ecb-tree-buffer-general-overlay
                              (point-min) (point-max))))

;; TODO: Klaus Berndl <klaus.berndl@sdm.de>: Should be also check if
;; ecb-tree-buffer-displayed-nodes is nil - if all things run well this check must
;; not fail.
(defun ecb-tree-buffer-empty-p ()
  "Return not nil if current tree-buffer is empty."
  (= (point-min) (point-max)))

(defun ecb-tree-buffer-run-after-update-hook ()
  "Run all functions of slot AFTER-UPDATE-HOOK of `ecb-tree-buffer-spec'."
  (dolist (f (ecb-tree-buffer-spec->after-update-hook ecb-tree-buffer-spec))
    (funcall f)))

(defun ecb-tree-buffer-update (&optional node content)
  "Updates the current tree-buffer. The buffer will be completely rebuild with
it's current nodes. Window-start and point will be preserved. If NODE is not
nil and a valid and expanded node with at least one child then the display of
this node is optimized so the node itself and as much as possible of it's
children (and also recursive the children of a child if it's already
expanded, see `ecb-tree-buffer-count-subnodes-to-display') are visible in
current
tree-buffer. If CONTENT is not nil then it must be a cons-cell where the car
is the whole string of the tree-buffer and the cdr is the value of
`ecb-tree-buffer-displayed-nodes'. Then the content of the tree-buffer will
not be
rebuild by reinserting all nodes from the ecb-tree-node-structure but just by
inserting the car of CONTENT in the tree-buffer and setting
`ecb-tree-buffer-displayed-nodes' to cdr of CONTENT."
  (let* ((w (get-buffer-window (current-buffer)))
         (ws (window-start w))
         (p (point))
         (buffer-read-only nil)
         (next-line-add-newlines nil))
    (erase-buffer)
    (if (consp content)
        (progn
          (insert (car content))
          (ecb-tree-buffer-set-displayed-nodes (cdr content)))
      (ecb-tree-buffer-build-tree-buffer-display))
    (ecb-tree-buffer-display-in-general-face)
    (ecb-tree-buffer-highlight-node-by-data/name
     (or nil ;;(and node (ecb-tree-node->data node))
         (nth 0 ecb-tree-buffer-highlighted-node))
     (nth 1 ecb-tree-buffer-highlighted-node)
     (nth 2 ecb-tree-buffer-highlighted-node)
     nil)
    (goto-char p)
    (set-window-start w ws)
    ;; let's optimize the display of the expanded node NODE and it's children.
    (when node
      (ecb-tree-buffer-recenter node w))
    (ecb-tree-buffer-run-after-update-hook)))


(defun ecb-tree-buffer-scroll-window (point window-start)
  "Scrolls current tree-buffer. The window will start at WINDOW-START and
point will stay on POINT."
  (goto-char point)
  (set-window-start (get-buffer-window (current-buffer)) window-start))

(defun ecb-tree-buffer-expand-node (node level
                                     &optional expand-pred-fn collapse-pred-fn)
  "Expand the NODE up to an expand-level of LEVEL.

LEVEL specifies precisely which level of nodes should be expanded. LEVEL means
the indentation-level of the NODE itself and its (recursive) subnodes
relative to the NODE itself.

A LEVEL value X means that all (sub)nodes with an indentation-level <= X
relative to NODE are expanded and all other are collapsed. A negative LEVEL
value means that NODE is collapsed.

Examples:

- LEVEL = 0: If NODE is the root-node then this means expand only all nodes
  with no indentation at all. If NODE is any other node then this means expand
  only the NODE itself because it is the only node which has indentation 0 to
  itself. All deeper indented nodes will be collapsed.

- LEVEL = 1: If NODE is the root-node then this means expand all nodes with no
  indentation at all and all subnodes of these nodes - all deeper indented
  nodes will be collapsed. If NODE is any other node then this means expand
  the NODE itself and all of its direct subnodes - because only the direct
  subnodes of NODE have indentation-level 1 relativ to NODE.

This function expands beginning from NODE the NODE itself and all subnodes of
NODE with level <= LEVEL, so the subnodes of these nodes get visible and
collapses all their (recursive) subnodes with indentation-level > LEVEL.

If a node has to be expanded then first the function in SLOT NODE-EXPANDED-FN
of `ecb-tree-buffer-spec' of current tree-buffer (see
`ecb-tree-buffer-create') is
called with the argument-values [node 0 nil nil (buffer-name)\].

This function gets two optional function-arguments which are called to test if
a node should be excluded from expanding or collapsing; both functions are
called with two arguments, where the first one is the expandable/collapsable
node and the second one is the current level of indentation of this node
relativ to the startnode NODE: EXPAND-PRED-FN is called if a node has to be
expanded and must return nil if this node should not be expanded even if its
indentation level is <= LEVEL and COLLAPSE-PRED-FN is called analogous for a
node which has to be collapsed and must return nil if the node should not be
collapsed even if its indentation level is > then LEVEL.

Examples:
- LEVEL = -1 collapses the NODE.
- LEVEL = 0 expands only the NODE itself because it is the only node which can
  have no indentation relativ to itself.
- LEVEL = 2 expands the NODE itself, its children and its grandchildren -
  these are the nodes which are either not indented (the NODE itself) or
  indented once (the children) or twice (the grandchildren)."
  (if (not (equal (ecb-tree-buffer-get-root) node))
      (ecb-tree-buffer-expand-node-internal node 0 level
                                        expand-pred-fn collapse-pred-fn)))

(defun ecb-tree-buffer-expand-node-internal (node current-level level
                                              expand-pred-fn collapse-pred-fn)
  "Expand NODE if CURRENT-LEVEL (the indentation-level of NODE) <= LEVEL or
collapses NODE if CURRENT-LEVEL > LEVEL. Do this recursive for subnodes of
NODE with incremented CURRENT-LEVEL. For EXPAND-PRED-FN and COLLAPSE-PRED-FN
see `ecb-tree-buffer-expand-node'. This function is not for external usage; use
`ecb-tree-buffer-expand-node' instead."
  (when (ecb-tree-node->expandable node)
    (when (and (ecb-tree-buffer-spec->node-expanded-fn ecb-tree-buffer-spec)
               (not (ecb-tree-node->expanded node)))
      (funcall (ecb-tree-buffer-spec->node-expanded-fn ecb-tree-buffer-spec)
               node 0 nil nil nil (buffer-name)))
    (when (or (and (not (ecb-tree-node->expanded node))
                   (or (not (functionp expand-pred-fn))
                       (funcall expand-pred-fn node current-level))
                   (<= current-level level))
              (and (ecb-tree-node->expanded node)
                   (or (not (functionp collapse-pred-fn))
                       (funcall collapse-pred-fn node current-level))
                   (> current-level level)))
      (ecb-tree-node-toggle-expanded node))
    (dolist (child (ecb-tree-node->children node))
      (ecb-tree-buffer-expand-node-internal child (1+ current-level) level
                                        expand-pred-fn collapse-pred-fn))))

(defun ecb-tree-buffer-set-root (root)
  "Set the root-node of current tree-buffer to ROOT.
ROOT must be either that root-node automatically created by
`ecb-tree-buffer-create' or a node returned by `ecb-tree-node-new-root'!"
  (setq ecb-tree-buffer-root root)
  (setf (ecb-tree-node->expanded ecb-tree-buffer-root) t))

(defun ecb-tree-buffer-get-root ()
  "Return the root-node of current tree-buffer."
  ecb-tree-buffer-root)

(defun ecb-tree-buffer-gen-searchpattern-indent-prefix (&optional count)
  (let ((guide-strings (ecb-tree-buffer-gen-guide-strings)))
    (concat "^\\("
            (mapconcat (function (lambda (e)
                                   (format "\\(%s\\)" e)))
                       (list (nth 1 guide-strings)
                             (nth 3 guide-strings)
                             (nth 0 guide-strings)
                             (nth 2 guide-strings))
                       "\\|")
            "\\)"
            (if (integerp count)
                (format "\\{%d\\}" count)
              "*"))))


;; idea is stolen from ido.el, written by Kim F. Storm <stormware@get2net.dk>
(defun ecb-tree-buffer-find-common-substring (lis subs &optional only-prefix)
  "Return common substring beginning with SUBS in each element of LIS. If
ONLY-PREFIX is not nil then only common prefix is returned."
  (let ((change-word-sub (concat (if only-prefix
                                     (concat "^"
                                             (car (ecb-tree-buffer-spec->incr-search-additional-pattern
                                                   ecb-tree-buffer-spec)))
                                   "")
                                 "\\(" (regexp-quote subs) "\\)"))
        res alist)
    (setq res
          (mapcar (function (lambda (word)
                              (save-match-data
                                (if (string-match change-word-sub word)
                                    (substring word
                                               (match-beginning
                                                (if (and only-prefix
                                                         (cdr (ecb-tree-buffer-spec->incr-search-additional-pattern
                                                               ecb-tree-buffer-spec)))
                                                    (1+ (cdr (ecb-tree-buffer-spec->incr-search-additional-pattern
                                                              ecb-tree-buffer-spec)))
                                                  1)))
                                  ;; else no match
                                  nil))))
                  lis))
    (setq res (delq nil res)) ;; remove any nil elements (shouldn't happen)
    (setq alist (mapcar (function (lambda (r)
                                    (cons r 1)))
                        res)) ;; could use an  OBARRAY
    ;; try-completion returns t if there is an exact match.
    (let ((completion-ignore-case t))
      (try-completion subs alist))))

(defun ecb-tree-buffer-incremental-node-search ()
  "Incremental search for a node in current tree-buffer.
Each display-able key (e.g. all keys normally bound to `self-insert-command')
is appended to the current search-pattern. The tree-buffer tries to jump to
the current search-pattern. If no match is found then nothing is done. Some
special keys:
- [backspace], [delete], and DEL (character 127):
  Delete the last character from the search-pattern.
- [home]: Delete the complete search-pattern
- [end]: Expand either to a complete node if current search-pattern is
         already unique or expands to the greatest common prefix of the nodes.
         If there are at least two nodes with the same greatest common-prefix
         than every hit of [end] jumps to the next node with this common
         prefix.

The current search-pattern is shown in the echo area.
After selecting a node with RET the search-pattern is cleared out.

Do NOT call this function directly. It works only if called from the binding
mentioned above!"
  (interactive)
  (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
    (let ((last-comm (ecb-tree-buffer-event-to-key last-command-event))
          (full-search-regexp nil))
      (cl-case last-comm
        ((?\d delete backspace)
         ;; ?\d is the DEL a terminal Backspace sends.  [delete] and
         ;; [backspace] are the graphical keys.  All three remove one
         ;; character from the end of the search pattern.
         (setq ecb-tree-buffer-incr-searchpattern
               (substring ecb-tree-buffer-incr-searchpattern
                          0
                          (max 0 (1- (length ecb-tree-buffer-incr-searchpattern))))))
        ;; delete the complete search-pattern
        (home
         (setq ecb-tree-buffer-incr-searchpattern ""))
        ;; expand to the max. common prefix
        (end
         (let* ((node-name-list (ecb-tree-buffer-map-displayed-nodes
                                 'ecb-tree-node->name))
                (common-prefix (ecb-tree-buffer-find-common-substring
                                node-name-list ecb-tree-buffer-incr-searchpattern
                                (if (equal (ecb-tree-buffer-spec->incr-search-p ecb-tree-buffer-spec)
                                           'prefix)
                                    t))))
           (if (stringp common-prefix)
               (setq ecb-tree-buffer-incr-searchpattern common-prefix))))
        ((nil) nil) ;; do nothing
        (otherwise
         ;; add the last command to the end
         (setq ecb-tree-buffer-incr-searchpattern
               (concat ecb-tree-buffer-incr-searchpattern
                       (char-to-string last-comm)))))
      (setq full-search-regexp
            (concat ecb-tree-buffer-incr-searchpattern-indent-prefix
                    ecb-tree-buffer-incr-searchpattern-expand-prefix
                    (car (ecb-tree-buffer-spec->incr-search-additional-pattern
                          ecb-tree-buffer-spec))
                    (if (equal (ecb-tree-buffer-spec->incr-search-p ecb-tree-buffer-spec)
                               'substring)
                        "[^()\n]*"
                      "")
                    (regexp-quote ecb-tree-buffer-incr-searchpattern)))
      (setq ecb-tree-buffer-incr-searchpattern
            (or (funcall (ecb-tree-buffer-spec->reduce-tree-for-incr-search-fn ecb-tree-buffer-spec)
                         ecb-tree-buffer-incr-searchpattern full-search-regexp)
                ;; Only if the reduce-function is 'ignore we get nil and then
                ;; we do not change the `ecb-tree-buffer-incr-searchpattern'
                ecb-tree-buffer-incr-searchpattern))
      (ecb-tree-buffer-nolog-message
       "%s node search: [%s]%s"
       (buffer-name (current-buffer))
       ecb-tree-buffer-incr-searchpattern
       (if (save-excursion
             (if (not (and (equal last-comm 'end)
                           (string= ecb-tree-buffer-incr-searchpattern
                                    ecb-tree-buffer-last-incr-searchpattern)))
                 (goto-char (point-min)))
             (re-search-forward full-search-regexp nil t))
           ;; we have found a matching ==> jump to it
           (progn
             (goto-char (match-end 0))
             "")
         " - no match"))
      ;; lets save the search-pattern so we can compare it with the next one.
      (setq ecb-tree-buffer-last-incr-searchpattern ecb-tree-buffer-incr-searchpattern))))

(defun ecb-tree-buffer-create-menu-emacs (menu-def menu-name)
  "Create an Emacs-menu for MENU-DEF with name MENU-NAME.
MENU-DEF must have the same format as the first argument of
`ecb-tree-buffer-create-menu'."
  (let ((map (make-sparse-keymap menu-name))
        (counter 0)
        (menu-items (reverse menu-def)))
    (dolist (item menu-items)
      (cond ((string= (car item) "---")
             (define-key map
               (make-vector 1
                            (setq counter (1+ counter)))
               (list "---")))
            ((stringp (cadr item)) ;; menu-entry
             (define-key map
               (make-vector 1
                            (setq counter (1+ counter)))
               (cons (cadr item) (car item))))
            (t ;; submenu
             (define-key map
               (make-vector 1
                            (setq counter (1+ counter)))
               (cons (car item)
                     (ecb-tree-buffer-create-menu-emacs (cdr item) (car item)))))))
    map))


(defun ecb-tree-buffer-create-menu (menu-items &optional node-commands-p)
  "Creates a popup menu from the list MENU-ITEMS.
MENU-ITEMS is a list of elements of the following type: Each element defines a
new menu-entry and is either:

a) Menu-command: A list containing two sub-elements, whereas the first is the
   function (a function symbol) being called if the menu-entry is selected
   and the second is the name of the menu-entry.
b) Separator: A one-element-list and the element is the string \"---\": Then a
   non-selectable menu-separator is displayed.
c) Submenu: A list where the first element is the title of the submenu
   displayed in the main-menu and all other elements are either menu-commands
   (see a) or separators (see b) or another submenu (see c). This allows
   deep nested menu-submenu-structures!

If optional arg NODE-COMMANDS-P is not nil then the function of a
menu-commands will be called with a tree-node argument. Otherwise the
menu-commands will be called with no argument.

If NODE-COMMANDS-P is not nil then the function of a menu-command must follow
the following guidelines: Such a function must be defined with the macro
`ecb-tree-buffer-defpopup-command'! This macro defines a new popup-command
whereas
the newly defined command gets one argument NODE. See the docstring of
`ecb-tree-buffer-defpopup-command' for further details.

Example for the definition of such a popupmenu-command:

\(ecb-tree-buffer-defpopup-command ecb-my-special-dir-popup-function
  \"Prints the name of the directory of the node under point.\"
  (let ((node-data=dir (ecb-tree-node->data node)))
     (message \"Dir under node: %s\" node-data=dir)))"
  ;; The menu command reads the node at point, so NODE-COMMANDS-P is unused.
  (ignore node-commands-p)
  (when menu-items
    (ecb-tree-buffer-create-menu-emacs menu-items "dummy-name")))


(defun ecb-tree-buffer-create-menus (menus &optional node-commands-p)
  "Creates a popup menus from an assoc list with menus.
MENUS is an assoc list containing cons-cells of the form:
The car is a node-type (see slot TYPE of a tree-node) and the cdr is a menu
in the sense of `ecb-tree-buffer-create-menu', i.e. the cdr is a list of
menu-items expected as argument by `ecb-tree-buffer-create-menu'.

For a description of NODE-COMMAND-P see `ecb-tree-buffer-create-menu'.
NODE-COMMANDS-P is an argument."
  (when menus
    (cons (cons (caar menus)
		(ecb-tree-buffer-create-menu (cdar menus) node-commands-p))
	  (ecb-tree-buffer-create-menus (cdr menus) node-commands-p))))

;; `x-popup-menu' needs offsets related to the current window, not the frame.
(defun ecb-tree-buffer-show-node-menu-keyboard (&optional use-tmm)
  "Activate the popup-menu of current tree-buffer via keyboard. If called with
a prefix-arg then the library tmm.el is used for displaying the popup-menu.
USE-TMM is an argument."
  (interactive "P")
  (if use-tmm
    (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
      (when (ecb-tree-buffer-spec->menu-creator ecb-tree-buffer-spec)
        (let ((node (ecb-tree-buffer-get-node-at-point)))
          (when (and node (locate-library "tmm"))
            (let ((menu (cdr (assoc (ecb-tree-node->type node)
                                    (ecb-tree-buffer-create-menus
                                     (funcall (ecb-tree-buffer-spec->menu-creator
                                               ecb-tree-buffer-spec)
                                              (buffer-name) node))))))
                (tmm-prompt menu))))))

    (let ((curr-frame-ypos (* (/ (frame-pixel-height) (frame-height))
                              (count-lines (window-start) (point))))
          (curr-frame-xpos (* (/ (frame-pixel-width) (frame-width))
                              (current-column))))
      (ecb-tree-buffer-show-node-menu (list (list curr-frame-xpos curr-frame-ypos)
                                        (selected-window))))))

(defun ecb-tree-buffer-popup-menu (event menu menu-title &optional node)
  "Popup a a context menu.
EVENT is the event which has triggered the menu-popup.
For Emacs it is an event as needed by `x-popup-menu'.
MENU-TITLE is the string which should be displayed as menu-title.
If optional arg NODE is a tree-node then the selected menu-command will be
called with that node as argument.
If NODE is nil then the selected menu-command will be called with no
argument otherwise with NODE as the only argument.
MENU is an argument."
  ;; we must set the title for the menu-keymap
  (setcar (member (nth (1- (length menu)) menu) menu)
          menu-title)
  (let* ((menu-selection (apply 'vector
                                (x-popup-menu event menu)))
         (fn (if (and menu-selection
                      (> (length menu-selection) 0))
                 (lookup-key menu menu-selection))))
    (when (functionp fn)
      (if node
          (funcall fn node)
        (funcall fn)))))

(defun ecb-tree-buffer-show-node-menu (event)
  "Display a popup-menu for the node at point.
For an description of EVENT see `ecb-tree-buffer-popup-menu'."
  (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
    (let ((node (ecb-tree-buffer-get-node-at-point))
          (menu-creator (ecb-tree-buffer-spec->menu-creator ecb-tree-buffer-spec)))
      (when (and node (functionp menu-creator))
        (let* ((menu (cdr (assoc (ecb-tree-node->type node)
                                 (ecb-tree-buffer-create-menus
                                  (funcall (ecb-tree-buffer-spec->menu-creator
                                            ecb-tree-buffer-spec)
                                           (buffer-name) node)
                                  t))))
               (menu-title-creator
                (cdr (assoc (ecb-tree-node->type node)
                            (ecb-tree-buffer-spec->menu-titles ecb-tree-buffer-spec))))
               (menu-title (cl-typecase menu-title-creator
                             (string menu-title-creator)
                             (function (funcall menu-title-creator node))
                             (otherwise "Tree-buffer-nodemenu"))))
          (when menu
            (ecb-tree-buffer-popup-menu event menu menu-title node)))))))

(defun ecb-tree-buffer-show-modeline-menu (event)
  "Display a popup-menu for the modeline of current tree-buffer.
For an description of EVENT see `ecb-tree-buffer-popup-menu'."
  (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
    (let* ((menu-creator (ecb-tree-buffer-spec->modeline-menu-creator ecb-tree-buffer-spec))
           (menu (and menu-creator (funcall menu-creator (buffer-name)))))
      (when menu
        (ecb-tree-buffer-popup-menu event
                                (ecb-tree-buffer-create-menu menu)
                                "Tree-buffer modeline-menu")))))

(defmacro ecb-tree-buffer-defpopup-command (name docstring &rest body)
  "Define a new popup-command for a tree-buffer.
NAME is the name of the popup-command to create. It will get one optional
argument NODE (s.b.) and a list of zero or more extra arguments called
REST-ARG-LIST, so the argument-signature of the generated command is
\(&optional node &rest rest-arg-list). DOCSTRING is a documentation string to
describe the function. BODY is the code evaluated when this command is called
from a popup-menu of a tree-buffer.

BODY can refer to NODE which is bound to the node for which this popup-command
is called (i.h. that node with the point at call-time of this command) and to
REST-ARG-LIST which is a list of zero or more extra arguments. If the
generated command is called by ECB via the popup-mechanism (or the
tmm-mechanism) then REST-ARG-LIST is always nil. This argument list is to have
the freedom to program such a command more generally so it can not only be
called via popup but also called from some arbitrary elisp-code which can then
call this command with more arguments than only a NODE - if necessary.

With the function `ecb-tree-node->data' the related data of NODE is accessible
and returns for example in case of the directories buffer the directory for
which the popup-menu has been opened. The BODY can do any arbitrary things
with this node-data. In general all accessors (ecb-tree-node->*) for a node
can be used.

Example for the usage of this macro:

\(ecb-tree-buffer-defpopup-command ecb-my-special-dir-popup-function
   \"Prints the name of the directory of the node under point.\"
  (let ((node-data=dir (ecb-tree-node->data node))
          (first-arg-of-rest-args (car rest-arg-list)))
    (message \"Dir under node: %s\" node-data=dir)))"
  `(eval-and-compile
     (defun ,name (&optional node &rest rest-arg-list)
       ,(concat docstring
                "\n\n"
                "This is a generated command intended to be called via the popup-menu of ECB.\n"
                "The arguments NODE and REST-ARG-LIST can not be inserted in an interactive\n"
                "way by the end-user but are passed from ECB to this command.\n"
                "NODE is that node-object for which this command is called. If NODE is nil\n"
                "then the current node at point in the currently selected tree-buffer is used.\n"
                "REST-ARG-LIST is a list of zero or more extra arguments passed to this command.")
       (interactive)
       (let ((node (if (and (called-interactively-p 'interactive) (null node))
                       (ecb-tree-buffer-get-node-at-point)
                     node)))
         ;; REST-ARG-LIST is part of the generated signature. Bodies that
         ;; do not read it must not warn under lexical binding.
         (ignore rest-arg-list)
         (when node
           ,@body)))))

(put 'ecb-tree-buffer-defpopup-command 'lisp-indent-function 1)

;; pressed keys

(defun ecb-tree-buffer-tab-pressed ()
  "Perform the defined action after a TAB-hit."
  (interactive)
  (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
    (let ((node (ecb-tree-buffer-get-node-at-point)))
      (when (ecb-tree-node->expandable node)
	(when (and (ecb-tree-buffer-spec->node-expanded-fn ecb-tree-buffer-spec)
		   (not (ecb-tree-node->expanded node)))
	  (funcall (ecb-tree-buffer-spec->node-expanded-fn ecb-tree-buffer-spec)
                   node 0 nil nil nil (buffer-name)))
        (when (ecb-tree-node->expandable node)
          (when (and (ecb-tree-node->expanded node)
                     (ecb-tree-buffer-spec->node-collapsed-fn ecb-tree-buffer-spec))
            (funcall (ecb-tree-buffer-spec->node-collapsed-fn ecb-tree-buffer-spec)
                     node 0 nil
                     nil nil (buffer-name)))
          (ecb-tree-node-toggle-expanded node))
	;; Update the tree-buffer with optimized display of NODE
	(ecb-tree-buffer-update node)))))

(defun ecb-tree-buffer-arrow-pressed ()
  "Perform smart arrow-key navigation/movement."
  (interactive)
  (unless (not (equal (selected-frame) ecb-tree-buffer-frame))
    (let ((node (ecb-tree-buffer-get-node-at-point))
          (arrow-key (ecb-tree-buffer-event-to-key last-command-event)))
      (cl-case arrow-key
        (up
         (forward-line -1)
         (beginning-of-line)
         (re-search-forward ecb-tree-buffer-incr-searchpattern-indent-prefix nil t))
        (down
         (forward-line 1)
         (beginning-of-line)
         (re-search-forward ecb-tree-buffer-incr-searchpattern-indent-prefix nil t))
        (right
         (if (and (ecb-tree-node->expandable node)
                  (not (ecb-tree-node->expanded node)))
             (ecb-tree-buffer-tab-pressed)
           ;; jump to the first subnode
           (forward-line 1)
           (beginning-of-line)
           (re-search-forward ecb-tree-buffer-incr-searchpattern-indent-prefix nil t)))
        (left
         (if (ecb-tree-node->expanded node)
             (ecb-tree-buffer-tab-pressed)
           ;; jump to next higher node
           (let* ((new-indent-factor (/ (max 0 (- (ecb-tree-node-indentlength node)
                                                  (ecb-tree-buffer-spec->tree-indent
                                                   ecb-tree-buffer-spec)))
                                        (ecb-tree-buffer-spec->tree-indent ecb-tree-buffer-spec)))
                  (search-string
                   (concat (ecb-tree-buffer-gen-searchpattern-indent-prefix new-indent-factor)
                           "[^ `|]")))
             (re-search-backward search-string nil t)
             (beginning-of-line)
             (re-search-forward ecb-tree-buffer-incr-searchpattern-indent-prefix nil t))))))))


;; headerline stuff
;; stolen from cedets stickyfunc-minor-mode - thanks to Eric ;-)

(defun ecb-tree-buffer-sticky-default-indent-string ()
  (if window-system
      (concat
       (condition-case nil
	   ;; Test scroll bar location
	   (let ((charwidth (ecb-tree-buffer-frame-char-width))
		 (scrollpos (frame-parameter (selected-frame)
					     'vertical-scroll-bars))
		 )
	     (if (or (eq scrollpos 'left)
		     ;; Now wait a minute.  If you turn scroll-bar-mode
		     ;; on, then off, the new value is t, not left.
		     ;; Will this mess up older emacs where the default
		     ;; was on the right?  I don't think so since they don't
		     ;; support a header line.
		     (eq scrollpos t))
		 (let ((w (when (boundp 'scroll-bar-width)
			    (symbol-value 'scroll-bar-width))))
		
		   (if (not w)
		       (setq w (frame-parameter (selected-frame)
						'scroll-bar-width)))

		   ;; in 21.2, the frame parameter is sometimes empty
		   ;; so we need to get the value here.
		   (if (not w)
		       (setq w (+ (get 'scroll-bar-width 'x-frame-parameter)
				  ;; In 21.4, or perhaps 22.1 the x-frame
				  ;; parameter is different from the frame
				  ;; parameter by only 1 pixel.
				  1)))

		   (if (not w)
		       "   "
		     (setq w (+ charwidth w))   ; Some sort of border around
					        ; the scrollbar.
		     (make-string (/ w charwidth) ? )))
	       ""))
	 (error ""))
       (condition-case nil
	   ;; Test fringe size.
	   (let* ((f (window-fringes))
		  (fw (car f))
		  (numspace (/ fw (ecb-tree-buffer-frame-char-width)))
		  )
	     (make-string numspace ? ))
	 (error
	  ;; Well, the fancy new Emacs functions failed.  Try older
	  ;; tricks.
	  (condition-case nil
	      ;; I'm not so sure what's up with the 21.1-21.3 fringe.
	      ;; It looks to be about 1 space wide.
	      (if (get 'fringe 'face)
		  " "
		"")
	    (error ""))))
       )
    ;; Not Emacs or a window system means no scrollbar or fringe,
    ;; and perhaps not even a header line to worry about.
    ""))


(defun ecb-tree-buffer-stickynode-header-line-format ()
  "The header line format used by sticky func mode."
  (ecb-tree-buffer-stickynode-fetch-stickyline))

(defun ecb-tree-buffer-goto-sticky-node ()
  "Go in current tree-buffer to that node which should be sticky.
Returns the line-number of the sticky node."
  (goto-char (window-start))
  (forward-line -1)
  (end-of-line)
  ;; This is the node under the header-line
  (let* ((node-under-header-line (ecb-tree-buffer-get-node-at-point))
         (node-at-window-start (save-excursion
                                 (forward-line 1)
                                 (ecb-tree-buffer-get-node-at-point)))
         (parent-node (and node-at-window-start
                           (ecb-tree-node->parent node-at-window-start)))
         (node-to-go (if (eq parent-node (ecb-tree-buffer-get-root))
                         node-under-header-line
                       parent-node)))
    ;; we must go the node itself so we can get the whole
    ;; line - otherwise we would not get the right icons etc...
    (ecb-tree-buffer-goto-line (ecb-tree-buffer-displayed-node-linenr node-to-go)))
  (ecb-tree-buffer-current-line))


(defun ecb-tree-buffer-stickynode-fetch-stickyline ()
  "Make the parent-node at the top of the current tree-window sticky.
The selected window is still the user's buffer while the tree buffer is
being created. `window-start' from that window is not a position in this
buffer, and `count-lines' then signals `args-out-of-range'."
  (let* ((win (get-buffer-window (current-buffer) t))
         (str
          (if (null win)
              ""
            (with-selected-window win
              (if (= 0 (count-lines (point-min) (window-start)))
                  ""
                (save-current-buffer
                  ;; here we have at least one node under the header-line
                  (ecb-tree-buffer-goto-sticky-node)
                  (buffer-substring (ecb-tree-buffer-line-beginning-pos)
                                    (ecb-tree-buffer-line-end-pos)))))))
	 (start 0))
    ;; we must handle the special sign % of head-line-format!
    (save-match-data
      (while (string-match "%" str start)
        (setq str (replace-match "%%" t t str 0)
              start (1+ (match-end 0)))
        ))
    ;; In 21.4 (or 22.1) the header doesn't expand tabs.  Hmmmm.
    ;; We should replace them here.
    ;;
    ;; This hack assumes that tabs are kept smartly at tab boundaries
    ;; instead of in a tab boundary where it might only represent 4 spaces.
    (save-match-data
      (while (string-match "\t" str start)
        (setq str (replace-match "        " t t str 0))))
    str))


;; tree-buffer creation

(defun ecb-tree-buffer-create-mouse-key (button trigger &optional modifier key-qualifier)
  "Create a mouse-key which can be bound to a command via `define-key'.
BUTTON is the number of the mouse-button which can be 1, 2 or 3. TRIGGER
determines when the command is triggered, values can be `button-press' and
`button-release'. The third optional modifier can be one of the symbols `shift',
`control' or `meta'. The fourth optional argument KEY-QUALIFIER is only used by
GUN Emacs and can be an additional key-qualifier symbol like `mode-line' or
`header-line'.
MODIFIER is an argument."
  (let ((mouse-button (format "%smouse-%d"
                         (if (equal trigger 'button-press)
                           "down-"
                           "")
                          button))
        (modifier-elem (cl-case modifier
                         (shift "S-")
                         (control "C-")
                         (meta "M-")
                         (otherwise ""))))

    (if (and key-qualifier (symbolp key-qualifier))
        (vector key-qualifier (intern (concat modifier-elem mouse-button)))
      (vector (intern (concat modifier-elem mouse-button))))))

(cl-defun ecb-tree-buffer-create (name
                            &key
                            frame
                            mouse-action-trigger
                            is-click-valid-fn
                            node-selected-fn
                            node-expanded-fn
                            node-collapsed-fn
                            node-mouse-over-fn
                            mouse-highlight-fn
                            node-data-equal-fn
                            maybe-empty-node-types
                            leaf-node-types
                            menu-creator
                            menu-titles
                            modeline-menu-creator
                            sticky-parent-p
                            sticky-indent-string
                            sticky-parent-fn
                            trunc-lines
                            read-only
                            tree-indent
                            incr-search-p
                            incr-search-additional-pattern
                            reduce-tree-for-incr-search-fn
                            arrow-navigation
                            hor-scroll-step
                            default-images-dir
                            additional-images-dir
                            image-file-prefix
                            tree-style
                            ascii-guide-face
                            type-facer
                            expand-symbol-before-p
                            highlight-node-face
                            general-face
                            after-create-hook
                            after-update-hook)
  "Creates a new tree buffer and returns the newly created buffer.
This function creates also a special data-storage for this tree-buffer which
can be accessed via `ecb-tree-buffer-set-data-store' and
`ecb-tree-buffer-get-data-store'.
The user of this tree-buffer can store any arbitrary data in this storage.
Before using the accessor-functions above the tree-buffer has to be the
current buffer!

NAME: Buffername of the new tree-buffer.

The rest of the arguments are key-arguments of the form :arg-name arg-value,
so for example a call looks like (ecb-tree-buffer-create <buffer-name> :frame
<frame-object> ...). The following key-arguments can be arranged in any
arbitrary order but all of them are not-optional! The key-arg-name is always a
: followed by the lowercase version of the mentioned argument below (e.g.
FRAME --> :frame, MOUSE-ACTION-TRIGGER --> :mouse-action-trigger)

FRAME: Frame in which the tree-buffer is displayed and valid. All key-bindings
       and interactive functions of the tree-buffer work only if called in
       FRAME otherwise nothing is done!
MOUSE-ACTION-TRIGGER: When a mouse-action is triggered. Allowed values:
                      `button-release' and `button-press'.
IS-CLICK-VALID-FN: `ecb-tree-buffer-create' rebinds mouse-1, mouse-2, RET (and
                   TAB) and also in combination with shift and control (not
                   with TAB). IS-CLICK-VALID-FN is called first if a node or
                   an expand-symbol is clicked. This function is called with
                   five arguments:
                   - mouse-button: The clicked mouse-button or RET or TAB (0
                     = RET or TAB, 1 = mouse-1, 2 = mouse 2)
                   - shift-pressed: non nil if the SHIFT-key was pressed
                     during mouse-click or RET.
                   - control-pressed: non nil if the CONTROL-key was pressed
                     during mouse-click or RET.
                   - meta-pressed: non nil if the META-key was pressed during
                     mouse-click or RET.
                   - ecb-tree-buffer-name: The buffer-name of the tree-buffer
                     where the node has been clicked.
                   The function must return not nil iff exactly this click/hit
                   is accepted. If the function returns nil then really
                   nothing is done by the tree-buffer after this click/hit!
NODE-SELECTED-FN: Function to call if a node has been selected. This function
                  is called with the following parameters:
                  - node: The selected node
                  - mouse-button (0 = RET, 1 = mouse-1, 2 = mouse 2)
                  - shift-pressed
                  - control-pressed
                  - meta-pressed
                  - ecb-tree-buffer-name
                  For the last four arguments see the description above. This
                  function has to ensure that the expandable- and
                  expanded-state of the selected node is correct after
                  returning.
NODE-EXPANDED-FN: Function to call if a node is expandable, point stays onto
                  the expand-symbol and node is not already expanded. This
                  function is called with the following parameters:
                  - node: The selected node
                  - mouse-button (0 = TAB, 1 = mouse-1, 2 = mouse 2)
                  - shift-pressed
                  - control-pressed
                  - meta-pressed
                  - ecb-tree-buffer-name
                  This function should add all children nodes to this node if
                  not already done (if possible). This function has to ensure
                  that the expandable- and expanded state of the selected node
                  is correct after returning!
NODE-COLLAPSED-FN: Function to call if a node is expandable, point stays
                   onto the expand-symbol and node is already expanded.
                   This function is called with the following parameters:
                   - node: The selected node
                   - mouse-button (0 = TAB, 1 = mouse-1, 2 = mouse 2)
                   - shift-pressed
                   - control-pressed
                   - meta-pressed
                   - ecb-tree-buffer-name
                   This function is only a callback to inform the owner/user
                   of this tree-buffer that this node has been collapsed. This
                   function must not modify the expandable- or expanded state
                   of the selected node!
NODE-MOUSE-OVER-FN: Function to call when the mouse is moved over a node. This
                    function is called with three arguments: NODE, WINDOW,
                    NO-PRINT, each of them related to the current tree-buffer.
                    If NO-PRINT is nil then the function must print the text
                    itself in any manner. This function must always return the
                    text which either is printed by the function itself or by
                    the caller (if NO-PRINT is not nil). The current buffer
                    for this function is the tree-buffer itself.
                    With GNU Emacs this function is called by the
                    `help-echo' property added to each node.
MOUSE-HIGHLIGHT-FN: If nil then in this tree-buffer no node is highlighted
                    when the mouse moves over it. If t then each node is
                    highlighted when the mouse moves over it. If a function
                    then it is called with the node as argument and if it
                    returns not nil then the node will be highlighted when the
                    mouse moves over it - otherwise no highlighting takes place.
NODE-DATA-EQUAL-FN: Function used by the tree-buffer to test if the data of
                    two tree-nodes are equal. The function is called with two
                    args: The DATA-slots of the two tree-nodes.
MAYBE-EMPTY-NODE-TYPES: Nil or a list of node-types (a node-type is an
                        integer which must be set for `ecb-tree-node-new').
                        Nodes
                        with one of these types are treated as empty if they
                        are not expandable (i.e. they have no children) and
                        will be displayed with the empty-symbol ([x]); for
                        other nodes see next argument.
LEAF-NODE-TYPES: Nil or a list of node-types (see above). Nodes
                 with one of these types are treated as leafs and will be
                 displayed with the leaf-symbol (*). Summary for
                 MAYBE-EMPTY-NODE-TYPES and LEAF-NODE-TYPES:
                 * Expandable nodes will always be displayed either with the
                   open- or with the close-symbol.
                 * Not-expandable nodes with a node-type contained in
                   MAYBE-EMPTY-NODE-TYPES will be displayed with the
                   empty-symbol.
                 * Not-expandable nodes with a node-type contained in
                   LEAF-NODE-TYPES will be displayed with the leaf-symbol.
                 * All other nodes will be displayed with no symbol just with
                   correct indentation.
MENU-CREATOR: Nil or function which has to return nil or a list of conses,
              each cons for a known node-type of this tree-buffer (the
              node-type of a node is an integer). Example: ((0 .
              menu-for-type-0) (1 . menu-for-type-1)). The cdr of a cons must
              be a menu in the same format `ecb-tree-buffer-create-menu' expects
              as argument - see the documentation of this function for
              details. This function gets two argument: The name of the
              tree-buffer and the node for which a popup-menu should be
              opened.
MENU-TITLES: Nil or a list conses, each cons for a node-type. See
             MENU-CREATOR. The cdr of a cons must be either a string or a
             function which will be called with current node under point and
             must return a string which is displayed as the menu-title.
MODELINE-MENU-CREATOR: Nil or a function which has to return nil or a menu in
                       the same format `ecb-tree-buffer-create-menu' expects as
                       argument - see the documentation of this function for
                       details. This function gets one argument: The name of
                       the tree-buffer. If the function returns a menu then
                       this menu will be displayed when the user clicks with
                       mouse-button 3 at the modeline of the tree-buffer. The
                       menu-title will be \"Tree-buffer modeline-menu\".
STICKY-PARENT-P: If not nil then with GNU Emacs >= 21 the tree-buffer displays
                 in its header-line the unvisible parent-node if there is any.
                 STICKY-PARENT-FN is used to get this parent node.
STICKY-INDENT-STRING: String used for indendation of the sticky node in the
                      header-line so it matches the tree-display.
STICKY-PARENT-FN: Function used to get that parent node which should be sticky.
                  This function gets as argument a node and
                  should either return nil (if there is not
                  suitable parent node) or a node. This node will
                  be displayed as sticky in the header-line of the
                  tree-buffer. If nil is returned and STICKY-PARENT-P is not
                  nil then just the node under the header-line is displayed.
                  If this argument is nil and STICKY-PARENT-P is not nil then
                  always the next unvisible parent node will be displayed in
                  the header-line.
TRUNC-LINES: Should lines in this tree buffer be truncated (not nil).
READ-ONLY: Should the treebuffer be read-only (not nil).
TREE-INDENT: Spaces subnodes should be indented. Ignored if TREE-STYLE is
             `image' (see below).
INCR-SEARCH-P: Should the incremental search be enabled in the tree-buffer.
               Three choices: `prefix', `substring', nil. See the command
               `ecb-tree-buffer-incremental-node-search'.
INCR-SEARCH-ADDITIONAL-PATTERN: Every search-pattern is prefixed at least
with `ecb-tree-buffer-incr-searchpattern-indent-prefix' and
`ecb-tree-buffer-incr-searchpattern-expand-prefix' to jump over not
important stuff. If this
                                argument is not nil then it must be a
                                cons-cell where car is a string which should
                                be a regexp-pattern which is added to the
                                basic-prefix pattern and both of them prefix
                                the incr-search-pattern. The cdr is the number
                                of subexpressions in this pattern.
REDUCE-TREE-FOR-INCR-SEARCH-FN: Nil or a function which is called
                                directly after changing the current
                                incremental search-pattern by typing and
                                directly before the tree-buffer performes this
                                new search. The function gets two arguments:
                                The current search-pattern as typed in by the
                                user and the full serch-regexp build by
                                tree-buffer based on the plain search-pattern.
                                The purpose of such a function is to apply the
                                passed search-pattern as a filter to the
                                tree-contents to reduce the tree to tree-nodes
                                matching this filter. The passed full
                                search-regexp (the second argument) is build
                                and used by tree-buffer itself to exclude some
                                stuff not relevant for the search (e.g.
                                guide-lines etc..., see also the argument
                                INCR-SEARCH-ADDITIONAL-PATTERN above). The
                                function can change the search-pattern typed
                                in by the user (the first argument) if this
                                is necessary. So the function must always
                                return the finaly applied search-pattern based
                                on the first argument passed to the function.
                                The returned value must be a string but can be
                                the empty string (means no filter has been
                                applied). Current buffer is the tree-buffer.
ARROW-NAVIGATION: If not nil then a smart navigation with arrow keys is offered.
HOR-SCROLL-STEP: Number of columns a hor. scroll in the tree-buffer
                 should scroll.
                 If not nil then M-mouse-1 and M-mouse-2 scroll left and right
                 and also M-<left-arrow> and M-<right-arrow>.
DEFAULT-IMAGES-DIR: Full path where the default images for the tree-buffer can
                    be found. It should contain an image for every name of
                    `ecb-tree-buffer-tree-image-names'.
ADDITIONAL-IMAGES-DIR: Additional image-dir which should be searched first for
                       images needed for current tree-buffer. If the image can
                       not be found in this directory then DEFAULT-IMAGES-DIR
                       is searched. If the image can't even found here the
                       related ascii-symbol is used.
IMAGE-FILE-PREFIX: Common prefix for all image-files for this tree-buffer,
                   e.g. \"ecb-\".
TREE-STYLE: There are three different styles available:
            Image-style (value `image'): Very nice and modern because
            image-icons are used to display the tree-buffer. For this style
            the arguments TREE-INDENT and EXPAND-SYMBOL-BEFORE-P have no
            effect!

            Ascii-style with guide-lines (value `ascii-guides'):
            [-] ECB
             |  [+] code-save
             `- [-] ecb-images
                 |  [-] directories
                 |   |  [-] height-15
                 |   |   |  * close.xpm
                 |   |   |  * empty.xpm
                 |   |   |  * leaf.xpm
                 |   |   `- * open.xpm
                 |   |  [+] height-17
                 |   |  [+] height-19
                 |   `- [+] height-21
                 |  [x] history
                 |  [x] methods
                 `- [x] sources

            Ascii-style without guide-lines (value `ascii-no-guides'):
            [-] ECB
                [+] code-save
                [-] ecb-images
                    [-] directories
                        [-] height-15
                            * close.xpm
                            * empty.xpm
                            * leaf.xpm
                            * open.xpm
                        [+] height-17
                        [+] height-19
                        [+] height-21
                    [x] history
                    [x] methods
                    [x] sources

            Both ascii-styles are affected by the args TREE-INDENT and
            EXPAND-SYMBOL-BEFORE-P..
ASCII-GUIDE-FACE: If TREE-STYLE is `ascii-guides' then this defines the face
                  the guides should be displayed with.
TYPE-FACER: Nil or a list of one or more conses, each cons for a node-type (a
            node-type is an integer which must be set for `ecb-tree-node-new').
            The cdr of a cons can be:
            - a face-symbol
            - a function-symbol which gets two arguments (see
              `ecb-tree-buffer-insert-text'). This function can do anything, but
              normally it should face a tree-node.
            - the symbol t. Then the tree-buffer assumes that the node-text is
              already faced and therefore it does not face the node, means it
              does nothing then inserting the node-text, if the tree-buffer is
              updated.
EXPAND-SYMBOL-BEFORE-P: If not nil then the expand-symbol is displayed before
                        the node-text. Ignored when TREE-STYLE is `image' and
                        Emacs can display images.
HIGHLIGHT-NODE-FACE: Face used for highlighting current selected node in this
                     tree-buffer.
GENERAL-FACE: General face in which the whole tree-buffer should be displayed.
AFTER-CREATE-HOOK: A function or a list of functions (with no arguments)
                   called directly after creating the tree-buffer and defining
                   it's local keymap. For example such a function can add
                   additional key-bindings for this tree-buffer local keymap
                   (use `local-set-key' for this).
AFTER-UPDATE-HOOK: A function or a list of functions (with no arguments)
                   called each time after the tree-buffer has been updated via
                   `ecb-tree-buffer-update'.

   See Info node `(ecb)tree-buffer' for all details of using tree-buffers."

  (let ((nop (function (lambda (_e) (interactive "e"))))
        (a-c-h (if (functionp after-create-hook)
                   (list after-create-hook)
                 after-create-hook))
        (mouse-action-trigger-not (if (equal mouse-action-trigger
                                             'button-press)
                                      'button-release
                                    'button-press)))

    (set-buffer (get-buffer-create name))

    (make-local-variable 'truncate-lines)
    (make-local-variable 'truncate-partial-width-windows)
    (setq truncate-lines trunc-lines)
    (setq truncate-partial-width-windows trunc-lines)

    (setq cursor-in-non-selected-windows nil)

    (setq buffer-read-only read-only)

    (make-local-variable 'ecb-tree-buffer-key-map)
    (setq ecb-tree-buffer-key-map (make-sparse-keymap))

    (make-local-variable 'ecb-tree-buffer-frame)
    (setq ecb-tree-buffer-frame frame)

    (make-local-variable 'ecb-tree-buffer-root)
    (setq ecb-tree-buffer-root (ecb-tree-node-new-root))

    (make-local-variable 'ecb-tree-buffer-displayed-nodes)
    (ecb-tree-buffer-initialize-displayed-nodes)

    (make-local-variable 'ecb-tree-buffer-spec)
    (setq ecb-tree-buffer-spec
          (ecb-tree-buffer-spec-new :tree-indent tree-indent
                                :menu-creator menu-creator
                                :menu-titles menu-titles
                                :modeline-menu-creator modeline-menu-creator
                                :sticky-parent-p sticky-parent-p
                                :sticky-indent-string sticky-indent-string
                                :sticky-parent-fn sticky-parent-fn
                                :type-facer type-facer
                                :expand-symbol-before-p expand-symbol-before-p
                                :mouse-action-trigger mouse-action-trigger
                                :is-click-valid-fn is-click-valid-fn
                                :node-selected-fn node-selected-fn
                                :node-expanded-fn node-expanded-fn
                                :node-collapsed-fn node-collapsed-fn
                                :node-mouse-over-fn node-mouse-over-fn
                                :mouse-highlight-fn mouse-highlight-fn
                                :node-data-equal-fn node-data-equal-fn
                                :after-update-hook after-update-hook
                                :maybe-empty-node-types maybe-empty-node-types
                                :leaf-node-types leaf-node-types
                                :general-face general-face
                                :incr-search-p incr-search-p
                                :incr-search-additional-pattern incr-search-additional-pattern
                                :reduce-tree-for-incr-search-fn reduce-tree-for-incr-search-fn
                                :hor-scroll-step hor-scroll-step
                                :default-images-dir default-images-dir
                                :additional-images-dir additional-images-dir
                                :image-file-prefix image-file-prefix
                                :style tree-style
                                :ascii-guide-face ascii-guide-face))

    (make-local-variable 'ecb-tree-buffer-incr-searchpattern)
    (make-local-variable 'ecb-tree-buffer-last-incr-searchpattern)
    (make-local-variable 'ecb-tree-buffer-incr-searchpattern-indent-prefix)
    (setq ecb-tree-buffer-incr-searchpattern "")
    (setq ecb-tree-buffer-last-incr-searchpattern "")
    (setq ecb-tree-buffer-incr-searchpattern-indent-prefix
          (ecb-tree-buffer-gen-searchpattern-indent-prefix))

    (make-local-variable 'ecb-tree-buffer-highlight-overlay)
    (setq ecb-tree-buffer-highlight-overlay (ecb-tree-buffer-make-overlay 1 1))
    (ecb-tree-buffer-overlay-put ecb-tree-buffer-highlight-overlay
                             'face highlight-node-face)

    (make-local-variable 'ecb-tree-buffer-general-overlay)
    (setq ecb-tree-buffer-general-overlay (ecb-tree-buffer-make-overlay 1 1))
    (ecb-tree-buffer-overlay-put ecb-tree-buffer-general-overlay 'face
                             general-face)


    (make-local-variable 'ecb-tree-buffer-highlighted-node)
    (setq ecb-tree-buffer-highlighted-node nil)
    (make-local-variable 'ecb-tree-buffer-hscroll-number)
    (setq ecb-tree-buffer-hscroll-number 0)

    ;; initialize the user-data-storage for this tree-buffer.
    (set (make-local-variable 'ecb-tree-buffer-data-store) nil)
    ;; initialize the local image-cache for this tree-buffer
    (set (make-local-variable 'ecb-tree-buffer-local-image-cache) nil)

    ;; set a special syntax table for tree-buffers
    (set-syntax-table ecb-tree-buffer-syntax-table)

    ;; keyboard setting
    (when incr-search-p
      ;; settings for the incremental search.
      ;; for all keys which are bound to `self-insert-command' in `global-map'
      ;; we change this binding to `ecb-tree-buffer-incremental-node-search'.
      (substitute-key-definition 'self-insert-command
                                 'ecb-tree-buffer-incremental-node-search
                                 ecb-tree-buffer-key-map
                                 global-map)
      ;; [delete] and [backspace] are the graphical keys.  A terminal
      ;; Backspace sends DEL, character 127, which is not those symbols.
      (define-key ecb-tree-buffer-key-map (kbd "DEL")
        'ecb-tree-buffer-incremental-node-search)
      (define-key ecb-tree-buffer-key-map [delete]
        'ecb-tree-buffer-incremental-node-search)
      (define-key ecb-tree-buffer-key-map [backspace]
        'ecb-tree-buffer-incremental-node-search)
      (define-key ecb-tree-buffer-key-map [home]
        'ecb-tree-buffer-incremental-node-search)
      (define-key ecb-tree-buffer-key-map [end]
        'ecb-tree-buffer-incremental-node-search))

    (define-key ecb-tree-buffer-key-map (kbd "<RET>")
      (function (lambda ()
                  (interactive)
                  (ecb-tree-buffer-select 0 nil))))
    (define-key ecb-tree-buffer-key-map (kbd "<S-return>")
      (function (lambda ()
                  (interactive)
                  (ecb-tree-buffer-select 0 '(shift)))))
    (define-key ecb-tree-buffer-key-map (kbd "<C-return>")
      (function (lambda ()
                  (interactive)
                  (ecb-tree-buffer-select 0 '(control)))))
    (define-key ecb-tree-buffer-key-map (kbd "<M-return>")
      (function (lambda ()
                  (interactive)
                  (ecb-tree-buffer-select 0 '(meta)))))
    (define-key ecb-tree-buffer-key-map (kbd "<C-S-return>")
      (function (lambda ()
                  (interactive)
                  (ecb-tree-buffer-select 0 '(shift control)))))

    (define-key ecb-tree-buffer-key-map (kbd "TAB") 'ecb-tree-buffer-tab-pressed)

    (when arrow-navigation
      (define-key ecb-tree-buffer-key-map (kbd "<up>") 'ecb-tree-buffer-arrow-pressed)
      (define-key ecb-tree-buffer-key-map (kbd "<down>") 'ecb-tree-buffer-arrow-pressed)
      (define-key ecb-tree-buffer-key-map (kbd "<right>") 'ecb-tree-buffer-arrow-pressed)
      (define-key ecb-tree-buffer-key-map (kbd "<left>") 'ecb-tree-buffer-arrow-pressed))

    (define-key ecb-tree-buffer-key-map (kbd "M-m")
      'ecb-tree-buffer-show-node-menu-keyboard)

;;     (mapc (function
;;            (lambda (key)
;;              (ecb-tree-buffer-define-mouse-key 1 key)))
;;           '(nil shift control meta))

    (cl-macrolet ((tbc-define-mouse-key-1/2 (button key)
                `(progn
                   (define-key ecb-tree-buffer-key-map
                     (ecb-tree-buffer-create-mouse-key ,button mouse-action-trigger ,key)
                     (function (lambda(e)
                                 (interactive "e")
                                 (ecb-tree-buffer-mouse-set-point e)
                                 (ecb-tree-buffer-select ,button (list ,key)))))
                   (define-key ecb-tree-buffer-key-map
                     (ecb-tree-buffer-create-mouse-key ,button mouse-action-trigger-not ,key)
                     nop)))
               (tbc-define-mouse-key-1/2-header
                (button key)
                `(progn
                   (define-key ecb-tree-buffer-key-map
                     (ecb-tree-buffer-create-mouse-key ,button mouse-action-trigger ,key 'header-line)
                     (function (lambda(e)
                                 (interactive "e")
                                 (ecb-tree-buffer-mouse-set-point e)
                                 (when (< 0 (count-lines (point-min) (window-start)))
                                   ;; we have at least one node under the header-line
                                   (let ((click-col (ecb-tree-buffer-get-event-column e)))
                                     ;; go to the sticky node
                                     (ecb-tree-buffer-goto-sticky-node)
                                     ;; go to beginning of current line
                                     (forward-line 0)
                                     ;; move right
                                     (forward-char click-col))
                                   (ecb-tree-buffer-select ,button (list ,key))))))
                   (define-key ecb-tree-buffer-key-map
                     (ecb-tree-buffer-create-mouse-key ,button mouse-action-trigger-not ,key 'header-line)
                     nop))))

      ;; mouse-1
      (tbc-define-mouse-key-1/2 1 nil)
      (tbc-define-mouse-key-1/2 1 'shift)
      (tbc-define-mouse-key-1/2 1 'control)
      (tbc-define-mouse-key-1/2 1 'meta)
      (define-key ecb-tree-buffer-key-map [drag-mouse-1] nop)
      (define-key ecb-tree-buffer-key-map [double-mouse-1] nop)
      (define-key ecb-tree-buffer-key-map [triple-mouse-1] nop)

      ;; mouse-2
      (tbc-define-mouse-key-1/2 2 nil)
      (tbc-define-mouse-key-1/2 2 'shift)
      (tbc-define-mouse-key-1/2 2 'control)
      (tbc-define-mouse-key-1/2 2 'meta)
      (define-key ecb-tree-buffer-key-map [double-mouse-2] nop)
      (define-key ecb-tree-buffer-key-map [triple-mouse-2] nop)

      (when sticky-parent-p
        (setq header-line-format
              (ecb-tree-buffer-stickynode-header-line-format))
        ;; mouse-1 header-line
        (tbc-define-mouse-key-1/2-header 1 nil)
        (tbc-define-mouse-key-1/2-header 1 'shift)
        (tbc-define-mouse-key-1/2-header 1 'control)
        (tbc-define-mouse-key-1/2-header 1 'meta)

        ;; mouse-2 header-line
        (tbc-define-mouse-key-1/2-header 2 nil)
        (tbc-define-mouse-key-1/2-header 2 'shift)
        (tbc-define-mouse-key-1/2-header 2 'control)
        (tbc-define-mouse-key-1/2-header 2 'meta)
        )
      )

    ;; mouse-3 - here we use hard button-press because this is consitent to
    ;; standard popup-behavior of (X)Emacs
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-press nil)
      (function (lambda(e)
		  (interactive "e")
                  (ecb-tree-buffer-mouse-set-point e)
                  (ecb-tree-buffer-show-node-menu e))))
    (when sticky-parent-p
      (define-key ecb-tree-buffer-key-map
        (ecb-tree-buffer-create-mouse-key 3 'button-press nil 'header-line)
        (function (lambda(e)
                    (interactive "e")
                    (ecb-tree-buffer-mouse-set-point e)
                    (let ((click-col (ecb-tree-buffer-get-event-column e)))
                      ;; go to the sticky node
                      (ecb-tree-buffer-goto-sticky-node)
                      ;; go to beginning of current line
                      (forward-line 0)
                      ;; move right
                      (forward-char click-col))
                    (ecb-tree-buffer-show-node-menu e)))))

    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-press 'shift) nop)
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-press 'control) nop)
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-press 'meta) nop)
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-release nil) nop)
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-release 'shift) nop)
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-release 'control) nop)
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-release 'meta) nop)
    (define-key ecb-tree-buffer-key-map [double-mouse-3] nop)
    (define-key ecb-tree-buffer-key-map [triple-mouse-3] nop)

    ;; modeline bindings....here we use hard coded button-press too - s.a.
    (define-key ecb-tree-buffer-key-map
      (ecb-tree-buffer-create-mouse-key 3 'button-press nil 'mode-line)
      (function (lambda (e)
                  (interactive "e")
                  (ecb-tree-buffer-mouse-set-point e)
                  (ecb-tree-buffer-show-modeline-menu e))))

    ;; scrolling horiz.
    (when hor-scroll-step
      ;; This lets the GNU Emacs user scroll as if we had a horiz.
      ;; scrollbar...
      (define-key ecb-tree-buffer-key-map
        (ecb-tree-buffer-create-mouse-key 1 'button-release nil 'mode-line)
        'ecb-tree-buffer-mouse-hscroll))

    (use-local-map ecb-tree-buffer-key-map)

    (setq tree-buffers (cons (current-buffer) tree-buffers))

    (prog1
        (current-buffer)
      (dolist (f a-c-h)
        (funcall f)))))

(defun ecb-tree-buffer-destroy (ecb-tree-buffer-name)
  "Destroy the tree-buffer with name TREE-BUFFER-NAME. Does nothing if either
ecb-tree-buffer-name is not alive or if it is not a tree-buffer created with
`ecb-tree-buffer-create'."
  (when (and ecb-tree-buffer-name (member (get-buffer ecb-tree-buffer-name) tree-buffers))
    (setq tree-buffers (delq (get-buffer ecb-tree-buffer-name) tree-buffers))
    (ignore-errors (kill-buffer ecb-tree-buffer-name))))


;; editor goodies
(defconst ecb-tree-buffer-font-lock-keywords
  (eval-when-compile
    (let* (
           ;; Function declarations
	   (vf '(
                 "ecb-tree-buffer-defpopup-command"
		 ))
           (kf (if vf (regexp-opt vf t) ""))
           ;; Regexp depths
           (kf-depth (if kf (regexp-opt-depth kf) nil))
           (full (concat
                  ;; Declarative things
                  "(\\(" kf "\\)"
                  ;; Whitespaces & name
                  "\\>[ \t]*\\(\\sw+\\)?"
                  ))
           )
      `((,full
         (1 'font-lock-keyword-face)
         (,(+ 1 kf-depth 1)
          'font-lock-function-name-face
          nil t)))
      ))
  "Highlighted tree-buffer keywords.")

(when (fboundp 'font-lock-add-keywords)
  (font-lock-add-keywords 'emacs-lisp-mode
                          ecb-tree-buffer-font-lock-keywords)
  )


(provide 'ecb-tree-buffer)
;; Previous feature name.  `require' of `tree-buffer' still loads this file.
(provide 'tree-buffer)

;;; ecb-tree-buffer.el ends here
