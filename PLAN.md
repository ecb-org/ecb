# ECB Modernization Plan

Status as of 2026-11-27. Steps 0 and 1 are done on branch `ecb-improvements`
(test-suite plus CI, no changes to ECB itself yet). Steps 2 onward are the
fix work and have been re-planned from the findings of the suite.

Baseline: all 33 files byte-compile with no errors (116 warnings) on Emacs
30.2 and 31.1, autoloads generate, `ecb-activate`/`ecb-deactivate` work, and
`make test` reports 525 tests with 0 unexpected results on both versions.
All 26 built-in layouts draw on Emacs 31.

The steps below are ordered so that each one is independently reviewable and
leaves the tree green. Every step ends with `make ecb autoloads test` green
in CI on Emacs 29, 30 and 31.

AI policy (applies to every PR from here on): MELPA permits AI-assisted
code but requires the human author to be the first and most thorough
reviewer and asks for a Linux-style `;; Assisted-by: AGENT:MODEL` line under
the `;; Author:` line of each file containing AI-generated code. Every file
in `test/` carries one. Any fix PR in which an assistant touched a shipped
`.el` file must add the line to that file, and the PR description must say
so. GNU Emacs and GNU ELPA reject LLM-generated contributions outright, so
none of this work can be offered upstream to Emacs/CEDET without a
clean-room rewrite; MELPA's stance on AI-generated packages is under
review. The immediate focus is targeted, human-reviewed fixes; broader use
of AI assistance is not ruled out and is a judgment call per change, with
the disclosure rule above applying regardless of scope.

How a fix lands: each bug in the ledger has a test marked
`:expected-result :failed`. The fix PR changes the code, removes the marker
(the test then passes as a normal test), and updates the ledger in Step 0.
A PR that fixes a bug without flipping its test is incomplete; a PR whose
fix flips a test it did not intend to has found a second bug or a coupling
and needs a look before merging.

---

## Step 0: Unit test proposal

**Status: done (2026-11-26, revalidated on Emacs 31.1 2026-11-27).** `test/`
holds an ERT suite of 591 tests across 17 files; `make test` runs it in
about 20-30 s on Emacs 30.2 and 31.1, from source or from `.elc`. 0 tests
are marked `:expected-result :failed`. A marked test
documents a real bug in its docstring and flips to an unexpected *pass* when
the bug is fixed, so the suite stays green today and the fix steps below
cannot regress silently.

| File | Tests | Known-bug tests |
|---|---|---|
| `tree-buffer-test.el` | 53 | 0 |
| `ecb-util-test.el` | 51 | 0 |
| `ecb-common-browser-test.el` | 42 | 0 |
| `ecb-test.el` (activation, hooks, sync) | 27 | 0 |
| `ecb-layout-test.el` / `ecb-layout-defs-test.el` | 64 / 10 | 0 / 0 |
| `ecb-file-browser-test.el` | 58 | 0 |
| `ecb-method-browser-test.el` | 54 | 0 |
| `ecb-upgrade-test.el` | 47 | 0 |
| `ecb-advice-scenario-test.el` (port of `ecb-advice-test.el`) | 4 | 0 |
| `ecb-compilation-test.el` | 17 | 0 |
| `ecb-navigate-test.el` | 18 | 0 |
| `ecb-mode-line-test.el` | 10 | 0 |
| `ecb-symboldef-test.el` (+ analyse) | 16 | 0 |
| `ecb-misc-modules-test.el` (help, face, tod, speedbar, compatibility, winman, create-layout, buffertab, jde, eshell, wrappers, autogen) | 83 | 0 |
| `ecb-compatibility-test.el` (behaviour of every `ecb-compatibility.el` advice, ECB and non-ECB branch; the gate for the `defadvice` migration of that file) | 23 | 0 |
| `ecb-integration-test.el` | 12 | 0 |

Known-bug tests (grep `:expected-result :failed` for the full docstrings;
each is assigned to a fix in Step 2 or Step 3):

- `ecb-help`: **fixed.** `ecb-submit-problem-report` files a GitHub issue
  instead of mailing the SourceForge list, and the variable list uses
  `custom-variable-p` (Step 2, item 7).
- `ecb-layout`: **fixed.** Maximizing from the compile window passed the
  window object `ecb-compile-window` to `ecb-window-select`, which only
  accepted a buffer (Step 2, item 3). **Fixed** the startup case where
  `ecb-split-edit-window-after-start` deleted the compile window (Step 2,
  item 8). **Fixed** the left-right maximize flag: the redraw leaves
  every ECB window visible, so no buffer is recorded as maximized
  (Step 3).
- `ecb-common-browser`: **fixed.** `ecb-add-to-advice-set` checked the
  class after pushing the entry, and `ecb-enable-ecb-advice2` printed
  "Advice enable" on every call (Step 3).
- `ecb-util`: **fixed.** `ecb-some` ignored sequences after the first, and
  `ecb-merge-face-into-text` returned the text without the face (Step 3).
- `ecb-file-browser`: **fixed.** `ecb-cache-directory-contents-not`
  accepts a list of regexp strings, and unsorted history is
  most-recent-first (Step 3).
- `ecb-speedbar`: **fixed.** `ecb-get-tags-for-non-semantic-files` used
  `cl-return` outside a `cl-block`, so any grouped imenu index (Ruby,
  Makefile, and the rest) threw out of the function and the methods buffer
  stayed empty (Step 2, item 2).
- `ecb-compilation`: **fixed.** The predicate branch of
  `ecb-compilation-buffer-p` was a `dolist` with no result form, so
  `ecb-compilation-predicates` never matched, and a lambda entry errored on
  `fboundp` (Step 2, item 5).
- `ecb-navigate`: **fixed.** `ecb-nav-remove-node` dropped the tail when
  removing a middle node (Step 2, item 6). **Fixed** the history dump,
  which called `int-to-string` on the sentinel, and `ecb-nav-jump-to-tag`,
  which passed a `:tag` initarg the class does not have (Step 3).
- `ecb-upgrade`: **fixed.** Layout number 20 mapped to the removed
  "speedbar1". It now maps to "left-dir-plus-speedbar" (Step 3).
- `ecb-symboldef`: **fixed.** `ecb-symboldef-get-doc-for-vsymbol` returned
  "". `describe-variable` calls `help-buffer` from its own body, so
  `cl-flet` never redirected the text (Step 3).
- `ecb-buffertab`: **fixed.** `ecb-buffertab-make-menu` appends entries,
  so the result stays a keymap, and `ecb-buffertab-map` is a `defvar`
  (Step 3).
- `ecb-multiframe`: **removed** in Step 6. The setup function was
  fixed in Step 3, then the file was deleted because loading it
  replaced deactivation for every frame.
- `ecb-semantic-wrapper`: **fixed.** The alist mapped the superclass
  helper to `semantic-tag-type-superclass`. The Semantic 2 name is the
  plural `semantic-tag-type-superclasses` (Step 3).
- `ecb-autogen`: **fixed.** A non-interactive load set `find-file-hook`
  to nil and threw away every function already on it (Step 2, item 10).
- `ecb.el`: **fixed.** `ecb-find-file-hook` adds the self-removing
  `ecb-apply-default-tag-filter` to `post-command-hook`, and deactivation
  now removes it when the filter has not yet run (Step 2, item 9).

Found by revalidating on Emacs 31.1 (both are regressions caused by Emacs
changes):

- `ecb-layout`: **fixed.** `ecb-get-other-window` tested
  `ecb-other-window-behavior` with `functionp` before its `cl-case`, and
  Emacs 31 added a builtin function `all`, so users with the option set to
  the symbol `all` (not the default, which is `smart`, but the value the
  upgrade from `ecb-other-window-jump-behavior` produces) got
  `wrong-number-of-arguments` from `C-x o` (Step 2, item 1).
- `ecb-speedbar`: **fixed.** `ecb-speedbar-activate` called
  `speedbar-disable-update` before the speedbar buffer existed; Emacs 31's
  `speedbar-set-timer` runs inside `speedbar-buffer`, so the
  `left-dir-plus-speedbar` layout (and any user layout with a speedbar
  window) failed to draw (Step 2, item 4).

Emacs 31 also changed `cl-block`'s expansion, so that `cl-return` bug
surfaced as `void-variable` instead of `no-catch`. The loop is now
`cl-dolist`, so the throw stays inside the function on every version.

Test-runner note: `test/run-tests.el` sets
`native-comp-enable-subr-trampolines` to nil. Tests stub primitives with
`cl-letf`, and on a native-comp Emacs that would JIT-compile a trampoline
at test time, which needs a working C toolchain and is unrelated to what is
being tested.

