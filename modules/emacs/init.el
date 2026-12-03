;;; init.el --- Emacs configuration -*- lexical-binding: t; -*-
;;
;;; Commentary:
;;
;; Directly edited configuration file (dotfiles/emacs/init.el).
;; Managed by Home Manager via an out-of-store symlink — edits take
;; effect on restart, no `home-manager switch` needed.
;;
;;; Code:

;; Emacs configuration prelude
;; Basic settings and UI customizations - packages managed by Home Manager

;; Basic UI Customizations
;; enable y/n answers
(fset 'yes-or-no-p 'y-or-n-p)

;; delete the selection with a keypress
(delete-selection-mode t)

;; the blinking cursor is nothing, but an annoyance
(blink-cursor-mode -1)

;; Turn off UI elements
(when (fboundp 'tool-bar-mode)
  (tool-bar-mode -1))      ; Disable toolbar
(menu-bar-mode -1)         ; Disable menubar
(scroll-bar-mode -1)       ; Disable scrollbars

;; mode line settings
(line-number-mode t)
(column-number-mode t)
(size-indication-mode t)

;; highlight the current line
(global-hl-line-mode +1)

;; revert buffers automatically when underlying files are changed externally
(global-auto-revert-mode t)
(global-whitespace-mode +1)

(savehist-mode +1)
(recentf-mode +1)
(save-place-mode +1)

;; disable startup screen and messages
(setq inhibit-startup-message t) ; Disable startup message
(setq inhibit-startup-screen t)  ; Disable startup screen
(setq initial-scratch-message nil) ; Clear scratch buffer message
(global-display-line-numbers-mode 1) ; Enable line numbers globally

;; Indentation settings
(setq-default indent-tabs-mode nil) ; Use spaces instead of tabs
(setq-default tab-width 4)         ; Set tab width to 4 spaces

;; Font settings
(set-face-attribute 'default nil
  :family "Fira Code"
  :height 150) ; height is in 1/10pt, so 150 = 15pt

;; Ensure the font is applied to all frames
(add-to-list 'default-frame-alist '(font . "Fira Code-15"))

;; Breathing room for org-modern (and everything else)
(setq-default line-spacing 0.15)

(defconst doom-system
  (pcase system-type
    ('darwin                           '(macos bsd))
    ((or 'cygwin 'windows-nt 'ms-dos)  '(windows))
    ((or 'gnu 'gnu/linux)              '(linux))
    ((or 'gnu/kfreebsd 'berkeley-unix) '(linux bsd))
    ('android                          '(android)))
  "A list of symbols denoting available features in the active Doom profile.")

;; Convenience aliases for internal use only (may be removed later).
(defconst doom--system-windows-p (eq 'windows (car doom-system)))
(defconst doom--system-macos-p   (eq 'macos   (car doom-system)))
(defconst doom--system-linux-p   (eq 'linux   (car doom-system)))

;; set modifier for macosx/windows
(cond
  (doom--system-macos-p
    ;; mac-* variables are used by the special emacs-mac build of Emacs by
    ;; Yamamoto Mitsuharu, while other builds use ns-*.
    (setq mac-command-modifier      'super
      ns-command-modifier       'super
      mac-option-modifier       'meta
      ns-option-modifier        'meta
      ;; Free up the right option for character composition
      mac-right-option-modifier 'none
      ns-right-option-modifier  'none))
  (doom--system-windows-p
    (setq w32-lwindow-modifier 'super

      w32-rwindow-modifier 'super)))

;; User settings
(setq user-full-name "Pirackr"
  user-mail-address "pirackr@gmail.com")

;; Load Home Manager-generated per-user settings.
(load (expand-file-name "hm-settings.el" user-emacs-directory) t t)

;; Always load newest byte code
(setq load-prefer-newer t)

;; reduce the frequency of garbage collection by making it happen on
;; each 50MB of allocated data (the default is on every 0.76MB)
(setq gc-cons-threshold 50000000)

;; warn when opening files bigger than 100MB
(setq large-file-warning-threshold 100000000)

(defconst pirackr-savefile-dir (expand-file-name "savefile" user-emacs-directory))

;; create the savefile dir if it doesn't exist
(unless (file-exists-p pirackr-savefile-dir)
  (make-directory pirackr-savefile-dir))

;; disable the annoying bell ring
(setq ring-bell-function 'ignore)

;; nice scrolling
(setq scroll-margin 0
  scroll-conservatively 100000
  scroll-preserve-screen-position 1)

;; more useful frame title, that show either a file or a
;; buffer name (if the buffer isn't visiting a file)
(setq frame-title-format
  '((:eval (if (buffer-file-name)
             (abbreviate-file-name (buffer-file-name))
             "%b"))))

;; Newline at end of file
(setq require-final-newline t)

;; store all backup and autosave files in the tmp dir
(setq backup-directory-alist
  `((".*" . ,temporary-file-directory)))
(setq auto-save-file-name-transforms
  `((".*" ,temporary-file-directory t)))

;; smart tab behavior - indent or complete
(setq tab-always-indent 'complete)

;; Encoding settings
(prefer-coding-system 'utf-8)
(set-default-coding-systems 'utf-8)
(set-terminal-coding-system 'utf-8)
(set-keyboard-coding-system 'utf-8)
(setq default-buffer-file-coding-system 'utf-8)

;; Whitespace settings
(setq whitespace-line-column 120) ;; limit line length
(setq whitespace-style '(face tabs empty trailing lines-tail))

;; Key bindings
;; replace buffer-menu with ibuffer
(global-set-key (kbd "C-x C-b") #'ibuffer)


(eval-when-compile
  (require 'use-package)
  ;; To help fixing issues during startup.
  (setq use-package-verbose nil))

;; For :bind in (use-package).
(require 'bind-key)

;; Fixes "Symbol's function definition is void: use-package-autoload-keymap".
(autoload #'use-package-autoload-keymap "use-package-bind-key")

(use-package anzu
  :bind (
          ("C-M-%" . anzu-query-replace-regexp)
          ("M-%" . anzu-query-replace)
          )
  :defer t
  :config
  (global-anzu-mode)
  )

(use-package apheleia
  :defer t
  :hook (prog-mode . apheleia-mode))

(use-package cape
  :after (corfu)
  :config
  ;; Add useful completion at point functions
  (add-to-list 'completion-at-point-functions #'cape-dabbrev)
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-elisp-block)
  (add-to-list 'completion-at-point-functions #'cape-history)
  (add-to-list 'completion-at-point-functions #'cape-keyword)
  (add-to-list 'completion-at-point-functions #'cape-abbrev)
  )

;; Noctalia writes its generated theme here. This only loads the palette; all
;; color definitions remain owned by Noctalia's `emacs` template.
(add-to-list 'custom-theme-load-path
             (expand-file-name "themes" user-emacs-directory))

(cond
  ;; Noctalia (when available)
  ((member 'noctalia (custom-available-themes))
   (load-theme 'noctalia :no-confirm))

  ;; Catppuccin Frappe fallback
  (t
   (require 'catppuccin-theme)
   (load-theme 'catppuccin :no-confirm)
   (setq catppuccin-flavor 'frappe)
   (catppuccin-reload)
   ;; Nano-like layout mimicry (clean frame padding + blended dividers)
   (modify-all-frames-parameters
    '((right-divider-width . 24)
      (internal-border-width . 24)))
   (setq window-divider-default-right-width 24)
   (setq window-divider-default-bottom-width 24)
   (window-divider-mode 1)
   ;; Blend dividers and fringe into background
   (set-face-background 'fringe (face-attribute 'default :background))
   (dolist (face '(window-divider
                   window-divider-first-pixel
                   window-divider-last-pixel))
     (face-spec-reset-face face)
     (set-face-foreground face (face-attribute 'default :background)))))

(use-package consult
  :bind (
          ("C-M-#" . consult-register)
          ("C-c M-x" . consult-mode-command)
          ("C-c h" . consult-history)
          ("C-c i" . consult-info)
          ("C-c k" . consult-kmacro)
          ("C-c m" . consult-man)
          ("C-x 4 b" . consult-buffer-other-window)
          ("C-x 5 b" . consult-buffer-other-frame)
          ("C-x M-:" . consult-complex-command)
          ("C-x b" . consult-buffer)
          ("C-x p b" . consult-project-buffer)
          ("C-x r b" . consult-bookmark)
          ("C-x t b" . consult-buffer-other-tab)
          ("M-#" . consult-register-load)
          ("M-'" . consult-register-store)
          ("M-g I" . consult-imenu-multi)
          ("M-g M-g" . consult-goto-line)
          ("M-g e" . consult-compile-error)
          ("M-g f" . consult-flymake)
          ("M-g g" . consult-goto-line)
          ("M-g i" . consult-imenu)
          ("M-g k" . consult-global-mark)
          ("M-g m" . consult-mark)
          ("M-g o" . consult-outline)
          ("M-s G" . consult-git-grep)
          ("M-s L" . consult-line-multi)
          ("M-s c" . consult-locate)
          ("M-s d" . consult-find)
          ("M-s e" . consult-isearch-history)
          ("M-s g" . consult-grep)
          ("M-s k" . consult-keep-lines)
          ("M-s l" . consult-line)
          ("M-s r" . consult-ripgrep)
          ("M-s u" . consult-focus-lines)
          )
  :defer t
  :config
  ;; Optionally configure the register formatting
  (setq register-preview-delay 0.5
    register-preview-function #'consult-register-format)

  ;; Optionally tweak the register preview window
  (advice-add #'register-preview :override #'consult-register-window)

  ;; Use Consult to select xref locations with preview
  (setq xref-show-xrefs-function #'consult-xref
    xref-show-definitions-function #'consult-xref)
  )

(use-package consult-hoogle
  ;; Only installed when modules.emacs.haskell.enable is on -- it is useless
  ;; without the hoogle binary. `locate-library' makes its absence a no-op
  ;; instead of a startup error.
  :if (locate-library "consult-hoogle")
  ;; `:commands' matters even when present: without it this form force-loaded
  ;; all of consult at startup, defeating consult's own `:defer t'.
  :commands (consult-hoogle))

(use-package corfu
  :bind (:map corfu-map
          ("C-n" . corfu-next)
          ("C-p" . corfu-previous)
          ("M-d" . corfu-info-documentation)
          ("M-l" . corfu-info-location)
          ("RET" . corfu-insert)
          ("TAB" . corfu-complete)
          )
  ;; NOTE: `:demand t', not `:defer'. `global-corfu-mode' is what makes corfu
  ;; active and it must run at startup, so there is nothing to defer to.
  ;; Previously this block had `:defer t' whose only trigger was the
  ;; `:bind (:map corfu-map ...)' above -- but corfu-map does not exist until
  ;; corfu loads, so nothing ever loaded it, `global-corfu-mode' never ran, and
  ;; corfu/cape/kind-icon were installed but dead.
  ;; Settings go in `:init' (before the load) so they are in effect when
  ;; `global-corfu-mode' turns corfu on in the first buffer, not after.
  :demand t
  :init
  ;; Default to manual completion to avoid CAPF churn in every buffer.
  (setq corfu-auto nil)
  (setq corfu-auto-delay 0.12)
  (setq corfu-auto-prefix 2)
  (setq corfu-min-width 20)
  (setq corfu-max-width 100)
  (setq corfu-count 10)
  (setq corfu-scroll-margin 2)
  (setq corfu-cycle t)
  (setq corfu-preselect 'first)
  (setq corfu-on-exact-match nil)
  (setq corfu-echo-documentation 0.25)
  (setq tab-always-indent 'complete)
  ;; `t' quits the popup at every path separator, which breaks cape-file path
  ;; completion (each `/' you type past closes the popup). `separator' keeps
  ;; it open across boundaries but still quits on Corfu's own separator char.
  (setq corfu-quit-at-boundary 'separator)
  (setq corfu-quit-no-match t)

  :config
  ;; Enable corfu globally (corfu is loaded by now, thanks to `:demand t').
  (global-corfu-mode 1)

  ;; Bind TAB to completion in all buffers
  ;; (define-key global-map (kbd "TAB") #'completion-at-point)

  (defun hm/corfu-eglot-toggle ()
    "Enable aggressive Corfu auto completion only when Eglot manages the buffer."
    (when (boundp 'eglot-managed-mode)
      (if eglot-managed-mode
        (progn
          (corfu-mode 1)
          (setq-local corfu-auto t)
          (setq-local corfu-auto-prefix 1)
          (setq-local corfu-quit-no-match nil))
        (setq-local corfu-auto nil)
        (setq-local corfu-auto-prefix 2)
        (setq-local corfu-quit-no-match t))))

  (with-eval-after-load 'eglot
    (add-hook 'eglot-managed-mode-hook #'hm/corfu-eglot-toggle))
  )

;; dap-mode removed: it is a second LSP client in a config that standardises on
;; eglot, and it transitively pulled lsp-mode, lsp-treemacs, lsp-docker and bui
;; into the closure. Nothing else here used lsp-mode. (posframe/ht/f/s/dash stay
;; -- they are also reached via cfrs, which treemacs needs.)
;; (The old block also set `dap-auto-configure-mode' with setq, which does not
;; enable a minor mode and was clobbered on load, so DAP never auto-configured
;; anyway.) If you need a debugger again, prefer dape -- it targets eglot.

(use-package diff-hl
  :defer t
  :hook (find-file . diff-hl-mode)
  :hook (dired-mode . diff-hl-dired-mode)
  :hook (magit-post-refresh . diff-hl-magit-post-refresh))

(use-package dired
  :config
  ;; dired - reuse current buffer by pressing 'a'
  (put 'dired-find-alternate-file 'disabled nil)

  ;; always delete and copy recursively
  (setq dired-recursive-deletes 'always)
  (setq dired-recursive-copies 'always)

  ;; if there is a dired buffer displayed in the next window, use its
  ;; current subdir, instead of the current subdir of this dired buffer
  (setq dired-dwim-target t)

  ;; enable some really cool extensions like C-x C-j(dired-jump)
  (require 'dired-x)
  )

(use-package doom-modeline
  :config
  (doom-modeline-mode 1)
  )

(use-package editorconfig)

(use-package eglot
  :hook (haskell-ts-mode . eglot-ensure)
  :hook (nix-mode . eglot-ensure)
  :hook (go-ts-mode . eglot-ensure)
  :hook (scala-ts-mode . eglot-ensure)
  :config
  ;; Configure eglot server programs
  (add-to-list 'eglot-server-programs '(scala-ts-mode . ("metals")))
  ;; Also support classic scala-mode if tree-sitter mode is unavailable
  (add-to-list 'eglot-server-programs '(scala-mode . ("metals")))
  (add-to-list 'eglot-server-programs '(python-mode . ("basedpyright" "--langserver")))
  (add-to-list 'eglot-server-programs '(nix-mode . ("nixd")))
  (add-to-list 'eglot-server-programs '(terraform-mode . ("terraform-ls" "serve")))
  (add-to-list 'eglot-server-programs '(haskell-ts-mode . ("nix" "develop" "--command" "haskell-language-server" "--lsp")))


  ;; Core Eglot configuration
  (setq eglot-autoshutdown t)
  (setq eglot-sync-connect nil)
  (setq eglot-extend-to-xref t)
  (setq eglot-stay-out-of nil)
  (setq eglot-events-buffer-size 0) ;; Disable events buffer for performance
  (setq eglot-ignored-server-capabilities '(:hoverProvider))

  ;; Track GC tuning per active Eglot buffer to keep interactive
  ;; commands snappy outside of LSP sessions.
  (defvar hm/eglot--managed-buffer-count 0
    "Number of buffers currently managed by Eglot.")
  (defvar hm/eglot--gc-threshold-backup gc-cons-threshold
    "GC threshold value to restore when Eglot releases all buffers.")

  (defun hm/eglot--tune ()
    "Raise GC threshold while Eglot is active and restore when it exits."
    (when (boundp 'eglot-managed-mode)
      (if eglot-managed-mode
        (progn
          (when (= hm/eglot--managed-buffer-count 0)
            (setq hm/eglot--gc-threshold-backup gc-cons-threshold))
          (setq hm/eglot--managed-buffer-count
            (1+ hm/eglot--managed-buffer-count))
          (setq gc-cons-threshold 100000000)
          (setq-local read-process-output-max (* 1024 1024)))
        (setq hm/eglot--managed-buffer-count
          (max 0 (1- hm/eglot--managed-buffer-count)))
        (when (= hm/eglot--managed-buffer-count 0)
          (setq gc-cons-threshold hm/eglot--gc-threshold-backup)))))

  (add-hook 'eglot-managed-mode-hook #'hm/eglot--tune)
  )

(use-package eglot-booster
  :after (eglot)
  :config
  ;; Enable eglot-booster for better performance
  (eglot-booster-mode 1)
  )

(use-package evil
  :hook (org-mode . (lambda () evil-org-mode))
  :init
  (setq evil-undo-system 'undo-fu)
  (setq evil-want-integration t) ;; This is optional since it's already set to t by default.
  (setq evil-want-keybinding nil)

  :config
  (evil-mode 1)
  )

(use-package evil-collection
  :after (evil)
  :config
  (when (require 'evil-collection nil t)
    (evil-collection-init))
  )

(use-package evil-leader
  :after (evil)
  :config
  (global-evil-leader-mode t)
  (evil-leader/set-leader "<SPC>")
  (evil-leader/set-key
    "a" 'org-agenda
    "p f" 'project-find-file
    "p p" 'project-switch-project
    "p s" 'consult-ripgrep
    "d x w" 'delete-trailing-whitespace)
  )

(use-package evil-org
  :after (org evil)
  :hook (org-mode . evil-org-mode)
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys)
  )

(use-package evil-surround
  :after (evil)
  :config
  (global-evil-surround-mode 1)
  )

(use-package exec-path-from-shell
  :config
  (exec-path-from-shell-initialize)
  )

(use-package flymake
  :bind (
          ("C-c ! l" . flymake-show-buffer-diagnostics)
          ("C-c ! n" . flymake-goto-next-error)
          ("C-c ! p" . flymake-goto-prev-error)
          )
  :hook (prog-mode . flymake-mode)
  :config
  ;; Let Flymake wait a moment before invoking heavy analyzers.
  (setq flymake-no-changes-timeout 1.0)
  (setq flymake-start-on-flymake-mode t)
  (setq flymake-start-on-save-buffer t)
  )

(use-package forge
  :after (magit)
  :init
  (setq forge-add-default-sections nil)
  (setq forge-add-default-bindings nil)
  )

(use-package go-mod-ts-mode
  :mode ("go\\.mod\\'" . go-mod-ts-mode))

(use-package go-ts-mode
  :hook (go-ts-mode . (lambda ()
                        ;; Go uses tabs with an 8-space width; align editor indent accordingly.
                        (setq-local indent-tabs-mode t)
                        (setq-local tab-width 8)
                        (setq-local go-ts-mode-indent-offset 8)))
  :mode ("\\.go\\'" . go-ts-mode))

(use-package haskell-mode)

(use-package haskell-ts-mode
  :mode ("\\.hs\\'" . haskell-ts-mode)
  :mode ("\\.hsc\\'" . haskell-ts-mode)
  :mode ("\\.c2hs\\'" . haskell-ts-mode)
  :mode ("\\.cpphs\\'" . haskell-ts-mode)
  :mode ("\\.lhs\\'" . haskell-ts-mode)
  :custom
  (haskell-ts-font-lock-level 4)
  (haskell-ts-ghci "ghci")
  (haskell-ts-use-indent t))

(use-package hcl-mode
  :defer t
  :mode "\\.hcl\\'")

(use-package java-mode
  :hook (java-mode . eglot-ensure)
  :mode "\\.java\\'")

(use-package jinx
  :bind (
          ("C-M-$" . jinx-languages)
          ("M-$" . jinx-correct)
          )
  :hook (text-mode . jinx-mode)
  :hook (prog-mode . jinx-mode)
  :hook (conf-mode . jinx-mode)
  :config
  ;; Default to English spell checking; customise via `jinx-languages` as needed.
  (setq jinx-languages "en_US")

  (with-eval-after-load 'jinx
    (define-key jinx-mode-map (kbd "M-$") #'jinx-correct)
    (define-key jinx-mode-map (kbd "C-M-$") #'jinx-languages))
  )

(use-package kind-icon
  :after (corfu)
  :config
  ;; Add kind icons to corfu
  (add-to-list 'corfu-margin-formatters #'kind-icon-margin-formatter)
  ;; Customize kind icons
  (setq kind-icon-default-face 'corfu-default)
  (setq kind-icon-blend-background nil)
  )

(use-package magit
  :commands (magit-status magit-log magit-diff magit-blame)
  :defer t)

(use-package marginalia
  :bind (
          ("M-A" . marginalia-cycle)
          )
  :defer t
  :init
  (add-hook 'after-init-hook #'marginalia-mode)
  )

(use-package move-text
  :bind (
          ("M-S-<down>" . move-text-down)
          ("M-S-<up>" . move-text-up)
          )
  :defer t)

(use-package nerd-icons
  :defer t)

(use-package nerd-icons-completion
  :after (marginalia nerd-icons)
  :hook (marginalia-mode . nerd-icons-completion-marginalia-setup)
  :init
  (nerd-icons-completion-mode)
  )

(use-package nix-mode
  :defer t
  :mode "\\.nix\\'"
  :config
  ;; Configure nix-mode settings
  (setq nix-nixfmt-bin "nixpkgs-fmt")
  )

(use-package orderless
  :custom
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles partial-completion))))
  (completion-styles '(orderless basic)))

(use-package org
  :defer t
  :config
  (setq evil-want-C-i-jump nil)

  ;; Visual enhancements (à la Doom +pretty + org-modern README example)
  (setq org-hide-emphasis-markers t)
  (setq org-pretty-entities t)
  (setq org-hide-leading-stars t)
  ;; org-startup-indented enables org-indent-mode, which conflicts with
  ;; org-modern block fringe prettification. Disable it for the full effect.
  (setq org-startup-indented nil)
  (setq org-ellipsis "…")
  (setq org-auto-align-tags nil)
  (setq org-catch-invisible-edits 'show-and-error)
  (setq org-special-ctrl-a/e t)
  (setq org-insert-heading-respect-content t)
  (setq org-fontify-done-headline t)
  (set-face-attribute 'org-headline-done nil :strike-through t)
  (with-eval-after-load 'org-agenda
    (set-face-attribute 'org-agenda-done nil :strike-through t))
  (setq org-fontify-quote-and-verse-blocks t)
  (setq org-fontify-whole-heading-line t)
  (setq org-tags-column 0)
  (setq org-agenda-tags-column 0)
  (setq org-highlight-latex-and-related '(native script entities))
  (setq org-use-sub-superscripts '{})

  (setq org-priority-faces
    '((?A . error)
       (?B . warning)
       (?C . shadow)))

  (setq org-todo-keywords '
    ((sequence "TODO(t)" "NEXT(n)" "PROJ(p)" "WIP(w)" "WAIT(a)" "MAYBE(m)" "BLOCK(b)"
       "|"
       "DONE(d/!)" "KILL(k/!)")))
  (setq org-log-done 'time)

  (defun my/org-set-wip-metadata ()
    "Set WIP metadata when an entry enters WIP.
Set STARTED once, and schedule the entry for today when it is not already
scheduled, so it appears in today's agenda."
    (when (string= org-state "WIP")
      (unless (org-entry-get nil "STARTED")
        (org-entry-put nil "STARTED" (format-time-string "<%Y-%m-%d %a %H:%M>")))
      (unless (org-entry-get nil "SCHEDULED")
        (org-schedule nil (format-time-string "%Y-%m-%d")))))

  (defun my/org-set-state-timestamps ()
    "Set timestamps for state transitions that should appear in agenda."
    (my/org-set-wip-metadata))
  (add-hook 'org-after-todo-state-change-hook #'my/org-set-state-timestamps)

  ;; Autosort: set the :AUTOSORT: property (to any non-nil value, e.g. "t")
  ;; on a parent heading to have its direct children kept sorted by todo
  ;; state in the order DONE/KILL -> WAIT -> WIP -> NEXT -> TODO ->
  ;; (everything else, original order); DONE and KILL rank together so
  ;; finishing or killing a task moves it to the top while preserving its
  ;; relative order among other DONE/KILL siblings. Whenever completing
  ;; (or killing) any child leaves
  ;; no NEXT children under such a heading -- whether that child came
  ;; from NEXT, WIP, WAIT, or straight from TODO -- the earliest
  ;; remaining TODO child is promoted to NEXT so there is always one
  ;; active NEXT (unless there were already several, in which case
  ;; those are left alone).
  (defconst my/org-autosort-order '("DONE" "WAIT" "WIP" "NEXT" "TODO")
    "Todo states in the order AUTOSORT headings should be sorted.")

  (defconst my/org-autosort-equivalent-states '(("KILL" . "DONE"))
    "Alist mapping a todo state to the `my/org-autosort-order' member whose
rank it should share, for states not themselves listed there. KILL is
ranked with DONE so both float to the top, and `sort-subr' (used by
`org-sort-entries') is a stable sort, so their relative order among
themselves is preserved.")

  (defun my/org-autosort-marker-p ()
    "Return non-nil when heading at point has a local :AUTOSORT: property."
    (org-entry-get nil "AUTOSORT"))

  (defun my/org-autosort-find-marker-parent ()
    "Return the position of the nearest ancestor tagged :AUTOSORT:, or nil."
    (save-excursion
      (when (org-up-heading-safe)
        (if (my/org-autosort-marker-p)
          (point)
          (my/org-autosort-find-marker-parent)))))

  (defun my/org-autosort-rank-for-state (state)
    "Return the sort rank for todo STATE per `my/org-autosort-order'.
States present in `my/org-autosort-equivalent-states' share the rank of
the state they map to instead of getting one of their own."
    (let ((state (or (cdr (assoc state my/org-autosort-equivalent-states)) state)))
      (or (and state (cl-position state my/org-autosort-order :test #'equal))
        (length my/org-autosort-order))))

  (defun my/org-autosort-sort-key ()
    "`org-sort-entries' GETKEY-FUNC: rank of the heading at point."
    (my/org-autosort-rank-for-state (org-get-todo-state)))

  (defun my/org-autosort-heading-level-at (pos)
    "Return the outline level (star count) of the heading at POS.
 Computed directly from the buffer text instead of relying on
 `org-outline-level', which depends on stale regexp match-data."
    (save-excursion
      (goto-char pos)
      (beginning-of-line)
      (if (looking-at "^\\(\\*+\\)[ \t]")
        (length (match-string 1))
        (error "my/org-autosort: no heading at position %d" pos))))

  (defun my/org-autosort-sort-subtree-at (pos)
    "Sort the direct children of the heading at POS by todo state.
`org-sort-entries' sorts the children of whatever heading point is
currently on, so point must stay on POS itself (not move into a child)."
    (save-excursion
      (goto-char pos)
      (condition-case nil
        (org-sort-entries nil ?f #'my/org-autosort-sort-key #'<)
        (user-error nil))))

  (defun my/org-autosort-count-children-in-state (pos state)
    "Count direct children of heading at POS whose todo state is STATE."
    (save-excursion
      (goto-char pos)
      (let* ((level (my/org-autosort-heading-level-at pos))
              (child-re (format "^\\*\\{%d\\}[ \t]" (1+ level)))
              (subtree-end (save-excursion (org-end-of-subtree t t)))
              (count 0))
        (while (re-search-forward child-re subtree-end t)
          (goto-char (match-beginning 0))
          (when (equal (org-get-todo-state) state)
            (setq count (1+ count)))
          (forward-line 1))
        count)))

  (defun my/org-autosort-promote-first-todo-to-next (pos)
    "Promote the earliest TODO child of heading at POS to NEXT."
    (save-excursion
      (goto-char pos)
      (let* ((level (my/org-autosort-heading-level-at pos))
              (child-re (format "^\\*\\{%d\\}[ \t]" (1+ level)))
              (subtree-end (save-excursion (org-end-of-subtree t t)))
              (found nil))
        (while (and (not found) (re-search-forward child-re subtree-end t))
          (goto-char (match-beginning 0))
          (if (equal (org-get-todo-state) "TODO")
            (progn (org-todo "NEXT") (setq found t))
            (forward-line 1))))))

  (defun my/org-autosort-run-after-command (fn)
    "Run FN once, after the current command (and any state-change log
note Org itself schedules via `post-command-hook') has finished.
Sorting/moving entries synchronously inside
`org-after-todo-state-change-hook' is unsafe: Org defers the actual
insertion of the \"- State ... from ...\" log line to its own
`post-command-hook' entry, using a plain buffer position. If we
reorder headings before that runs, the log line ends up wherever that
position now lands -- usually a different heading."
    (letrec ((wrapper
               (lambda ()
                 (remove-hook 'post-command-hook wrapper)
                 (funcall fn))))
      (add-hook 'post-command-hook wrapper 'append)))

  (defun my/org-autosort-goto-entry-title (parent-pos entry-title)
    "Move point to the child of heading PARENT-POS whose title is ENTRY-TITLE."
    (goto-char parent-pos)
    (let ((subtree-end (save-excursion (org-end-of-subtree t t)))
          (found nil))
      (while (and (not found) (outline-next-heading) (< (point) subtree-end))
        (when (equal (org-get-heading t t t t) entry-title)
          (setq found t)))
      (unless found
        (goto-char parent-pos))))

  (defun my/org-autosort-child-headings (parent-pos)
    "Return (HEADING-TEXT . POS) for direct children of heading at PARENT-POS,
in document order. HEADING-TEXT is the exact current headline text, used as
a stable identity across the reordering `org-sort-entries' performs (plain
buffer positions/markers do not survive that reliably)."
    (save-excursion
      (goto-char parent-pos)
      (let* ((level (my/org-autosort-heading-level-at parent-pos))
              (child-re (format "^\\*\\{%d\\}[ \t]" (1+ level)))
              (subtree-end (save-excursion (org-end-of-subtree t t)))
              (result nil))
        (while (re-search-forward child-re subtree-end t)
          (goto-char (match-beginning 0))
          (push (cons (buffer-substring (line-beginning-position) (line-end-position)) (point)) result)
          (forward-line 1))
        (nreverse result))))

  (defun my/org-autosort-capture-fold-state (parent-pos)
    "Return an alist of (HEADING-TEXT . FOLDED-P) for children of PARENT-POS."
    (mapcar (lambda (child)
               (cons (car child)
                 (save-excursion
                   (goto-char (cdr child))
                   (org-invisible-p (1+ (line-end-position)) t))))
      (my/org-autosort-child-headings parent-pos)))

  (defun my/org-autosort-restore-fold-state (parent-pos fold-alist)
    "Re-fold children of PARENT-POS per FOLD-ALIST (see
`my/org-autosort-capture-fold-state'), matching by headline text since
sorting invalidates positions/markers recorded beforehand."
    (dolist (child (my/org-autosort-child-headings parent-pos))
      (when (cdr (assoc (car child) fold-alist))
        (save-excursion
          (goto-char (cdr child))
          (org-fold-hide-subtree)))))

  (defun my/org-autosort-after-todo-change ()
    "Keep AUTOSORT subtrees sorted and manage the NEXT promotion rule.

Defers the actual work until after the current command (see
`my/org-autosort-run-after-command'). `org-sort-entries' physically
cuts and reinserts each heading's text, which does not reliably
preserve buffer positions/markers or fold overlays within the moved
regions, so both the per-child folded/expanded state and point are
captured by heading text beforehand and explicitly restored by text
match afterwards, rather than relying on `save-excursion' or
`org-save-outline-visibility'."
    (when (derived-mode-p 'org-mode)
      (let ((new-state org-state)
             (buf (current-buffer)))
        (save-excursion
          (org-back-to-heading t)
          (let ((parent-pos (my/org-autosort-find-marker-parent))
                 (entry-title (org-get-heading t t t t)))
            (when parent-pos
              (my/org-autosort-run-after-command
                (lambda ()
                  (when (buffer-live-p buf)
                    (with-current-buffer buf
                      (let ((fold-state (my/org-autosort-capture-fold-state parent-pos)))
                        (when (and (member new-state org-done-keywords)
                                (zerop (my/org-autosort-count-children-in-state parent-pos "NEXT")))
                          (my/org-autosort-promote-first-todo-to-next parent-pos))
                        (my/org-autosort-sort-subtree-at parent-pos)
                        (my/org-autosort-restore-fold-state parent-pos fold-state)
                        (my/org-autosort-goto-entry-title parent-pos entry-title))
                      (when-let ((win (get-buffer-window buf)))
                        (set-window-point win (point)))))))))))))
  (add-hook 'org-after-todo-state-change-hook #'my/org-autosort-after-todo-change)

  (setq org-todo-keyword-faces
    '(("TODO" . (:foreground "#ff39a3" :weight bold))
       ("NEXT" . (:foreground "#89B4FA" :weight bold))
       ("PROJ" . "#56CB7D")
       ("WIP" . "#E35DBF")
       ("WAIT" . "#FFAA00")
       ("MAYBE" . "#CBA6F7")
       ("KILL" . (:foreground "white" :background "#4d4d4d" :weight bold))
       ("DONE" . "#008080")))
  (defun my/org-agenda-format-date-today (_date)
    "Show a custom title for the single-day Today agenda block."
    "󰃰 Today")

  (defun my/org-agenda-timestamp-label (timestamp)
    "Return a STARTED/CLOSED label when TIMESTAMP matches an entry property."
    (when (and (derived-mode-p 'org-mode)
            (stringp timestamp))
      (save-excursion
        (when (org-back-to-heading t)
          (cond
            ((string= timestamp (or (org-entry-get (point) "STARTED") ""))
              "STARTED:")
            ((string= timestamp (or (org-entry-get (point) "CLOSED") ""))
              "CLOSED:"))))))

  (defun my/org-agenda-format-item-with-timeline-label
    (orig extra txt &optional with-level with-category tags dotime remove-re habitp)
    "Add STARTED/CLOSED labels to property timestamp entries in agenda."
    (let ((extra (or (my/org-agenda-timestamp-label dotime) extra))
           (txt (if (my/org-completed-today-p)
                  (propertize txt 'face 'org-agenda-done)
                  txt)))
      (funcall orig extra txt with-level with-category tags dotime remove-re habitp)))
  (advice-add 'org-agenda-format-item :around #'my/org-agenda-format-item-with-timeline-label)

  (defun my/org-at-heading-todo-state ()
    "Return todo state for the current entry, even when point is in planning/log lines."
    (when (derived-mode-p 'org-mode)
      (save-excursion
        (when (org-back-to-heading t)
          (org-get-todo-state)))))

  (defun my/org-closed-today-p ()
    "Return non-nil when the current entry was closed today."
    (when (derived-mode-p 'org-mode)
      (save-excursion
        (when (org-back-to-heading t)
          (when-let ((closed (org-entry-get (point) "CLOSED")))
            (string= (format-time-string "%Y-%m-%d" (org-time-string-to-time closed))
              (format-time-string "%Y-%m-%d")))))))

  (defun my/org-done-log-today-p ()
    "Return non-nil when the current entry has a DONE state log today."
    (when (derived-mode-p 'org-mode)
      (save-excursion
        (when (org-back-to-heading t)
          (let ((end (save-excursion
                       (or (outline-next-heading) (point-max))))
                 (today (format-time-string "%Y-%m-%d")))
            (re-search-forward
              (concat "^[[:blank:]]*- State \\\"DONE\\\".*\\[" today "\\(?: .*\\)?\\]")
              end t))))))

  (defun my/org-completed-today-p ()
    "Return non-nil when the current entry was completed today."
    (or (my/org-closed-today-p)
      (my/org-done-log-today-p)))

  (defun my/org-agenda-skip-unless-today-active-todo ()
    "Skip entries that are not active todos or entries completed today."
    (let ((state (my/org-at-heading-todo-state)))
      (unless (or (member state '("TODO" "NEXT" "WIP" "WAIT"))
                (my/org-completed-today-p))
        (save-restriction
          (widen)
          (or (outline-next-heading) (point-max))))))

  (defun my/org-agenda-skip-unless-done-closed-today ()
    "Skip entries that were not completed today."
    (unless (my/org-completed-today-p)
      (save-restriction
        (widen)
        (or (outline-next-heading) (point-max)))))

  (defun my/org-agenda-entry-timestamp ()
    "Return the current entry's scheduled/deadline date and type."
    (let ((deadline (org-entry-get (point) "DEADLINE"))
           (scheduled (org-entry-get (point) "SCHEDULED")))
      (when-let ((timestamp (or deadline scheduled)))
        (format "%s %-9s"
          (format-time-string "%Y-%m-%d" (org-time-string-to-time timestamp))
          (if deadline "DEADLINE" "SCHEDULED")))))

  (defun my/org-agenda-skip-unless-upcoming ()
    "Skip entries that are not unfinished upcoming scheduled tasks or deadlines."
    (let* ((state (org-get-todo-state))
            (deadline (org-entry-get (point) "DEADLINE"))
            (scheduled (org-entry-get (point) "SCHEDULED"))
            (timestamp (or deadline scheduled))
            (time (and timestamp (org-time-string-to-time timestamp)))
            (now (decode-time (current-time)))
            (today-start (encode-time 0 0 0 (decoded-time-day now) (decoded-time-month now) (decoded-time-year now)))
            (start (if deadline today-start (time-add today-start (days-to-time 1))))
            (end (time-add today-start (days-to-time 6))))
      (unless (and state
                (member state org-not-done-keywords)
                time
                (not (time-less-p time start))
                (time-less-p time end))
        (save-restriction
          (widen)
          (or (outline-next-heading) (point-max))))))

  (defun my/org-agenda-cmp-wait-wip-next (a b)
    "Custom comparison for WAIT -> WIP -> NEXT ordering."
    (let* ((state-a (or (get-text-property 1 'todo-state a) ""))
           (state-b (or (get-text-property 1 'todo-state b) ""))
           (order '("WAIT" "WIP" "NEXT"))
           (idx-a (cl-position state-a order :test #'equal))
           (idx-b (cl-position state-b order :test #'equal)))
      (cond
        ((and idx-a idx-b)
         (cond ((< idx-a idx-b) -1)
               ((> idx-a idx-b) +1)
               (t nil)))
        (idx-a -1)
        (idx-b +1)
        (t nil))))

  (setq org-agenda-cmp-user-defined #'my/org-agenda-cmp-wait-wip-next)

  (unless (bound-and-true-p org-directory)
    (setq org-directory (expand-file-name "~/org")))

  (defun my/org-files-up-to-depth (directory max-depth)
    "Return .org files under DIRECTORY, descending at most MAX-DEPTH levels."
    (let ((files nil)
           (queue (list (cons (file-name-as-directory (expand-file-name directory)) 0))))
      (while queue
        (let* ((entry (pop queue))
                (dir (car entry))
                (depth (cdr entry)))
          (when (file-directory-p dir)
            (dolist (path (directory-files dir t directory-files-no-dot-files-regexp))
              (cond
                ((and (file-regular-p path)
                   (string-match-p "\\.org\\'" path))
                  (push path files))
                ((and (< depth max-depth)
                   (file-directory-p path)
                   (not (file-symlink-p path)))
                  (push (cons (file-name-as-directory path) (1+ depth)) queue)))))))
      (sort files #'string<)))

  ;; Give agenda entries more room to display longer category/file names.
  (setq org-agenda-prefix-format
    '((agenda . " %i %-30:c%?-12t% s")
       (todo . " %i %-30:c")
       (tags . " %i %-30:c")
       (search . " %i %-30:c")))
  (setq org-agenda-block-separator ?-)
  (setq org-agenda-compact-blocks nil)
  (setq org-agenda-current-time-string " now " )
  (setq org-agenda-time-grid
    '((daily today require-timed)
       (800 1000 1200 1400 1600 1800 2000)
       "......"
       "----------------"))
  (setq org-agenda-skip-deadline-prewarning-if-scheduled t)
  (setq org-agenda-tags-column 0)
  (setq org-agenda-files (my/org-files-up-to-depth org-directory 3))
  (setq org-refile-targets '((org-agenda-files :maxlevel . 3)))
  ;; org-roam-directory comes from hm-settings.el (modules.emacs.orgRoamDirectory)
  (unless (bound-and-true-p org-roam-directory)
    (setq org-roam-directory (expand-file-name "~/org-roam")))

  (setq org-outline-path-complete-in-steps nil)         ; Refile in a single go
  (setq org-refile-use-outline-path t)

  (setq org-agenda-custom-commands `((" " "Agenda"
                                       ((agenda "Today"
                                          ((org-agenda-span 'day)
                                            (org-agenda-start-day "-0d")
                                            (org-agenda-format-date 'my/org-agenda-format-date-today)
                                            (org-agenda-entry-types '(:timestamp :sexp :scheduled))
                                            ;; Include completion log entries in the actual agenda contents.
                                            ;; `org-agenda-start-with-log-mode' only controls the agenda
                                            ;; mode toggle state; `org-agenda-show-log' is what makes the
                                            ;; builder add separate closed-item lines.
                                            (org-agenda-show-log '(closed state))
                                            (org-agenda-skip-function 'my/org-agenda-skip-unless-today-active-todo)
                                            (org-agenda-sorting-strategy '(time-up category-up priority-down))
                                            (org-agenda-skip-deadline-prewarning-if-scheduled t))
                                          )
                                         (alltodo ""
                                           ((org-agenda-overriding-header "󰒭 Next")
                                             (org-agenda-skip-function
                                               (lambda ()
                                                 (let ((state (org-get-todo-state)))
                                                   (unless (member state '("WAIT" "WIP" "NEXT"))
                                                     (save-restriction
                                                       (widen)
                                                       (or (outline-next-heading) (point-max)))))))
                                             (org-agenda-sorting-strategy '(user-defined-up))))
                                         (todo "PROJ"
                                           ((org-agenda-overriding-header "󰉋 Projects")))
                                         (alltodo ""
                                           ((org-agenda-overriding-header "󰔟 Upcoming")
                                             (org-agenda-skip-function 'my/org-agenda-skip-unless-upcoming)
                                             (org-agenda-sorting-strategy '(timestamp-up category-up priority-down))
                                             (org-agenda-prefix-format '((todo . " %(my/org-agenda-entry-timestamp) %i %s")))))
                                         ))))
  )

(use-package org-appear
  :after (org)
  :hook (org-mode . org-appear-mode)
  :config
  (setq org-appear-autolinks t)
  (setq org-appear-autosubmarkers t)
  (setq org-appear-autoentities t)
  )

(use-package org-modern
  :after (org)
  ;; Use global mode so org-modern is always on for org buffers
  :config
  (global-org-modern-mode)
  ;; Custom bullets for headings (comment out to use defaults)
  (setq org-modern-star '("◉" "○" "✸" "✿" "✤" "✜" "◆" "▶"))
  )

(use-package org-ql
  :after (org)
  :commands (org-ql-search org-ql-sparse-tree org-ql-view org-ql-view-sidebar)
  :defer t)

(use-package org-roam
  :after (org))

(use-package ormolu
  ;; Gated with the Haskell toolchain: the elisp package propagates the ormolu
  ;; binary (~219 MiB), and formatting needs it anyway.
  :if (locate-library "ormolu")
  :hook (haskell-ts-mode . ormolu-format-on-save-mode))

(use-package poetry
  :defer t)

(use-package project
  :config
  ;; Configure project.el settings
  (add-to-list 'project-vc-extra-root-markers ".project")

  (setq project-switch-commands
    '((project-find-file "Find file")
       (project-find-regexp "Find regexp")
       (project-dired "Dired")
       (magit-project-status "Magit" ?m)
       (project-eshell "Eshell" ?e)))

  ;; Enable project.el integration with consult
  (with-eval-after-load 'consult
    (setq consult-project-function
      (lambda (_)
        (let ((project (project-current)))
          (when project
            (project-root project))))))
  )

(use-package python-mode
  :hook (python-mode . eglot-ensure)
  :mode "\\.py\\'")

(use-package savehist
  :init
  (savehist-mode)
  )

(use-package sbt-mode
  :commands (sbt-start sbt-command)
  :defer t
  :config
  ;; WORKAROUND: https://github.com/ensime/emacs-sbt-mode/issues/31
  ;; allows using SPACE when in the minibuffer
  (substitute-key-definition
    'minibuffer-complete-word
    'self-insert-command
    minibuffer-local-completion-map)
  ;; sbt-supershell kills sbt-mode:  https://github.com/hvesalai/emacs-sbt-mode/issues/152
  (setq sbt:program-options '("-Dsbt.supershell=false"))
  )

(use-package scala-ts-mode
  :hook (scala-ts-mode . eglot-ensure)
  :mode "\\.scala\\'"
  :mode "\\.sbt\\'"
  :mode "\\.sc\\'"
  :init
  ;; Ensure scala-ts-mode is used; fallback to scala-mode if not present
  (if (fboundp 'scala-ts-mode)
    (progn
      (add-to-list 'auto-mode-alist '("\\.scala\\'" . scala-ts-mode))
      (add-to-list 'auto-mode-alist '("\\.sbt\\'" . scala-ts-mode))
      (add-to-list 'auto-mode-alist '("\\.sc\\'" . scala-ts-mode)))
    (progn
      (add-to-list 'auto-mode-alist '("\\.scala\\'" . scala-mode))
      (add-to-list 'auto-mode-alist '("\\.sbt\\'" . scala-mode))
      (add-to-list 'auto-mode-alist '("\\.sc\\'" . scala-mode))
      (add-hook 'scala-mode-hook #'eglot-ensure)))
  )

(use-package super-save
  :config
  (super-save-mode +1)
  )

(use-package terraform-mode
  :defer t
  :hook (terraform-mode . eglot-ensure)
  :hook (terraform-mode . outline-minor-mode)
  :mode "\\.tf\\'"
  :mode "\\.tfvars\\'"
  :config
  ;; Terraform-specific configuration
  (setq terraform-indent-level 2)
  )

(use-package tramp
  :config
  (with-eval-after-load 'tramp
    (let ((dir (file-name-as-directory
                 (locate-user-emacs-file "tramp-auto-save/"))))
      (setq tramp-use-ssh-controlmaster-options nil
        tramp-connection-timeout 5
        tramp-verbose 1
        tramp-inline-compress-start-size 1000
        tramp-copy-size-limit 102400
        tramp-auto-save-directory dir)
      (unless (file-directory-p dir)
        (make-directory dir t))))

  (with-eval-after-load 'vc-hooks
    (setq vc-ignore-dir-regexp
      (format "\\(%s\\)\\|%s" vc-ignore-dir-regexp tramp-file-name-regexp)))
  )

(use-package treemacs
  :commands (treemacs treemacs-select-window)
  :defer t
  :config
  (require 'treemacs)
  )

(use-package treemacs-evil
  :after (treemacs evil))

(use-package treemacs-icons-dired
  :after (treemacs)
  :defer t)

(use-package treemacs-magit
  :after (treemacs magit)
  :defer t)

(use-package treemacs-nerd-icons
  :after (treemacs)
  :defer t)

(use-package treesit-auto
  :custom
  (treesit-auto-install 'prompt)
  :config
  ;; Configure treesit-auto to install grammars for specific languages
  (setq treesit-language-source-alist
    '((haskell "https://github.com/tree-sitter/tree-sitter-haskell")
       (go "https://github.com/tree-sitter/tree-sitter-go")
       (gomod "https://github.com/camdencheek/tree-sitter-go-mod")
       (yaml "https://github.com/ikatyang/tree-sitter-yaml")
       (scala "https://github.com/tree-sitter/tree-sitter-scala")))

  ;; Skip automatic tree-sitter grammar installation; install manually when needed to
  ;; avoid blocking startup on large tree-sitter builds.
  )

(use-package undo-fu)

(use-package undo-fu-session
  :config
  (global-undo-fu-session-mode)
  )

(use-package vertico
  :defer t
  :custom
  (vertico-count 20)
  (vertico-cycle t)
  (vertico-resize t)
  (vertico-scroll-margin 0)
  :init
  (add-hook 'after-init-hook #'vertico-mode)
  ;; Enable cycling for `vertico-next' and `vertico-previous'.
  (setq vertico-cycle t)
  ;; Use `consult-completion-in-region' if Vertico is enabled.
  (advice-add #'completion-in-region :override #'consult-completion-in-region)
  )

(use-package vterm
  :config
  (setq vterm-max-scrollback 10000)
  (setq vterm-buffer-name-string "vterm %s")
  )

(use-package yaml-ts-mode
  :hook (yaml-ts-mode . eglot-ensure)
  :mode ("\\.ya?ml\\'" . yaml-ts-mode))

(use-package yasnippet
  :defer t
  :hook (prog-mode . yas-minor-mode)
  :config
  ;; Enable yasnippet integration with eglot
  (add-hook 'eglot-managed-mode-hook 'yas-minor-mode)
  )

;; Additional global settings
(setq backup-directory-alist `(("." . "~/.emacs.d/saves")))

;; Native compilation information
(when (and (fboundp 'native-comp-available-p) (native-comp-available-p))
  (message "Native compilation is available")
  (setq comp-deferred-compilation t))

;; Reset garbage collection after startup
(setq gc-cons-threshold 16777216)  ;; Reset to 16mb
(setq gc-cons-percentage 0.1)

;; Enable which-key and editorconfig (using built-in packages)
(which-key-mode +1)
(editorconfig-mode 1)

;; Report startup time and garbage collection count once Emacs finishes booting.
(add-hook 'emacs-startup-hook
  (lambda ()
    (message "[perf] Emacs ready in %.2fs (GCs: %d)"
      (float-time (time-subtract (current-time) before-init-time))
      gcs-done)))

;; Lightweight command duration logger for interactive commands.
(defgroup hm-performance nil
  "Home Manager performance helpers."
  :group 'convenience)

(defcustom hm-command-timer-threshold 0.20
  "Minimum number of seconds a command must take before it is logged."
  :type 'number
  :group 'hm-performance)

(defvar hm--command-timer-start nil
  "Internal timestamp for the last command start time.")

(defvar hm--command-timer-last-command nil
  "Internal reference to the command currently being timed.")

(defun hm--command-timer-pre ()
  (setq hm--command-timer-start (current-time))
  (setq hm--command-timer-last-command this-command))

(defun hm--command-timer-post ()
  (when (and hm--command-timer-start hm--command-timer-last-command)
    (let* ((end (current-time))
            (elapsed (float-time (time-subtract end hm--command-timer-start))))
      (when (> elapsed hm-command-timer-threshold)
        (message "[perf] %s completed in %.3fs"
          hm--command-timer-last-command
          elapsed)))
    (setq hm--command-timer-start nil)
    (setq hm--command-timer-last-command nil)))

(define-minor-mode hm-command-timer-mode
  "Global minor mode to report slow interactive commands."
  :global t
  (if hm-command-timer-mode
    (progn
      (remove-hook 'pre-command-hook #'hm--command-timer-pre)
      (remove-hook 'post-command-hook #'hm--command-timer-post)
      (add-hook 'pre-command-hook #'hm--command-timer-pre)
      (add-hook 'post-command-hook #'hm--command-timer-post))
    (remove-hook 'pre-command-hook #'hm--command-timer-pre)
    (remove-hook 'post-command-hook #'hm--command-timer-post)))

(hm-command-timer-mode 1)

;;; init.el ends here
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(warning-suppress-log-types '((treesit))))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