Not covered by tests (needs a window system or third-party packages):
mouse/popup handlers, image icons, the interactive drawing part of
`ecb-create-layout`, JDEE, escreen/winring, speedbar-in-ECB. Those modules
have load and graceful-degradation tests only.

The original proposal follows.

ECB has effectively no tests. `ecb-advice-test.el` is a manual "compare the
*Messages* buffer to a comment block" script. Before changing anything, build
a real suite so later steps (especially the advice migration) can be verified
mechanically.

### Framework and layout

- **ERT** (built into Emacs; no external dependency). Tests run with
  `emacs -Q --batch -L . -L test -l ert -l test/<file> -f ert-run-tests-batch-and-exit`.
- New directory `test/`, one file per source module:

  ```
  test/
    ecb-test-helpers.el        shared fixtures and macros
    tree-buffer-test.el
    ecb-util-test.el
    ecb-common-browser-test.el
    ecb-file-browser-test.el
    ecb-method-browser-test.el
    ecb-layout-test.el
    ecb-layout-defs-test.el
    ecb-compilation-test.el
    ecb-navigate-test.el
    ecb-upgrade-test.el
    ecb-advice-test.el         (rewritten from the existing manual script)
    ecb-semantic-wrapper-test.el
    ecb-speedbar-test.el
    ecb-eshell-test.el
    ecb-symboldef-test.el
    ecb-analyse-test.el
    ecb-cycle-test.el
    ecb-help-test.el
    ecb-face-test.el
    ecb-tod-test.el
    ecb-compatibility-test.el
    ecb-winman-support-test.el
    ecb-create-layout-test.el
    ecb-mode-line-test.el
    ecb-integration-test.el    end-to-end activate/drive/deactivate
    fixtures/
      project-a/               small source tree: .el, .c, .py, nested dirs,
                               hidden files, symlinks, an empty dir
      project-b/               second source path for multi-path tests
      custom-old-2.40.el       saved customizations in pre-upgrade format
      custom-old-2.50.el
  ```

- `Makefile` gains `test` (runs everything) and `test-unit` (everything except
  `ecb-integration-test.el`, for fast local loops). `make test` is what CI
  runs in step 1.
- Move `ecb-advice-test.el` out of `ecb_LISP_EL` in `ecb-makedef.mk` so test
  code is not shipped in the distribution tarball.

### Shared helpers (`test/ecb-test-helpers.el`)

- `ecb-test-with-temp-project (var &rest body)` — copies `fixtures/project-a`
  into a temp dir, binds `var` to it, cleans up afterwards. All filesystem
  tests use this; nothing touches the real home directory.
- `ecb-test-with-ecb (&rest body)` — binds `ecb-source-path` to the temp
  project, disables tip-of-the-day, upgrade prompts, and idle timers, calls
  `ecb-activate`, runs body, guarantees `ecb-deactivate` via `unwind-protect`.
  Also binds `ecb-compile-window-height` to a small number so compile-window
  tests work in the 80x24 batch frame.
- `ecb-test-with-layout (name &rest body)` — switches to layout `name` inside
  `ecb-test-with-ecb`.
- `ecb-test-window-tree ()` — returns a canonical sexp describing the current
  frame's window layout (buffer names + sizes) so layout tests can compare
  against expected structures.
- `ecb-test-tree-buffer-lines (buffer-name)` — returns the visible lines of
  a tree buffer with text properties stripped, for golden-output assertions.
- `ecb-test-with-custom-file (fixture &rest body)` — points `custom-file` at
  a copy of a fixture for upgrade tests.
- `ecb-test-no-user-input` — a `cl-letf` wrapper that makes `y-or-n-p`,
  `yes-or-no-p`, `read-string`, `completing-read` return canned values or
  signal, so no test can block on stdin (which is what hung the first manual
  sweep).

### What to test, per module

Priorities: **P1** is needed before touching that module in later steps;
**P2** is wanted before 2.6 release; **P3** is nice-to-have.

#### `tree-buffer.el` (P1, ~117 functions, foundation of every ECB window)

Pure data layer, no window required:
- `tree-node-new`, `tree-node-add-children`, parent/child links, `at-beginning`
  ordering.
- `tree-node-find-child-by-data/name`, `-by-name`, `-remove-child-by-data/name`,
  `tree-node-search-subtree-by-data`, `-by-id`, `tree-node-map-subtree`
  traversal order.
- `tree-node-indent-level`, `tree-node-update`, expandable/shrink-name flags.
- `tree-buffer-remove-elt`, id generation (`tree-node-id-init`, uniqueness).

Rendering layer, uses a real buffer in batch:
- Create a tree buffer with `tree-buffer-create`, add a known tree, call
  `tree-buffer-update`; assert exact line contents and indentation (golden).
- Expand/collapse a node, assert line count and `tree-buffer-get-node-at-point`
  at each line.
- `tree-buffer-find-displayed-node-by-data/name`,
  `tree-buffer-search-displayed-node-list`.
- Name-start column / point helpers (`tree-buffer-get-node-name-start-column`,
  `-start-point`, `-end-point`) against known indentation.
- Highlighting: `tree-buffer-highlight-node-by-data/name` sets an overlay on
  the right line; `tree-buffer-remove-highlight` clears it.
- Incremental search (`tree-buffer-incr-searchpattern`) narrows the displayed
  node list correctly for prefix and substring modes.
- Image icon fallback: `tree-buffer-add-image-icon-maybe` degrades to ASCII
  when `display-images-p` is nil (always true in batch).

#### `ecb-util.el` (P1, ~107 functions, mostly pure)

- List/sequence helpers: `ecb-member`, `ecb-subseq`,
  `ecb-delete-first-occurence-from-list`, `ecb-member-of-symbol/value-list`,
  `ecb-copy-list`, `ecb-set-difference`, `ecb-filter`, `ecb-last`,
  `ecb-first`, `ecb-nth` style helpers.
- String helpers: `ecb-string=`, `ecb-string<`, `ecb-string-trim`,
  `ecb-string-make-singular`, regexp list matching
  (`ecb-match-regexp-list`).
- `ecb-option-get-value` for each supported `:type` and for values set via
  `customize` vs `setq`.
- `ecb-normalize-number` boundary cases (fractions vs absolute, zero,
  negative).
- Filename helpers: `ecb-fix-filename` (trailing slash, env-var substitution,
  `~` expansion, Windows drive letters, double slashes), `ecb-file-exists-p`
  on remote-looking paths, `ecb-directory-sep-char` handling.
- `ecb-with-readonly-buffer`, `ecb-with-dedicated-window`,
  `ecb-exec-in-window` macros: body runs, restores state on non-local exit.
- Timer helpers: `ecb-run-with-idle-timer`/`ecb-cancel-timer` register and
  deregister (assert on `timer-idle-list` membership, do not wait).
- Stack/ring helpers in `ecb-navigate.el` get their own file (below).

#### `ecb-common-browser.el` (P1)

- Advice-set machinery (**the gate for step 4**):
  `defecb-advice-set`, `ecb-add-to-advice-set`, `ecb-enable-advices`,
  `ecb-disable-advices`, `ecb-with-original-adviced-function-set`,
  `ecb-with-ecb-advice`, permanent sets, `ecb-always-disabled-advices`
  refusal to enable, nested `with-original` calls (the "outmost-caller"
  bookkeeping). Assert via `advice-member-p` rather than parsing messages.
- Error cases: unknown advice set, illegal advice class (must *not* mutate
  the set before erroring), and a bare class symbol passed to
  `ecb-enable-ecb-advice`.
- Entries are proper lists `(fn :class advice-fn)`. The old `(fn . class)`
  form went away with `defecb-advice`.
- `ecb-fix-filename` lives here too; see above.
- Buffer registry: `defecb-tree-buffer-creator`, `ecb-ecb-buffer-registry-*`
  (name lookup, set-fcn lookup, tree-buffer-p), `ecb-buffer-is-ecb-buffer-of-current-layout-p`.
- `defecb-autocontrol/sync-function` generates a function that respects
  `ecb-basic-buffer-sync` option semantics (`t`, `nil`, list of modes,
  `'always`) — table-driven test.
- `ecb-window-select` accepts buffer, buffer-name, and (after the fix) a
  window; returns nil when not displayed.
- Popup-menu entry generation (`ecb-create-menu-user-ext-type`,
  `ecb-menu-entry-*`) returns well-formed easymenu lists for the documented
  option shapes.

#### `ecb-file-browser.el` (P1, ~130 functions)

Against the temp fixture project:
- Directory tree build: top-level nodes equal `ecb-source-path` entries;
  aliases from `(path . alias)` entries show the alias.
- `ecb-excluded-directories-regexps`, `ecb-source-file-regexps`,
  `ecb-sources-exclude-cvsignore` filtering; hidden files; symlink to a dir.
- `ecb-prescan-directories-for-emptyness` marks an empty dir unexpandable.
- `ecb-expand-directory-nodes` with level 0/1/2 on the fixture produces the
  expected visible lines; add a test with a `max-depth` guard once it exists.
- Sources buffer content for a selected dir; sort order per
  `ecb-sources-sort-method` (`name`, `extension`, nil) and
  `ecb-sources-sort-ignore-case`.
- `ecb-set-selected-directory` / `ecb-set-selected-source` update
  `ecb-path-selected-directory`/`-source` and highlight the right node.
- History: add, `ecb-clear-history`, `ecb-history-sort-method`,
  `ecb-history-exclude-file-regexps`, bucketing by mode/dir/extension
  (`ecb-history-make-buckets`), max length.
- Caches: `ecb-files-and-subdirs-cache-*`, `ecb-sources-cache-*`,
  `ecb-remote-path-cache-*`, `ecb-vc-cache-*` add/get/remove/clear; cache
  invalidation when a dir is touched (`ecb-directory-update-speedbar` path).
- `ecb-remote-path` parsing for tramp (`/ssh:host:/p`,
  `/ssh:user@host#22:/p`, method-less), ange-ftp style, and a plain local path
  (returns `NOT-REMOTE` in the cache).
- `ecb-get-file-info-text` format for a known file (`cl-letf` the
  attributes).
- VC support hooks: `ecb-vc-dir-managed-by-*` detection against a fixture
  with a fake `.git`/`.svn` dir; `ecb-vc-state` mapping to faces/icons with a
  stubbed `vc-state`.
- Node-info/tooltip text (`ecb-mouse-over-directory-node`, `-source-node`,
  `-history-node`) for each `ecb-*-show-node-info` setting.
- Popup menu actions that are pure: delete/create/rename helpers with the
  user prompt stubbed to confirm, against the temp dir.

#### `ecb-method-browser.el` (P1, ~117 functions)

Use `semantic/bovine/el` on the fixture `.el` files (always available) plus
`imenu` and etags fallbacks:
- `ecb-rebuild-methods-buffer` on a known file yields expected tag names and
  nesting; golden lines.
- `ecb-show-tags` option: filter by tag class per major mode, `collapsed` /
  `expanded` / `flattened` / `hidden` display modes, `ecb-tag-display-function`
  variants, `ecb-type-tag-display`, `ecb-type-tag-expansion`.
- Bucket grouping (`ecb-add-tag-bucket`, `ecb-bucket-node-display`),
  `ecb-methods-nodes-expand-spec` / `-collapse-spec`, `ecb-expand-methods-nodes`
  levels.
- Sorting: `ecb-methods-sort-method`? (only if it exists) and
  `ecb-post-process-semantic-taglist` hooks run in order.
- Filters: `ecb-methods-filter-regexp`, `-protection`, `-tag-class`,
  `-function`, `-current-type`, stacking, `ecb-methods-filter-delete-last`,
  `ecb-methods-filter-none`. Assert displayed tag set after each.
- Fallback paths: a buffer with no semantic support uses imenu
  (`ecb-non-semantic-methods-initial-expand`, `ecb-process-non-semantic-files`),
  a file with a TAGS table uses etags; `ecb-non-semantic-exclude-modes`.
- Sync behaviour: `ecb-method-buffer-sync` on a buffer change, cache hit vs
  rebuild (`ecb-methods-buffer-needs-rebuild-p`), narrowing
  (`ecb-methods-buffer-sync` with `ecb-method-buffer-needs-rebuild`).
- `ecb-tag-visit-post-actions` and `ecb-jump-to-tag` move point to the tag
  start; `ecb-tag-visit-smart-tag-start`, `-recenter`, `-highlight-tag-header`
  individually.
- Current-tag tracking: `ecb-highlight-tag-with-point` modes (`nil`,
  `highlight`, `highlight-scroll`) select the right node when point moves.
- `ecb-get-real-curr-tag`, `ecb-get-tag-name` /
  `ecb-get-tag-parent-names` for nested types.

#### `ecb-layout.el` (P1, ~127 functions)

Everything runs in the batch frame (80x24; override with
`set-frame-size` where a test needs more room):
- `ecb-layout-switch` to every entry in `ecb-available-layouts`; for each,
  assert `ecb-test-window-tree` matches a stored golden sexp (generated once,
  reviewed, committed). This locks the layout engine.
- `ecb-redraw-layout-full`, `-quickly`, `ecb-redraw-layout-preserving-compwin-state`.
- Window size persistence: `ecb-store-window-sizes`, `ecb-restore-window-sizes`,
  `ecb-restore-default-window-sizes`, `ecb-layout-window-sizes` per layout,
  fractional vs absolute sizes.
- `ecb-toggle-ecb-windows`, `ecb-hide-ecb-windows`, `ecb-show-ecb-windows`;
  `ecb-windows-hidden-p` state machine.
- Maximize: `ecb-maximize-ecb-buffer` for each ECB buffer, with point in an
  edit window, in an ECB window, and **in the compile window** (the
  `ecb-window-select` bug), `ecb-undo-maximize-ecb-buffer`,
  `ecb-cycle-maximized-ecb-buffers`, `ecb-maximize-next-after-maximized-select`.
- Compile window: `ecb-toggle-compile-window`, `-height`,
  `ecb-compile-window-state` (`hidden`/`visible`), `ecb-compile-window-temporally-enlarge`
  variants, `ecb-enlarged-compilation-window-max-height`,
  `ecb-compile-window-width` (`frame` vs `edit-window`), persistent vs
  non-persistent (`ecb-compile-window-height` nil).
- Edit-window operations under advice: `split-window-vertically`,
  `-horizontally`, `delete-window`, `delete-other-windows`,
  `other-window`, `switch-to-buffer-other-window`, `display-buffer`,
  `balance-windows` behave per the docstrings when the ECB frame is active,
  and are unchanged in a second frame. These are the highest-value tests for
  step 4; write them before converting `ecb-layout.el`.
- `ecb-canonical-edit-windows-list`, `ecb-canonical-ecb-windows-list`,
  `ecb-point-in-edit-window-number`, `ecb-where-is-point` classification for
  every window type.
- `ecb-layout-define` with a user-defined layout (from `ecb-examples.el`)
  registers and renders; `ecb-layout-undefine` removes it.
- `ecb-ignore-special-display`, `ecb-ignore-display-buffer-function`,
  `ecb-ignore-pop-up-frames` option matrix via `display-buffer`.
- `ecb-split-edit-window-after-start` and `ecb-layout-always-operate-in-edit-window`.
- `ecb-handle-major-mode-visibilty` with `ecb-major-modes-show-or-hide`.
- Mode-line / divider: `ecb-fix-window-size`, `ecb-mode-line-prefixes`,
  `ecb-mode-line-data` via `ecb-mode-line.el` tests.

#### `ecb-layout-defs.el` (P1)

- Each `ecb-layout-define` form registers a layout; `ecb-buildin-layouts`
  equals the set of all defined names; layout types (`left`, `right`, `top`,
  `left-right`) match `ecb-layout-get-type`.

#### `ecb-compilation.el` (P2)

- `ecb-compilation-buffer-p` for `ecb-compilation-buffer-names`,
  `ecb-compilation-major-modes`, `ecb-compilation-predicates`, both match and
  no-match; `ecb-compilation-get-buffers` ordering;
  `ecb-compilation-registered-buffer-p`.

#### `ecb-navigate.el` (P2)

- `ecb-nav-add-item`, `ecb-nav-goto-previous`, `-next`, boundary messages,
  invalidation when a buffer is killed (`ecb-nav-is-valid`), max history,
  `ecb-nav-position-goto` restores point.

#### `ecb-upgrade.el` (P1 before any option is renamed)

- `ecb-upgradable-option-alist` driven: for every entry, load a custom-file
  fixture with the old name/value, run `ecb-upgrade-options`, assert the new
  option has the converted value and the old one is reported in
  `ecb-upgraded-options`. Run the upgrade twice and assert idempotence.
- `ecb-not-compatible-options` detection for a value of the wrong `:type`.
- `ecb-check-not-compatible-options` renames/warns; `ecb-reset-not-compatible-options`.
- Version comparison helpers (`ecb-package-version-list<`,
  `ecb-package-version-str2list`) across `2.40`, `2.50beta2`, `2.52`, and
  cedet-style versions.
- `ecb-download-*` and web functions: smoke only, network stubbed.

#### `ecb-advice-test.el` → ERT (P1)

- Port each `LOC-n` block of the existing script into an `ert-deftest` that
  asserts the sequence of calls via a recording list instead of `message`.
  The original script was deleted in Step 4. The scenario lives in
  `test/ecb-advice-scenario-test.el`.

#### `ecb-semantic-wrapper.el`, `ecb-semantic.el`, `ecb-cedet-wrapper.el` (P2)

- Each `ecb--semantic-*` wrapper delegates to the right `semantic-*` function
  with the same args (use `cl-letf` to capture). This decides whether the
  wrapper layer can be deleted (TODO item).
- `ecb-cedet-required-version` checks accept the bundled CEDET and reject an
  absurdly old version string.

#### `ecb-speedbar.el` (P2)

- `ecb-speedbar-activate`/`-deactivate` create and remove the speedbar
  buffer, add it to the layout; `ecb-speedbar-update-contents` on a directory
  and a file; `ecb-speedbar-before-activate` restores `speedbar-frame`
  bindings. Advised `speedbar-*` functions behave per docstring.

#### `ecb-eshell.el` (P2)

- `ecb-eshell-recenter`, `ecb-eshell-current-buffer-sync` changes eshell's
  `default-directory` to the selected source's dir without echoing the `cd`;
  `ecb-eshell-fit-window-to-output` resizes within
  `ecb-eshell-enlarge-when-eshell` limits; integration hooks installed and
  removed.

#### `ecb-symboldef.el`, `ecb-analyse.el` (P2)

- `ecb-symboldef-find-definition` for an Elisp function and variable in the
  fixture; `ecb-symboldef-find-functions` dispatch per mode; the temp-buffer
  doc rendering without `eieio-help-mode-augmentation-maybee`.
- `ecb-analyse-buffer-sync` on a known Elisp buffer fills the expected
  buckets (`Context`, `Prefix`, `Completions`, `Local Variables`);
  `ecb-analyse-collapsed-buckets` respected; `ecb-analyse-fontified-buckets`.

#### `ecb-cycle.el`, `ecb-help.el`, `ecb-face.el`, `ecb-tod.el`,
`ecb-mode-line.el`, `ecb-compatibility.el`, `ecb-winman-support.el`,
`ecb-create-layout.el`, `ecb-buffertab.el`,
`ecb-jde.el` (P2/P3)

- `ecb-cycle-through-compilation-buffers` with 0, 1, 3 compile buffers,
  wraps around, respects a hidden compile window.
- `ecb-help`: `ecb-submit-problem-report` builds a buffer containing every
  option group (this is the `user-variable-p` regression test);
  `ecb-show-help` gives a clear error when `info-help/` is absent.
- `ecb-face`: every `ecb-*-face` defcustom has exactly one `:type` and
  resolves through `ecb-face-default`; `ecb-face-default` height/inherit
  arguments.
- `ecb-tod`: cursor file round-trip in a temp `ecb-tip-of-the-day-file`,
  wraparound at end of tips.
- `ecb-mode-line`: `ecb-mode-line-format` output for each ECB buffer with
  `ecb-mode-line-data` variants (`sel-dir`, `sel-source`, a lambda).
- `ecb-compatibility`: `bs-show`, `Electric-pop-up-window`, `one-window-p`
  advice behaviour in the ECB frame and in another frame.
- `ecb-winman-support`: winring/escreen hooks register and deregister;
  behaviour with the packages absent (`featurep` guards).
- `ecb-create-layout`: non-interactive core (`ecb-create-layout-generate-lisp`
  style functions) produce a valid `ecb-layout-define` form from a recorded
  split sequence; `ecb-create-layout-save-layout` writes to a temp
  `ecb-create-layout-file`.
- `ecb-buffertab`: menu construction only.
- `ecb-multiframe.el` was removed in Step 6. It was not a supported
  way to run ECB in a second frame.
- `ecb-jde`: loads without JDE; every entry point errors cleanly when JDE is
  absent.

#### `ecb.el` (P1)

- `ecb-activate` → `ecb-minor-mode` is t, hooks installed (list them and
  assert membership), advices enabled, idle timers registered, `ecb-frame`
  set; `ecb-deactivate` undoes every one of those and restores the saved
  window configuration (`ecb-last-window-config-before-deactivation`).
- Activate twice is a no-op; deactivate twice is a no-op; activate with
  `ecb-source-path` nil falls back sensibly.
- `ecb-activate-hook`, `ecb-before-activate-hook`, `ecb-deactivate-hook`,
  `ecb-before-deactivate-hook` run in order; a hook that signals does not
  leave ECB half-active (`ecb-activate` currently has an `unwind-protect`
  for this — test it).
- `ecb-minor-mode` keymap: every binding in `ecb-common-map` under
  `ecb-key-map` prefix resolves to a bound command.
- Byte-compile sanity: `ecb-byte-compile` compiles every file in
  `ecb_LISP_EL` without `Error` lines (this doubles as the "did every file
  load" test).

#### `ecb-integration-test.el` (P1, slow)

The hand-run sweep made permanent:
1. activate with the fixture project;
2. open a fixture file, assert directories/sources/methods/history contents;
3. switch through every layout;
4. compile, cycle compilation buffers, maximize each ECB window from the
   compile window, undo;
5. toggle windows, compile-window height, expand directory nodes to level 2;
6. run `ecb-submit-problem-report` to a buffer;
7. deactivate; assert the frame has exactly the pre-activation windows and
   no ECB timers or advices remain.

### Coverage goal and sequencing

- Target: every `defun` in the P1 modules has at least one test that calls it
  directly or through a documented entry point; P2 modules have entry-point
  coverage; P3 modules have load + smoke coverage. Measure with
  `testcover.el` or `undercover.el` on the P1 files and record the number in
  CI output (do not gate on it initially).
- Order of writing: helpers → `tree-buffer` → `ecb-util` → `ecb-common-browser`
  (advice) → `ecb.el` activation → integration sweep. That is the minimum set
  needed before step 2. Then `ecb-layout`, `ecb-file-browser`,
  `ecb-method-browser`, `ecb-upgrade`, then the rest in step order.
- Golden outputs (tree lines, window trees) are stored as data under
  `test/golden/` with a `make test-update-golden` target that regenerates
  them; a regenerated diff must be reviewed like code. *(As built: the
  goldens are inline constants in the test files, e.g.
  `ecb-layout-defs-test-goldens`; small enough that a separate directory
  and regeneration target were not worth it.)*
- Tests run on Emacs 29 and 30 from day one (step 1 matrix); anything that
  only passes on one version is a bug or a test bug, not a skip. *(As
  built: 29, 30 and 31. Version-specific bugs are expressed as
  `:expected-result` computed from a runtime probe, never from
  `emacs-version`.)*

### Known constraints

- Batch Emacs has one 80x24 frame and no display. Everything in ECB that was
  exercised during the survey worked under those conditions; tests that
  truly need a window system (`ecb-create-layout` interactive parts, image
  icons, mouse handlers) are limited to their non-interactive cores.
- Nothing may read stdin. The helper macro stubs all prompts; CI runs with
  `</dev/null` so a missed prompt fails fast instead of hanging.
- Tests must never touch `~`: `ecb-source-path`, `custom-file`,
  `ecb-tip-of-the-day-file`, `ecb-create-layout-file`, and
  `user-emacs-directory` are all bound to temp locations by the helpers.

---

## Step 1: CI

**Status: done; first run green on PR #58 (29.4, 30.1 and 31.1: 502 tests,
0 unexpected; 24 expected failures on 29/30, 26 on 31, in both the
byte-compiled and source passes).** `.github/workflows/build.yml` runs on push to `main` and
on pull requests, with a matrix of Emacs 29.4, 30.1 and 31.1 via
`purcell/setup-emacs`. Each job does `make ecb autoloads` (hard byte-compile
errors fail the job; warnings are printed but not fatal until step 5), then
`make test` against the `.elc` files, then `make clean && make test` from
source, then `make test-melpa-install`. That target copies the MELPA recipe
files (`*.el`, `ecb-images`, `ecb2`, `ecb.texi`), installs them with
`package-install-file`, and activates ECB in that Emacs and again in a fresh
one. `scorecard.yml` is unchanged.

Follow-ups once the first run is green:
- If a future Emacs differs, fix the test or add a runtime-probed expected
  failure as was done for Emacs 31; do not skip by version number.
- **Done, non-blocking.** `.github/workflows/build.yml` runs `make lint`
  on Emacs 31.1. That target runs `package-lint`, `checkdoc`, and a
  byte-compile of the shipped libraries, prints every finding, and exits
  0. The log is the baseline. Make the command fail once those counts
  are zero.
- Consider adding `snapshot` to the matrix as a non-blocking job. The Emacs
  31 `all` regression shows that new builtins can break ECB silently, and a
  snapshot job would have caught it months earlier.
- `ecb-advice-test.el` was removed from `ecb_LISP_EL` in `ecb-makedef.mk`
  because its scenario now lives in `test/ecb-advice-scenario-test.el`. The
  file itself was deleted in Step 4.

## Step 2: Fix the known-bug tests, part 1 (user-visible breakages)

Steps 2 and 3 together clear every `:expected-result :failed` marker in the
suite (14 as of Emacs 31.1, after Step 2 items 1 through 6 and 8 through 10); when both are done, `make test` should report
"0 expected failures". They are split only by severity so the worst bugs
ship first.

Everything here either crashes, silently loses data, or disables a core
feature under default settings. One PR per bullet; each flips the named
test(s). Suggested order is by how many users hit it.

1. **`other-window` broken on Emacs 31 with `ecb-other-window-behavior`
   `all`** (`ecb-layout.el`, `ecb-get-other-window`). **Done.** The code
   checked `(functionp behavior)` before its `cl-case`, and Emacs 31
   defines a builtin `all`; the known symbols are now matched first and
   only then does it fall back to `functionp`. Audit of other
   symbol-valued options: `ecb-windows-hidden-all-value` is compared with
   `equal`, nothing else dispatches on `functionp`.
   Test: `ecb-other-window-cycles-through-edit-and-ecb-windows`.
2. **Methods buffer empty for grouped imenu** (`ecb-speedbar.el`,
   `ecb-get-tags-for-non-semantic-files`). **Done.** `cl-return` sat inside
   a plain `dolist`; the loop is now `cl-dolist`, which gives it a block.
   Affects every non-semantic mode whose imenu produces groups (Ruby,
   Makefile, shell, elisp without semantic).
   Tests: `ecb-window-sync-non-semantic-buffer-with-imenu-groups`,
   `ecb-get-tags-for-non-semantic-files-with-grouped-imenu`.
3. **Maximize from the compile window crashes** (`ecb-util.el`,
   `ecb-window-select`). **Done.** The compile branches of
   `ecb-undo-maximize-ecb-buffer`, `ecb-maximize-ecb-buffer`, and
   `ecb-maximize-ecb-buffer-new` already share `ecb-window-select` and pass
   it the window object `ecb-compile-window`. That function now selects a
   live window on `ecb-frame` and still accepts a buffer or buffer name.
   Tests: `ecb-window-select-with-window-object`,
   `ecb-maximize-with-compile-window-from-compile-window`.
4. **Speedbar layouts fail on Emacs 31** (`ecb-speedbar.el`,
   `ecb-speedbar-activate`). **Done.** `speedbar-disable-update` calls
   `speedbar-set-timer`, which since Emacs 31 must run inside
   `speedbar-buffer`; the buffer is now created first.
   Test: `ecb-layout-defs-speedbar-layout-draws`.
5. **`ecb-compilation-predicates` never work** (`ecb-compilation.el`,
   `ecb-compilation-buffer-p`). **Done.** The predicate branch was a
   `dolist` with no result form, so it always returned nil, and a lambda
   entry errored on `fboundp`. It is now `cl-some`, and an entry is called
   only when `functionp`. Tests:
   `ecb-compilation-buffer-p-by-predicate-symbol`,
   `ecb-compilation-buffer-p-accepts-lambda-predicates`.
6. **Navigation history loses its tail** (`ecb-navigate.el`,
   `ecb-nav-remove-node`). **Done.** `ecb-set-next` already links the
   predecessor to the successor. The following `ecb-set-previous` read the
   removed node's cleared previous slot and unlinked the tail. A middle
   node is now removed with `ecb-set-next` alone.
   Test: `ecb-nav-remove-middle-node-keeps-tail`.
7. **`ecb-submit-problem-report`** (`ecb-help.el`). **Done.** The
   SourceForge list is gone. The command shows the report, then files it
   as a GitHub issue on `ecb-org/ecb` with `gh` when that command is
   installed. Otherwise it says `gh` is missing, opens a new issue in the
   browser, and fills in the title. The report body is copied to the kill
   ring because it does not fit in the URL. `user-variable-p` is now
   `custom-variable-p`. Tests:
   `ecb-help-problem-report-list-all-variables`,
   `ecb-submit-problem-report-files-with-gh-when-installed`,
   `ecb-submit-problem-report-opens-browser-without-gh`.
8. **Compile window removed at startup** when
   `ecb-split-edit-window-after-start` is `nil`, `vertical`, or
   `horizontal` (`ecb.el`). **Done.** After drawing the layout the
   activation called `delete-other-windows` in the single edit window, and
   that advice hides the compile window. `nil` now leaves the drawn layout
   alone. `vertical` and `horizontal` only split the edit window.
   Test: `ecb-compile-window-survives-split-edit-window-after-start`.
9. **Hook leaks across deactivation** (`ecb.el`, `ecb-find-file-hook`).
   **Done.** `ecb-find-file-hook` pushes `ecb-apply-default-tag-filter`
   onto `post-command-hook`, and that function removes itself only after
   it runs. `ecb-deactivate-internal` now removes it too, so a file visit
   followed by deactivation before the next command does not leave the
   hook behind. Test:
   `ecb-int-deactivate-removes-default-tag-filter-hook`.
10. **`ecb-autogen.el` clobbers `find-file-hook`** at load time. **Done.**
    In batch mode the file set `find-file-hook` to nil, which threw away
    every function already on the hook. That `set` is gone. The other
    batch conveniences in the same form remain.
    Test: `ecb-autogen-does-not-install-find-file-hook`.

## Step 3: Fix the known-bug tests, part 2 (remaining ledger)

Each is a few lines and has a test; batch into two or three PRs by file.
Finishing this step closes the ledger from Step 0.

- `ecb-util.el`: **Done.** `ecb-some` now uses `cl-some` for a vector or
  more than one sequence (`ecb-some-with-multiple-sequences`).
  `ecb-merge-face` again merges the face with
  `add-face-text-property` (`ecb-merge-face-into-text-adds-face`).
- `ecb-common-browser.el`: **Done.** `ecb-add-to-advice-set` checks the
  class before pushing the entry, and the error prints the class value
  (`ecb-add-to-advice-set-rejects-illegal-class-without-mutating`).
  `ecb-enable-ecb-advice2` no longer prints "Advice enable" on every call
  (`ecb-enable-ecb-advice2-does-not-spam-messages`).
- `ecb-file-browser.el`: **Done.** `ecb-cache-directory-contents-not`
  matches regexp strings, and still accepts an old cons
  (`ecb-cache-directory-contents-not-accepts-regexp-list`). Unsorted
  history uses `buffer-list` as-is, which is already most-recent-first
  (`ecb-history-unsorted-is-most-recent-first`).
- `ecb-layout.el`: **Done.** A left-right layout ignores the
  single-buffer creator, so `ecb-maximize-ecb-buffer` no longer records a
  maximized buffer the screen does not show
  (`ecb-layout-defs-maximize-state-consistent-in-left-right-layouts`).
- `ecb-navigate.el`: **Done.** `ecb-nav-to-string` prints the sentinel's
  string position instead of calling `int-to-string` on it
  (`ecb-nav-dump-history-lists-items`). `ecb-nav-jump-to-tag` records the
  tag through `ecb-nav-tag-history-item-new` instead of the removed `:tag`
  initarg (`ecb-nav-jump-to-tag-records-tag-fields`).
- `ecb-upgrade.el`: **Done.** `ecb-upgrade-layout-nr2name` maps 20 to
  "left-dir-plus-speedbar". The old name "speedbar1" is not a layout
  (`ecb-upgrade-layout-nr-20-maps-to-missing-layout`).
- `ecb-symboldef.el`: **Done.** `ecb-symboldef-get-doc-for-vsymbol`
  redirects `help-buffer` with `cl-letf`, so `describe-variable` writes
  into the temp buffer (`ecb-symboldef-get-doc-for-vsymbol`).
- `ecb-semantic-wrapper.el`: **Done.** The superclass entry maps to
  `semantic-tag-type-superclasses`, so `ecb--semantic-tag-type-superclasses`
  aliases that function
  (`ecb-semantic-wrapper-alist-has-no-stale-entries`).
- `ecb-buffertab.el`: **Done.** `ecb-buffertab-make-menu` passes APPEND
  to `add-to-list`, so the menu stays a keymap
  (`ecb-buffertab-make-menu-is-a-valid-keymap`). `ecb-buffertab-map` is a
  keymap variable rather than a user option
  (`ecb-buffertab-map-is-a-keymap-variable`).
- `ecb-multiframe.el`: **Removed** in Step 6. The setup function was
  fixed to take a frame, then the file was deleted because loading it
  replaced `ecb-deactivate-internal` for every frame.
- `ecb-face.el`: **Done.** `ecb-sources-general-face` has one `:type`,
  the same radio as the other general-face options
  (`ecb-sources-general-face-has-one-customize-type`).
- `ecb-help.el`: **Done.** `ecb-problem-report-list-all-variables` builds
  the semantic, speedbar, and internal variable lists with `list`, so
  `sort` does not mutate a shared constant
  (`ecb-help-problem-report-list-survives-a-second-call`).
- `ecb-method-browser.el`: **Done.** `ecb-non-semantic-parsing-function`
  documents a function symbol and its customize type is `symbol`, matching
  the `fboundp` check in `speedbar-fetch-dynamic-tags`
  (`ecb-non-semantic-parsing-function-type-is-a-symbol`).

## Step 4: Finish the advice migration (bulk of the work; one PR per file)

- Tidy `ecb-enable-ecb-advice2` / `ecb-add-to-advice-set`: **Done.**
  The class is checked before the set changes, the error prints the class
  value, and enabling does not print "Advice enable" (Step 3).
  Registration no longer reports a `calling` debug event
  (`ecb-add-to-advice-set-does-not-report-a-call`). Nothing reports
  `calling` automatically; `ecb-advices-debug-error` still logs it when a
  caller asks.
- Convert the remaining ~70 `defadvice` forms to named functions plus
  `ecb-add-to-advice-set`, in this order: `ecb-compatibility.el` (**Done.**
  Each advised command is a named function. `ecb-with-ecb-advice` enables
  an `ecb-add-to-advice-set` entry, which `one-window-p` needs. Gate:
  `test/ecb-compatibility-test.el`.),
  `ecb-speedbar.el` (**Done.** The five speedbar and dframe advices are
  named functions. Gate: the speedbar-advice tests in
  `test/ecb-misc-modules-test.el`.),
  `ecb-winman-support.el` (**Done.** The escreen, winring, and winner
  advices are named functions. Gate: the winman tests in
  `test/ecb-misc-modules-test.el`.),
  `ecb-eshell.el` (**Done.** The `eshell` around advice is a named
  function. Gate: the eshell-advice tests in `test/ecb-misc-modules-test.el`.),
  `ecb-create-layout.el` (**Done.** The two `delete-frame` advices are
  named functions, enabled only while a layout is being created. Gate:
  the create-layout delete-frame tests in `test/ecb-misc-modules-test.el`.),
  `ecb-file-browser.el` (**Done.** The ClearCase and `vc-checkin`
  advices are named functions on `ecb-vc-advices`. Gate: the VC-advice
  tests in `test/ecb-file-browser-test.el`.),
  `ecb-method-browser.el` (**Done.** The `make-indirect-buffer` advice
  is a named function on `ecb-methods-browser-advices`. Gate: the
  indirect-buffer advice tests in `test/ecb-method-browser-test.el`.),
  then `ecb-layout.el` last (**Done.** The 29 layout advices are named
  functions. `get-largest-window`, `get-lru-window`, and
  `current-window-configuration` are `:around` so they can still change
  an argument or read the return value. `walk-windows` stays on
  `ecb-always-disabled-advices`. Gate: the layout-advice tests in
  `test/ecb-layout-test.el`.).
- `ecb-with-original-adviced-function-set` and `ecb-with-ecb-advice`
  accept only `ecb-add-to-advice-set` entries. **Done.** `defecb-advice`
  and the `ad-enable-advice` branch of `ecb-enable-ecb-advice` are gone.
  A bare class symbol is an error
  (`ecb-enable-ecb-advice-rejects-a-bare-class`). The scenario test's
  advices are named functions and the event order is unchanged. Gate:
  `test/ecb-common-browser-test.el` and `test/ecb-advice-scenario-test.el`.
  The original `ecb-advice-test.el` is deleted.
- The suite gives this step real coverage: `ecb-test-advised-p` checks after
  every activation/deactivation, the advice-set registry tests, and the
  integration test that activates three times and asserts no advices or
  hooks remain. Run `make test-file FILE=common-browser` after each file.

## Step 5: Lexical binding and dead code

A MELPA install native-compiles the loaded files and prints two kinds of
warning. `Warning (files): Missing lexical-binding cookie` is the cookie
below. `Warning (native-compiler): the function ... is not known to be
defined` is the same "not known to be defined" set the byte-compiler reports
at end of data. Fixing these clears both compilers. The cookie warning for
`~/.emacs` is the user's init file, not ECB.

- Add `lexical-binding: t` to the remaining files, fixing
  free-variable warnings as they surface. `ecb-analyse.el` is done: its
  `cl-defmethod` forms need the cookie, and the compile now only reports
  the pre-existing `ecb--semantic-tag` unknown-type warnings.
  `silentcomp.el` is done: the cookie adds no free-variable warnings.
  `ecb-util.el` is done: `ecb-version` and `ecb-frame` are declared, and the
  compile now only reports the pre-existing docstring-quote warnings, the
  `ecb-string=` defsubst order warning, and `ecb-compare-strings` not known
  to be defined.
  `tree-buffer.el` is done: the indent constants are defined before the spec
  builder reads them, and the highlight argument of `tree-buffer-insert-text`
  no longer shadows the Emacs option `mouse-highlight`. The compile now only
  reports the pre-existing docstring warnings.
  `ecb-mode-line.el` is done: `ecb-path-selected-directory`,
  `ecb-path-selected-source`, and `ecb-frame` are declared. The compile now
  only reports the pre-existing docstring-quote warnings and the
  not-known-to-be-defined warnings for `ecb-get-current-visible-ecb-buffers`
  and `ecb-path-selected-source`.
  The eight files a MELPA load compiles are done together: `ecb-face.el`,
  `ecb-layout.el`, `ecb-compilation.el`, `ecb-create-layout.el`,
  `ecb-method-browser.el`, `ecb-speedbar.el`, `ecb-semantic.el`, and
  `ecb-semantic-wrapper.el`. Free variables are declared, and arguments the
  cookie marks unused are ignored. The compile still reports the pre-existing
  docstring warnings, unknown types, and not-known-to-be-defined warnings
  that belong to the `declare-function` pass.
  The fourteen files that warn only when loaded are done together:
  `ecb-autogen.el`, `ecb-buffertab.el`, `ecb-cycle.el`, `ecb-eshell.el`,
  `ecb-examples.el`, `ecb-file-browser.el`, `ecb-help.el`, `ecb-jde.el`,
  `ecb-layout-defs.el`, `ecb-multiframe.el`, `ecb-symboldef.el`,
  `ecb-tod.el`, `ecb-upgrade.el`, and `ecb-winman-support.el`. Free
  variables are declared, including the options a `let` must still bind
  dynamically. Arguments the cookie marks unused are ignored. `ecb-buffertab`
  appends menu entries with `nconc` because `add-to-list` cannot modify a
  lexical variable. The compile still reports the pre-existing docstring
  warnings, the `ecb-eshell-save-buffer-history` macro-order warning, and
  the not-known-to-be-defined warnings that belong to the `declare-function`
  pass. The old `html/` site, which had no cookie, is deleted in Step 6.
- Remove dead guarded branches for functions that no longer exist in Emacs.
  **Done.** The calls and the compiler stubs are gone:
  `eieio-help-mode-augmentation-maybee`, `find-tag-internal`,
  `vc-load-vc-hooks`, `tramp-file-name-path` (the local name is
  `tramp-file-name-localname`), `set-face-parent` and the unused
  `make-face`, `make-face-bold`, and `set-face-foreground` declarations
  in `ecb-face.el`, XEmacs `modeline-map` and `vertical-divider-map`
  (and the unread saved copies in `ecb-create-layout.el`),
  `function-at-point`, the image-click branch of
  `ecb-advice-dframe-mouse-set-point`, and `efs-ftp-path`. `eshell-bol`
  is `beginning-of-line`. `view-mode-disable` is `(view-mode -1)`.
  `ecb-custom-file` reads the variable `custom-file`. `ecb-function-at-point`
  and the Tramp and ange-ftp paths stay.
- Drop `silentcomp`. **Done.** Every `silentcomp-defun` is gone, so the
  byte compiler reports calls that live in another file or an optional
  package. Each `silentcomp-defvar` is a bare `defvar`, so a `let` of that
  name stays dynamic. `silentcomp-provide` is `provide`. `silentcomp.el`
  is deleted. The `declare-function` list below is what silences the
  reports for calls that stay.
- Calls that stay get `declare-function`, because the callee is real and
  lives in another file or an optional package. **Done.** Both compiles
  no longer report "not known to be defined" for the root libraries.
  The declarations are the calls those compiles reported: Tramp,
  ange-ftp, eshell, JDEE, and winring, plus `ecb-activate`,
  `ecb-deactivate`, `ecb-deactivate-internal`,
  `ecb-customize-save-variable`, `ecb-jde-gen-class-buffer`,
  `ecb-remote-path`, `ecb-host-accessible-p`,
  `ecb-show-sources-in-directories-buffer-p`, and
  `ecb-set-symboldef-buffer`. `ecb-ad-with-originals` is a macro in
  `ecb-compatibility.el`, which requires `ecb-layout.el`, so that file
  cannot require the macro without looping. `make ecb` loads the macro
  before compiling and the call expands. `ecb-compare-strings` is
  declared before `ecb-string=`. Names on the old list that neither
  compile reports are already known because their file is loaded.
- `ecb-compilation.el` loads `ecb-common-browser.el` before using
  `defecb-autocontrol/sync-function`. **Done** (pull request #101).
- Register `ecb--semantic-tag` with `cl-deftype` (or use `semantic-tag`
  directly) to remove the unknown-type warnings in `ecb-analyse.el` and
  `ecb-method-browser.el`. **Done.** The type uses `semantic-tag-p`.
  The speedbar list shapes in `ecb-speedbar.el` had the same warning;
  they are registered with Speedbar's own predicates. Both compiles
  no longer report an unknown type.
- Docstrings the byte compiler warns about. **Done** for the root
  libraries. A naked `'symbol` is now `` `symbol' ``, and a naked `'(`
  is `\='(`. Lines wider than 80 columns in those docstrings are
  wrapped.
- Flip CI to treat byte-compiler and native-compiler warnings as errors.
  `test/ecb-compile-warnings-test.el` already runs both compiles:
  `ecb-byte-compile` of the root libraries (`make ecb`), and
  `byte-recompile-directory` of the root `*.el' files. `ecb2/' is
  removed. `ecb-compiles-run` must pass. `ecb-compiles-report-no-warnings`
  fails on any error or warning, and its expected-failure marker is
  removed.

## Step 6: Repo hygiene

- Delete `make.bat` (hardcoded to Emacs 22.3 and self-described as unusable),
  `ecb2/` (unfinished `jn-*` rewrite), and the obsolete `html/` site;
  update `TODO`. `TODO.org` is not in the tree. `ecb-advice-test.el` was
  deleted in Step 4. **Done.**
- `ecb-multiframe.el` is removed. It was an unfinished 2003 experiment.
  `ecb.el` did not load it. A manual `require` replaced
  `ecb-deactivate-internal` for the whole session with a version that
  only cleared `ecb-minor-mode`. ECB reads buffer-name variables, not
  the frame parameters that file stored.
- `ecb-show-help`: point the user at `make online-help` instead of a bare
  "does not exist" error. **Done.**
- `ecb-expand-directory-nodes`: warn (or require confirmation) when the root
  is `~` or `/`; it ran for over two minutes on a home directory.
  **Done.** Expanding either of those asks first. A batch Emacs skips
  the walk instead of asking.

---

## Step 7: MELPA compliance

ECB is on MELPA today only because a maintainer added a recipe for it
(`recipes/ecb`, `:fetcher github :repo "ecb-org/ecb"`,
`:files ("*.el" "ecb-images" "ecb2" "ecb.texi")`). It would not pass the
current submission checklist in `CONTRIBUTING.org`, and the recipe itself
still names the `ecb2/` directory this tree no longer contains. This step
makes ECB pass every item
as if it were a new submission, so the listing rests on merit and MELPA
stable gets a real release.

Checked against the repo on 2026-11-27; status of each MELPA requirement:

| Requirement | Status | Fix |
|---|---|---|
| GPL-compatible license, `COPYING`/`LICENSE` detectable by `licensee` | **Done.** `COPYING` is the verbatim GPLv2 text. The program notice that used to precede it is in `README`. Headers stay "version 2, or any later version" | Keep GPLv2. A move to GPLv3 would mean editing every file header |
| License boilerplate above `;;; Commentary` in every file | Present in the 33 shipped files | Verify in the lint job (`package-lint` checks it) |
| `package.el` metadata in the main file | **Done.** `ecb.el` has `Version: 2.53`, `Package-Requires: ((emacs "29.1"))`, `URL: https://github.com/ecb-org/ecb`, and `Maintainer: Ryan Ware`. The original authors stay. `ecb-buffertab.el` has no `Version` header. The runtime `ecb-version` stays `2.52` until the release tag, so existing users are not sent through the options upgrade | Leave `ecb-version` at `2.52` until `v2.53` is tagged |
| `-*- lexical-binding: t -*-` in every file | 3 of 33 shipped files; `ecb.el` explicitly says `lexical-binding: nil` | Step 5 |
| Byte-compiles cleanly | 0 errors, 116 warnings | Step 5; then flip the lint job to blocking |
| `package-lint` clean | The non-blocking `make lint` job logs the findings. The summary is `A code browser` and every shipped file has a finder keyword. `tree-buffer.el` documents itself as an internal library, so the `tree-buffer-' and `tree-node-' prefix warnings stay on purpose. What remains besides that prefix is `/` in names and a closing parenthesis on its own line | Leave the slash names and the parenthesis layout |
| `checkdoc` clean | Real parameters now appear in their docstrings in the uppercase form `checkdoc` wants. Generated advice arguments `orig-fun`, `ecb-layout-advice-orig`, and `ecb-layout-advice-args` stay unnamed. What remains is prose: two spaces after a period, first-line sentences, and missing internal docstrings | Leave the two-space rule and the internal docstrings |
| Faces must not `:inherit` and also override attributes | **Done.** `ecb-face-default` emits `:inherit` alone, or the explicit attributes with no `:inherit`. A height of 1 plus an inherit face stays a pure inherit. A color, weight, slant, or reverse-video drops the inherit and keeps that attribute | Call sites still pass both arguments. The macro chooses one side |
| Prefer `#'` for function references | **Done** for hook functions, `mapcar`/`mapconcat`, and the autocontrol functions those hooks run. Face names, customize values, and the semantic name table stay quoted. `ediff-cleanup-mess` and `jde-normalize-path` stay quoted because `#'` warns that those optional functions are not defined | Keymap commands stay quoted. They are data for `define-key` |
| No README/ChangeLog in the package | Recipe already excludes them | Keep; `ecb.texi` is fine (info files are the allowed exception) |
| Recipe `:files` minimal | The published recipe still names `ecb2/`, which this tree no longer contains, and it would pick up `ecb-examples.el`. `ecb-advice-test.el` was removed in Step 4 | Open a MELPA PR updating the recipe to `("*.el" "ecb-images" "ecb.texi")` minus examples, and confirm the texi still builds to info in the sandbox |
| Tagged release for MELPA stable (`version-to-list`-compatible tag) | `v2.52` exists; nothing since | Tag `v2.53` when Steps 2-3 are merged (bug-fix release), then follow with tags per step |
| Official repository, active maintainer, 1 month public history | Satisfied; recipe should point at the canonical repo, not a fork | Confirm the `:repo` in the recipe is the repo you consider canonical; fix in the same recipe PR if not |
| AI policy: human first reviewer, `Assisted-by:` lines | `test/` files have the line; no shipped file has AI-generated code yet | Enforced per PR (see the policy note at the top). MELPA's stance on AI-generated *packages* is under review; disclosure and first-reviewer-is-human apply to every AI-assisted change, whatever its size |
| Build and install via `package-build` | Not tested | Run `make recipes/ecb` and `make sandbox INSTALL=ecb` from a MELPA checkout before the recipe PR; add it to the release checklist |

Order of work: the metadata and `COPYING` items are done. `make lint`
records the `package-lint`, `checkdoc`, and byte-compile baseline
without failing the build. The bulk of Step 5 (lexical binding and
warnings) is done for the root libraries. The recipe PR to MELPA goes
last, after Step 6 has removed `ecb2/`.

Exit criterion: the MELPA PR template checklist can be ticked honestly,
`package-lint` and `checkdoc` report nothing on the shipped files, the
byte-compile is warning-free, and `make sandbox INSTALL=ecb` installs and
activates ECB from a locally built package.

## Step 8: Validate open bug reports

GitHub issues that predate the suite. None of them has a ledger test, so
none of them is scheduled in Steps 2 or 3. For each issue, write a
test that reproduces the report on Emacs 29, 30 and 31, and fix it in
that same PR. One issue per PR. Do not fix a report that has no test.
If the test already passes, the report is already fixed; keep the test
and close the issue. Comment on the issue when closing it, not when
the pull request is opened. Say what changed or what the check found.
If the issue was opened more than a year earlier, apologize in that
comment for taking so long.

1. **Activation with a numeric bookmark** (#53). With the bookmark list
   open on a bookmark whose name is a number, `ecb-activate` signals
   `args-out-of-range`.
2. **Incremental search in a terminal** (#34). **Done.** A terminal
   Backspace sends character 127. The search command treats that
   character like `backspace` and `delete`, and the keymap binds `DEL`
   along with `[delete]` and `[backspace]`.
   `tree-buffer-terminal-del-removes-last-search-char`.
3. **`delete-window` recurses** (#33). **Closed.** On Emacs 31.1,
   `C-x 0` on a window ECB did not create removes that window and
   leaves the layout intact. The 2017 stack overflow does not
   reproduce. The issue is closed as no longer relevant, with a
   request to reopen it on Emacs 29.1 or later.
4. **`find-file` completions in an ECB window** (#31). **Closed.**
   On Emacs 31.1, showing `*Completions*` the way `find-file` does
   now leaves the methods window on its own buffer. Hiding
   `*Completions*` does not signal `switch-to-prev-buffer`. The
   issue is closed as no longer relevant.
5. **Focus stolen after leaving the frame** (#22). **Done.**
   `ecb-repair-only-ecb-window-layout` runs on a half-second idle
   timer and redraws only when the selected frame is the ECB frame.
   Redrawing selects the edit window, which would otherwise select
   the ECB frame. `ecb-repair-layout-does-not-steal-another-frame`.
6. **Goto commands rescan a project that is not open** (#19). **Done.**
   That message is EDE's `ede-rescan-toplevel`, bound to `C-c . g`.
   Loading EDE put its map ahead of ECB, so `C-c . gs`, `gm`, `gd`,
   and `gh` never ran. `ecb-prefer-minor-mode-map` puts ECB's map
   first again. `ecb-goto-prefix-wins-over-ede`.
7. **Eshell sync on a remote path** (#14). **Done.**
   `ecb-eshell-buffer-sync` does not `cd` when either directory is
   remote, so a TRAMP path does not open a connection. A local
   directory change still syncs. `ecb-eshell-sync-skips-a-remote-directory`.
8. **Compile window stays enlarged** (#13). **Done.** With
   `after-selection` or `both`, leaving the compile window for an
   edit window shrinks it even when `display-buffer' suppressed the
   selection handler. `ecb-compile-window-shrinks-when-leaving-for-edit-window`.
9. **Minibuffer completion after activation** (#10). **Done.**
   Completion help was displayed in the minibuffer window, so the
   candidate was never inserted. It is shown in the edit window
   instead. `ecb-minibuffer-completion-inserts-the-candidate`.
10. **Read-only prompt for a new file** (#9). **Closed.** On Emacs
    31.1, visiting a new file in a directory that does not exist leaves
    the buffer writable, with or without ECB. Emacs prints "Use M-x
    make-directory RET RET to create the directory and its parents".
    The old read-only prompt is not in Emacs 29.4, 30.1, or 31.1. The
    issue is closed as no longer relevant, with a request to reopen it
    on Emacs 29.1 or later.

## Step 9: Remaining open issues

Step 8 is done. These are the issues still open, in this order: bug
reports, then requests that also describe bugs, then questions, feature
requests, and cleanup. A bug report gets a reproducing test and the
fix in the same pull request, under the same rule as Step 8. A request
ends with a reply: the existing mechanism and where it is documented, a
new plan step if we choose to build it, or a decline. Comment on an
issue when closing it. If it was opened more than a year earlier,
apologize in that comment.

### Bug reports

1. **`pop-up-frames`** (#8). **Closed.** On Emacs 31.1,
   `switch-to-buffer-other-window` after activation stays on the same
   frame, with or without ECB. `ns-pop-up-frames` does not affect that
   command. When `pop-up-frames` is non-nil, ECB requests a new frame
   unless `ecb-ignore-pop-up-frames` suppresses it for a compile
   window. The issue is closed as no longer relevant, with a request
   to reopen it on Emacs 29.1 or later.
2. **`ecb-activate-hook` replaced outside Customize** (#21).
   **Closed.** The `add-hook` in `ecb-eshell.el` that overwrote a
   customized hook is commented out. On Emacs 31.1 a hook set with
   `custom-set-variables` before ECB loads is unchanged after load
   and runs at activation. The issue is closed as no longer relevant,
   with a request to reopen it on Emacs 29.1 or later.
3. **Info-help directory missing** (#30). **Done.** README section 8
   and the same section of `ecb.texi` say `make online-help` builds
   `info-help` from `ecb.texi`. `ecb-show-help` reads that file.
   `make install-help` stays optional. The generated Info files stay
   gitignored. `ecb-help-docs-say-info-manual-is-built`.
4. **Obsolete `ad-with-originals` warning** (#41). Startup warned that
   `ad-with-originals` is obsolete as of Emacs 27.1. Call sites now use
   `ecb-ad-with-originals`, which still calls `ad-get-orig-definition`.
   Confirm whether Emacs 29, 30, and 31 still warn at activation, and
   remove the obsolete call if they do.

### Requests that also describe bugs

5. **ECB in another frame** (#27). The request is an ECB frame that
   stays attached to the edit frame, the way speedbar can. The same
   report says opening neotree or speedbar erases the edit window, and
   that the minibuffer in an ECB window either deletes the edit window
   or stays open. Reproduce those two failures first. Answer the
   separate-frame request after that.
6. **Helm in the compile window** (#35). Adding `"*helm\\.*"` to
   `ecb-compilation-buffer-names` has no effect. The reporter wants a
   `helm-display-function` that uses the compile window. Step 2 item 5
   fixes `ecb-compilation-predicates`, which is a different option. Find
   out which option actually selects the window, and either fix the match
   or document the function to use.

### Questions, feature requests, and cleanup

7. **Magit** (#4). No integration exists. Decide whether Magit status and
   diff buffers should be treated as compile buffers, edit buffers, or
   left alone.
8. **Exuberant Ctags** (#36). The question is how to make
   `ecb-non-semantic-parsing-function` consume ctags output. Step 3 only
   corrects that option's docstring (it says the value is a function; the
   code requires a symbol). Answer the issue once that docstring matches
   the code, or document a ctags function if one is supported.
9. **C++17 parsing** (#39). `override` and raw-string literals are not
   handled. Decide whether ECB will track newer C++ in its semantic grammar
   or tell users to rely on imenu or an external parser.
10. **MELPA checklist** (#48). This is the unfinished part of Step 7.
    The license, metadata, lexical-binding cookies, and a warning-free
    byte-compile are merged. Still open: the published recipe names
    `ecb2/` and would package `ecb-examples.el`, `v2.53` is not tagged,
    `make sandbox INSTALL=ecb` has not been run, and the leftover
    `package-lint` and `checkdoc` findings in Step 7 stay.
11. **TODO comments** (#106). **Done.** The three finished notes
    named in the issue are removed: the error-object variable exists,
    and the history constructors already use keyword arguments. Klaus
    Berndl's notes that still name work stay.
    `ecb-finished-leo-todo-comments-are-gone`.
12. **XEmacs comments** (#107). XEmacs comments remain in the Lisp files
    and `ecb.texi`. Dead XEmacs code was removed in Step 5, including
    the mode-line maps and the image-click branch. Remove a comment that
    only describes XEmacs behavior Emacs 29 no longer has. Leave a
    comment that still explains a branch the code takes.

## Sizing

- Steps 0-1: done.
- Step 2: ten small PRs; each fix is under 20 lines, the work is in reading
  the surrounding code. Items 1 and 2 first since they affect default
  configurations on current Emacs.
- Step 3: two or three PRs batched by file, an evening.
- Step 4: several PRs over a few weeks.
- Steps 5-6: incremental, can trail behind.
- Step 7: the metadata/COPYING PR is an evening; the rest is gated on
  Step 5. The MELPA recipe PR itself is small but expect a review cycle of
  a week or more.
- Step 8: done. Ten reports. The ones that still failed were fixed.
  The ones that did not reproduce were closed.
- Step 9: twelve open issues. Bug reports first, one pull request each.
  Requests end in a reply. No code for a request unless the reply turns
  into a new step.
