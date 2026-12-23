;;; init.el --- Single-file DWIM-centered setup -*- lexical-binding: t; -*-
;;;
;; Version: 0.3.0
;; Package-Requires: ((emacs "30.1"))
;; URL: https://github.com/luizalbertocviana/dwimacs
;;
;;; Commentary:
;; A modern vanilla Emacs configuration centered around dwim.
;;
;; Installation notes:
;; 1. Put this file at ~/.emacs.d/init.el.
;; 2. Start Emacs.  straight.el will bootstrap itself and install packages.
;;
;; The only custom global keybinding defined here is SPC SPC -> init-dwim.
;; All other actions are discovered by init-dwim providers at runtime.

;;; Code:

;;;; Early startup hygiene

(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)

(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 64 1024 1024)
                  gc-cons-percentage 0.1)
            (message "Emacs ready in %.2fs with %d garbage collections."
                     (float-time (time-subtract after-init-time before-init-time))
                     gcs-done)))

(setq read-process-output-max (* 1024 1024)
      inhibit-startup-screen t
      ring-bell-function #'ignore
      use-short-answers t
      sentence-end-double-space nil
      make-backup-files nil
      auto-save-default t
      create-lockfiles nil
      custom-file (expand-file-name "custom.el" user-emacs-directory))

(when (file-exists-p custom-file)
  (load custom-file nil 'nomessage))

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(global-display-line-numbers-mode 1)
(column-number-mode 1)
(save-place-mode 1)
(savehist-mode 1)
(recentf-mode 1)
(global-auto-revert-mode 1)
(tab-bar-mode -1)
(winner-mode 1)

(setq-default indent-tabs-mode nil
              tab-width 4
              fill-column 80)

;;;; straight.el + use-package

(defvar bootstrap-version)
(let ((bootstrap-file
       (expand-file-name "straight/repos/straight.el/bootstrap.el" user-emacs-directory))
      (bootstrap-version 7))
  (unless (file-exists-p bootstrap-file)
    (with-current-buffer
        (url-retrieve-synchronously
         "https://raw.githubusercontent.com/radian-software/straight.el/develop/install.el"
         'silent 'inhibit-cookies)
      (goto-char (point-max))
      (eval-print-last-sexp)))
  (load bootstrap-file nil 'nomessage))

(straight-use-package 'use-package)
(setq straight-use-package-by-default t
      use-package-always-defer t
      use-package-expand-minimally t)

(require 'use-package)

;;;; Completion stack used by init-dwim's completing-read UI

(use-package no-littering
  :demand t)

(use-package vertico
  :demand t
  :custom
  (vertico-cycle t)
  (vertico-resize t)
  :init
  (vertico-mode 1))

(use-package orderless
  :demand t
  :custom
  (orderless-matching-styles '(orderless-literal orderless-regexp orderless-initialism))
  (completion-styles '(orderless basic))
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles partial-completion)))))

(use-package marginalia
  :demand t
  :init
  (marginalia-mode 1))

(use-package consult
  :demand t
  :custom
  (consult-preview-key '(:debounce 0.25 any)))

(use-package embark
  :defer t
  :init
  ;; Show Embark key bindings in a nice help buffer
  (setq prefix-help-command #'embark-prefix-help-command)
  ;; Make sure embark-act works nicely inside the minibuffer
  :bind (:map minibuffer-local-map
              ("C-." . embark-act)))  ;; Same key inside minibuffer

(use-package embark-consult
  :demand t)

(use-package which-key
  :demand t
  :custom
  (which-key-idle-delay 0.5)
  :init
  (which-key-mode 1))

;;;; Editing foundation

(use-package evil
  :demand t
  :init
  (setq evil-want-integration t
        evil-want-keybinding nil
        evil-want-C-u-scroll t
        evil-respect-visual-line-mode t
        evil-want-C-i-jump nil
        evil-undo-system 'undo-redo)
  :config
  (evil-mode 1)
  (define-key evil-emacs-state-map (kbd "h") #'evil-backward-char)
  (define-key evil-emacs-state-map (kbd "j") #'evil-next-line)
  (define-key evil-emacs-state-map (kbd "k") #'evil-previous-line)
  (define-key evil-emacs-state-map (kbd "l") #'evil-forward-char))

(use-package evil-surround
  :after evil
  :demand t
  :config
  (global-evil-surround-mode 1))

(use-package corfu
  :demand t
  :custom
  (corfu-auto t)
  (corfu-cycle t)
  (corfu-preview-current nil)
  :init
  (global-corfu-mode 1))

(use-package cape
  :after corfu
  :init
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-dabbrev))

(use-package yasnippet
  :demand t
  :config
  (yas-global-mode 1))

(use-package yasnippet-snippets
  :after yasnippet)

(use-package smartparens
  :hook ((prog-mode markdown-mode org-mode) . smartparens-mode))

(use-package expand-region
  :defer t)

;;;; Projects, files, version control, and search providers

(use-package projectile
  :demand t
  :custom
  (projectile-completion-system 'default)
  (projectile-project-search-path '("~/src" "~/work" "~/projects" "~/git"))
  :config
  (projectile-mode 1))

(use-package magit
  :defer t)

(use-package git-gutter
  :demand t
  :config
  (global-git-gutter-mode 1))

(use-package ripgrep
  :defer t)

(use-package rg
  :after ripgrep)

;;;; Programming providers: LSP/Eglot, diagnostics, formatting, REPL-ish tools

(use-package eglot
  :straight nil
  :defer t
  :custom
  (eglot-autoshutdown t)
  (eglot-confirm-server-initiated-edits nil))

(use-package flymake
  :straight nil
  :ensure nil
  :hook ((emacs-lisp-mode . flymake-mode)
         (prog-mode . flymake-mode))
  :custom
  (flymake-no-changes-timeout 0.5)
  (flymake-start-on-flymake-mode t)
  (flymake-start-on-save-buffer t))

(use-package eldoc
  :straight nil
  :ensure nil
  :config
  (global-eldoc-mode 1))

(use-package apheleia
  :demand t
  :config
  (apheleia-global-mode 1))

(use-package format-all
  :defer t)

(use-package highlight-symbol
  :hook (prog-mode . highlight-symbol-mode))

(use-package tree-sitter-langs
  :if (fboundp 'global-tree-sitter-mode)
  :config
  (global-tree-sitter-mode 1)
  (add-hook 'tree-sitter-after-on-hook #'tree-sitter-hl-mode))

;; Language/provider integrations that init-dwim can discover when relevant.
(use-package cider :defer t)

(use-package sly
  :defer t
  :config
  (setq inferior-lisp-program "sbcl"))

;; Optional contribs surfaced by the Common Lisp provider.
(use-package sly-asdf  :after sly :config (add-to-list 'sly-contribs 'sly-asdf 'append))
(use-package sly-quicklisp :after sly :config (add-to-list 'sly-contribs 'sly-quicklisp 'append))
(use-package sly-macrostep :after sly :config (add-to-list 'sly-contribs 'sly-macrostep 'append))
(use-package sly-repl-ansi-color :after sly :config (add-to-list 'sly-contribs 'sly-repl-ansi-color 'append))
(use-package sly-named-readtables :after sly :config (add-to-list 'sly-contribs 'sly-named-readtables 'append))

;; Make .asd files Lisp buffers so the provider (and SLY) apply to them.
(add-to-list 'auto-mode-alist '("\\.asd\\'" . lisp-mode))

(use-package pytest :defer t)
(use-package jest-test-mode :defer t)
(use-package go-mode :defer t)
(use-package rust-mode :defer t)
(use-package typescript-mode :defer t)
(use-package json-mode :defer t)
(use-package yaml-mode :defer t)
(use-package dockerfile-mode :defer t)
(use-package clojure-mode :defer t)

;; Optional editing enhancements surfaced by DWIM providers.
(use-package wgrep :defer t)
(use-package wgrep-ag :after wgrep)
(use-package dap-mode :defer t)
(use-package vundo :defer t)

;;;; Text, Org, Markdown, spelling, and export providers

(use-package org
  :straight nil
  :defer t
  :init
  (setq org-directory (expand-file-name "org" user-emacs-directory))
  :custom
  (org-default-notes-file (expand-file-name "inbox.org" org-directory))
  (org-log-done 'time)
  (org-startup-indented t)
  (org-hide-emphasis-markers t)
  (org-capture-templates
   '(("t" "Task" entry (file+headline org-default-notes-file "Tasks")
      "* TODO %?\n  %U\n  %a")
     ("n" "Note" entry (file+headline org-default-notes-file "Notes")
      "* %?\n  %U\n  %a"))))

;; In your init
(use-package evil-org
  :after org
  :hook (org-mode . evil-org-mode)
  :config
  (evil-org-set-key-theme '(navigation insert textobjects additional calendar))
  ;; For agenda
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

(use-package org-modern
  :after org
  :hook (org-mode . org-modern-mode))

(use-package markdown-mode
  :mode (("README\\.md\\'" . gfm-mode)
         ("\\.md\\'" . markdown-mode)
         ("\\.markdown\\'" . markdown-mode)))

(use-package markdown-toc
  :after markdown-mode)

(use-package grip-mode
  :after markdown-mode)

(use-package langtool
  :defer t
  :custom
  (langtool-default-language "en-US"))

(use-package writeroom-mode
  :defer t)

;;;; Dired, diff, merge-conflict, shell, and terminal providers

(use-package dired
  :straight nil
  :defer t
  :custom
  (dired-kill-when-opening-new-dired-buffer t)
  (dired-dwim-target t)
  (dired-recursive-copies 'always)
  (dired-recursive-deletes 'top)
  (dired-listing-switches "-al --group-directories-first")
  :config
  (evil-set-initial-state 'dired-mode 'emacs)
  (define-key dired-mode-map [remap evil-backward-char] 'dired-up-directory)
  (define-key dired-mode-map [remap evil-forward-char] 'dired-find-file)
  (define-key dired-mode-map [remap evil-previous-line] 'dired-previous-line)
  (define-key dired-mode-map [remap evil-next-line] 'dired-next-line))

(use-package diredfl
  :hook (dired-mode . diredfl-mode))

(use-package diff-mode
  :straight nil
  :defer t)

(use-package smerge-mode
  :straight nil
  :defer t)

(use-package eat
  :defer t
  :init
  (setq eshell-visual-commands nil)
  (setq eat-term-name "xterm")
  (add-hook 'eshell-load-hook #'eat-eshell-mode))

;;;; AI provider backends

(use-package gptel
  :defer t
  :custom
  (gptel-default-mode 'org-mode))

(use-package ellama
  :defer t)

;; Nice dark theme
(use-package doom-themes
  :straight t
  :demand t
  :init
  ;; Prevent Emacs from asking whether the theme is safe.
  (setq custom-safe-themes t)
  :config
  (setq doom-themes-enable-bold t
        doom-themes-enable-italic t)

  ;; Disable any already-enabled theme before loading this one.
  (mapc #'disable-theme custom-enabled-themes)

  (load-theme 'doom-one t)

  ;; Optional org tweaks.
  (doom-themes-org-config))

;; Good modeline
(use-package doom-modeline
  :straight t
  :hook (after-init . doom-modeline-mode)
  :custom
  (doom-modeline-height 28)
  (doom-modeline-bar-width 4)
  (doom-modeline-icon t)
  (doom-modeline-major-mode-icon t)
  (doom-modeline-major-mode-color-icon t)
  (doom-modeline-buffer-file-name-style 'truncate-upto-project)
  (doom-modeline-project-detection 'project)
  (doom-modeline-enable-word-count t)
  (doom-modeline-buffer-encoding nil)
  (doom-modeline-vcs-max-length 24))

(use-package restclient
  :defer t
  :mode ("\\.http\\'" . restclient-mode))

(use-package olivetti
  :defer t
  :custom
  (olivetti-body-width 88))

(use-package package-lint
  :defer t)

(use-package inf-ruby :defer t)
(use-package rspec-mode :defer t)

(use-package hide-mode-line :defer t)

(use-package pyvenv :defer t)
(use-package consult-git-log-grep :defer t)

;; csv / tsv editing
(use-package csv-mode
  :defer t
  :mode (("\\.csv\\'" . csv-mode)
         ("\\.tsv\\'" . tsv-mode))
  :custom
  ;; Accept the separators you actually use.
  (csv-separators '("," "\t" ";" "|"))
  :hook
  ;; Try to detect the delimiter when opening a file.
  (csv-mode . csv-guess-set-separator)
  ;; Keep fields aligned so tables are easier to read.
  (csv-mode . csv-align-mode))

(use-package dumb-jump
  :demand t
  :custom
  (dumb-jump-prefer-searcher 'rg)
  (xref-show-definitions-function #'consult-xref)
  (xref-show-xrefs-function       #'consult-xref)
  :config
  ;; Register as xref backend — lowest priority so Eglot wins when active.
  (add-hook 'xref-backend-functions #'dumb-jump-xref-activate))

(use-package flash
  :commands (flash-jump flash-jump-continue
                        flash-treesitter)
  :custom
  (flash-multi-window t)
  (flash-char-jump-labels t)
  (flash-autojump t)
  (flash-labels "asdflkjhg")
  :init
  ;; Evil integration (simple setup)
  (with-eval-after-load 'evil
    (require 'flash-evil)
    (flash-evil-setup t))  ; t = also set up f/t/F/T char motions
  :config
  ;; Search integration (labels during C-s, /, ?)
  (require 'flash-isearch)
  (flash-isearch-mode 1)
  (define-key evil-normal-state-map (kbd "s") #'flash-jump)
  (define-key evil-emacs-state-map (kbd "s") #'flash-jump))

(use-package deadgrep
  :defer t
  :config
  (evil-set-initial-state 'deadgrep-mode 'emacs))

(require 'cl-lib)
(require 'subr-x)
(require 'thingatpt)
(require 'url-util nil t)
(require 'project nil t)
(require 'json)
(require 'color)
(require 'compile)
(require 'seq)

(defgroup init-dwim nil
  "Context-aware Do What I Mean command."
  :group 'convenience
  :prefix "init-dwim-")

(defcustom init-dwim-max-candidates nil
  "Maximum number of action candidates shown by `init-dwim'.
If nil, show all collected candidates."
  :type '(choice (const :tag "No limit" nil)
                 (integer :tag "Maximum candidates"))
  :group 'init-dwim)

(defcustom init-dwim-include-low-confidence-actions t
  "Whether `init-dwim' should include lower-confidence fallback actions.
When nil, providers should prefer only actions that are strongly related to
the current context."
  :type 'boolean
  :group 'init-dwim)

(defcustom init-dwim-completion-backend 'completing-read
  "Completion backend used by `init-dwim'.

Supported values are:

- `completing-read': always use built-in `completing-read'.
- `consult-if-available': use Consult internals when available, otherwise
  fall back to `completing-read'.

Most Doom users should leave this as `completing-read', because Doom's active
completion UI, such as Vertico, Ivy, or Helm, usually enhances
`completing-read' automatically."
  :type '(choice (const :tag "completing-read" completing-read)
                 (const :tag "Consult if available" consult-if-available))
  :group 'init-dwim)

(defcustom init-dwim-disabled-providers nil
  "List of provider symbols disabled by `init-dwim'.
Provider symbols are compared against entries in `init-dwim-providers'."
  :type '(repeat symbol)
  :group 'init-dwim)

(defcustom init-dwim-project-notes-file "notes.org"
  "Project-relative notes file opened by the project notes action.
If nil, no project notes action is offered."
  :type '(choice (const :tag "Disabled" nil)
                 (string :tag "Project-relative file path"))
  :group 'init-dwim)

(defcustom init-dwim-debug-buffer-name "*init-dwim-debug*"
  "Name of the debug buffer used by `init-dwim-explain'."
  :type 'string
  :group 'init-dwim)

(defcustom init-dwim-ai-system-prompt
  "You are a helpful coding assistant. Be concise."
  "System prompt used by `init-dwim-ai-provider' when sending text to an AI backend."
  :type 'string
  :group 'init-dwim)

(defcustom init-dwim-extra-inbox-file
  (expand-file-name "inbox.org" org-directory)
  "Org file used by extra DWIM quick note actions."
  :type 'file
  :group 'init-dwim)

(defcustom init-dwim-issue-tracker-url-format nil
  "Format string (one %s) for tracker keys such as PROJ-123, or nil."
  :type '(choice (const :tag "Disabled" nil) string)
  :group 'init-dwim)

(defcustom init-dwim-web-search-url "https://duckduckgo.com/?q=%s"
  "Format string (one %s) used to search the web for diagnostics."
  :type 'string
  :group 'init-dwim)

(defcustom init-dwim-conventional-commit-types
  '("feat" "fix" "docs" "style" "refactor" "perf" "test" "build" "ci" "chore" "revert")
  "Types offered by the commit-message provider."
  :type '(repeat string)
  :group 'init-dwim)

(defvar init-dwim-debug-mode nil
  "Non-nil means record debug information while collecting actions.")

(defvar init-dwim--last-debug-log nil
  "Internal list of debug messages for the last `init-dwim' collection.")

(defun init-dwim-debug-mode (&optional arg)
  "Toggle `init-dwim' debug logging.

With prefix ARG, enable debug logging if ARG is positive, otherwise disable it.
This is a global toggle used by `init-dwim-explain'."
  (interactive "P")
  (setq init-dwim-debug-mode
        (if arg
            (> (prefix-numeric-value arg) 0)
          (not init-dwim-debug-mode)))
  (message "init-dwim debug mode %s"
           (if init-dwim-debug-mode "enabled" "disabled")))

(defun init-dwim--log (fmt &rest args)
  "Record a debug message FMT with ARGS when debugging is enabled."
  (when init-dwim-debug-mode
    (push (apply #'format fmt args) init-dwim--last-debug-log)))

(defun init-dwim--call-safely (fn &rest args)
  "Call FN with ARGS and return nil on error.
Errors are recorded in the debug log."
  (condition-case err
      (apply fn args)
    (error
     (init-dwim--log "Error in %S: %S" fn err)
     nil)))

(defun init-dwim-make-action (&rest plist)
  "Create a `init-dwim' action from PLIST.

Recognized keys are:

:title        Human-readable action title. Required.
:description  Short description. Optional.
:category     Category string. Optional.
:priority     Numeric priority. Higher means more relevant. Optional.
:predicate    Zero-argument function checked during collection. Optional.
:action       Zero-argument callable action. Required.
:provider     Provider symbol or function. Usually added automatically.
:confidence   Symbol describing confidence, such as `high', `medium', `low'.

The returned value is a plist."
  (unless (stringp (plist-get plist :title))
    (error "An init-dwim action requires string :title"))
  (unless (functionp (plist-get plist :action))
    (error "An init-dwim action requires callable :action"))
  (unless (plist-member plist :priority)
    (setq plist (plist-put plist :priority 0)))
  (unless (plist-member plist :category)
    (setq plist (plist-put plist :category "General")))
  (unless (plist-member plist :description)
    (setq plist (plist-put plist :description "")))
  (unless (plist-member plist :confidence)
    (setq plist (plist-put plist :confidence 'high)))
  plist)

(defun init-dwim-action-title (action)
  "Return ACTION title."
  (plist-get action :title))

(defun init-dwim-action-description (action)
  "Return ACTION description."
  (plist-get action :description))

(defun init-dwim-action-category (action)
  "Return ACTION category."
  (plist-get action :category))

(defun init-dwim-action-priority (action)
  "Return ACTION priority."
  (or (plist-get action :priority) 0))

(defun init-dwim-action-provider (action)
  "Return ACTION provider."
  (plist-get action :provider))

(defun init-dwim-action-confidence (action)
  "Return ACTION confidence."
  (or (plist-get action :confidence) 'high))

(defun init-dwim-action-valid-p (action)
  "Return non-nil if ACTION has the minimum valid shape."
  (and (listp action)
       (stringp (plist-get action :title))
       (functionp (plist-get action :action))))

(defun init-dwim-action-applicable-p (action)
  "Return non-nil if ACTION should be offered in the current context."
  (let ((pred (plist-get action :predicate))
        (confidence (init-dwim-action-confidence action)))
    (and
     (init-dwim-action-valid-p action)
     (or init-dwim-include-low-confidence-actions
         (not (eq confidence 'low)))
     (or (null pred)
         (and (functionp pred)
              (init-dwim--call-safely pred))))))

(defvar init-dwim-providers nil
  "List of provider functions used by `init-dwim'.

Each provider is called with no arguments and should return a list of action
plists created by `init-dwim-make-action'.  A provider may return nil when it
has no relevant actions for the current context.")

(defvar-local init-dwim--saved-mode-line nil
  "Saved mode-line-format used by the Focus provider toggle.")

(defun init-dwim-provider-enabled-p (provider)
  "Return non-nil if PROVIDER is enabled."
  (not (memq provider init-dwim-disabled-providers)))

(defun init-dwim-collect-actions ()
  "Collect applicable `init-dwim' actions from all enabled providers.

A broken provider is isolated and recorded in the debug log; it never prevents
the command from showing actions from other providers."
  (setq init-dwim--last-debug-log nil)
  (init-dwim--log "Collecting actions in buffer %S, mode %S"
                  (buffer-name) major-mode)
  (let (actions)
    (dolist (provider init-dwim-providers)
      (if (not (init-dwim-provider-enabled-p provider))
          (init-dwim--log "Provider disabled: %S" provider)
        (let ((raw (condition-case err
                       (funcall provider)
                     (error
                      (init-dwim--log "Provider %S failed: %S" provider err)
                      nil))))
          (init-dwim--log "Provider %S returned %d raw action(s)"
                          provider (length raw))
          (dolist (action raw)
            (cond
             ((not (init-dwim-action-valid-p action))
              (init-dwim--log "Rejected invalid action from %S: %S"
                              provider action))
             ((not (init-dwim-action-applicable-p action))
              (init-dwim--log "Rejected inapplicable action: %s"
                              (init-dwim-action-title action)))
             (t
              (unless (plist-member action :provider)
                (setq action (plist-put action :provider provider)))
              (push action actions)))))))
    (let ((sorted (init-dwim-sort-actions actions)))
      (if init-dwim-max-candidates
          (seq-take sorted init-dwim-max-candidates)
        sorted))))

(defun init-dwim-sort-actions (actions)
  "Sort ACTIONS by priority, category, and title.

Higher priority actions are placed first.  Ties are sorted alphabetically by
category and title for stable, predictable display."
  (sort (copy-sequence actions)
        (lambda (a b)
          (let ((pa (init-dwim-action-priority a))
                (pb (init-dwim-action-priority b)))
            (if (/= pa pb)
                (> pa pb)
              (let ((ca (init-dwim-action-category a))
                    (cb (init-dwim-action-category b)))
                (if (not (string= ca cb))
                    (string< ca cb)
                  (string< (init-dwim-action-title a)
                           (init-dwim-action-title b)))))))))

(defun init-dwim--display-string (action)
  "Return display string for ACTION."
  (format "%-16s  %s"
          (init-dwim-action-category action)
          (init-dwim-action-title action)))

(defun init-dwim-read-action (actions)
  "Read one action from ACTIONS using the configured completion backend.

Returns the selected action plist if the input matched a candidate, or the
raw input string if it did not.  The latter case is handled by the caller."
  (unless actions
    (user-error "No relevant init-dwim actions found"))
  (let* ((table (cl-loop for action in actions
                         collect (cons (init-dwim--display-string action)
                                       action)))
         (max-candidate-width
          (apply #'max
                 (mapcar (lambda (cell)
                           (string-width (car cell)))
                         table)))
         (metadata
          `(metadata
            (category . init-dwim-action)
            (annotation-function
             . ,(lambda (candidate)
                  (let* ((action (cdr (assoc candidate table)))
                         (desc (and action
                                    (init-dwim-action-description action))))
                    (if (and desc (not (string-empty-p desc)))
                        (let* ((padding-width
                                (+ 2 (- max-candidate-width
                                        (string-width candidate))))
                               (padding
                                (make-string (max 1 padding-width) ?\s)))
                          (propertize
                           (concat padding "— " desc)
                           'face 'completions-annotations))
                      "")))))))
    (let ((result
           (cond
            ((and (eq init-dwim-completion-backend 'consult-if-available)
                  (fboundp 'consult--read))
             (funcall 'consult--read
                      (lambda (str pred action)
                        (if (eq action 'metadata)
                            metadata
                          (complete-with-action
                           action
                           (mapcar #'car table)
                           str pred)))
                      :prompt "Do what? "
                      :require-match nil
                      :sort nil))
            (t
             (completing-read
              "Do what? "
              (lambda (str pred action)
                (if (eq action 'metadata)
                    metadata
                  (complete-with-action
                   action
                   (mapcar #'car table)
                   str pred)))
              nil nil)))))
      (or (cdr (assoc result table))
          result))))

(defun init-dwim-execute-action (action)
  "Execute ACTION."
  (unless (init-dwim-action-valid-p action)
    (user-error "Invalid init-dwim action"))
  (let ((fn (plist-get action :action)))
    (init-dwim--log "Executing action: %s" (init-dwim-action-title action))
    (funcall fn)))

(defun init-dwim-with-string (input)
  "Prompt the user for what to do with the raw string INPUT.

Called when the user confirms text in the DWIM picker that matched no action.
Presents context-sensitive options based on what INPUT appears to be."
  (when (and input (not (string-empty-p (string-trim input))))
    (let* ((trimmed    (string-trim input))
           (expanded   (expand-file-name trimmed))
           (is-file    (file-exists-p expanded))
           (is-url     (url-type (url-generic-parse-url trimmed)))
           (is-symbol  (intern-soft trimmed))
           (is-word    (not (string-match-p "[[:space:]]" trimmed)))
           (ai-only    (not (or is-file is-url is-symbol)))
           (options
            (delq nil
                  (list
                   (when is-url
                     (cons "Browse URL"
                           (let ((u trimmed))
                             (lambda () (browse-url u)))))
                   (when is-file
                     (cons "Find file"
                           (let ((f expanded))
                             (lambda () (find-file f)))))
                   (when (or is-symbol is-word)
                     (cons "Look up (symbol / man / info)"
                           (let ((sym is-symbol)
                                 (word trimmed))
                             (lambda ()
                               (cond
                                (sym (describe-symbol sym))
                                ((executable-find word) (man word))
                                (t (info word)))))))
                   (cons "Copy to kill ring"
                         (let ((s trimmed))
                           (lambda ()
                             (kill-new s)
                             (message "Copied: %s" s))))
                   (cons "Run as shell command"
                         (let ((cmd trimmed))
                           (lambda () (compile cmd))))
                   (when (and (init-dwim--gptel-available-p) ai-only)
                     (cons "Ask AI"
                           (let ((cmd trimmed))
                             (lambda ()
                               (let* ((context (or (init-dwim--gptel-region-text)
                                                   (init-dwim--gptel-defun-text)
                                                   (init-dwim--gptel-context-around-point)))
                                      (mode-hint (format "[Buffer: %s, Mode: %s]\n"
                                                         (buffer-name) major-mode))
                                      (prompt (concat mode-hint cmd
                                                      (when context
                                                        (format "\n\nContext:\n%s" context)))))
                                 (init-dwim--gptel-request-to-buffer
                                  init-dwim-ai-system-prompt prompt)))))))))
           (choice (completing-read
                    (format "Do what with \"%s\"? " trimmed)
                    (mapcar #'car options) nil t)))
      (when-let ((fn (cdr (assoc choice options))))
        (funcall fn)))))

;;;###autoload
(defun init-dwim ()
  "Inspect the current context and offer relevant actions.

The command checks active region, URL at point, file path at point, symbol at
point, Org headings, programming buffers, text/Markdown buffers, Dired, Magit,
and project context.  Optional packages are integrated only when available.

If the user's input matches no action, it is passed to `compile' directly,
treating it as a shell command."
  (interactive)
  (let ((result (init-dwim-read-action
                 (init-dwim-collect-actions))))
    (cond
     ((init-dwim-action-valid-p result)
      (init-dwim-execute-action result))
     ((and (stringp result) (not (string-empty-p (string-trim result))))
      (init-dwim-with-string result))
     (t
      nil))))

;;;###autoload
(defun init-dwim-explain ()
  "Collect actions and show a debug explanation buffer.

This helps users and provider authors understand why candidates appeared or
were rejected."
  (interactive)
  (let ((init-dwim-debug-mode t))
    (init-dwim-collect-actions))
  (with-current-buffer (get-buffer-create init-dwim-debug-buffer-name)
    (let ((inhibit-read-only t))
      (erase-buffer)
      (insert "init-dwim debug log\n\n")
      (dolist (line (reverse init-dwim--last-debug-log))
        (insert line "\n"))
      (special-mode))
    (pop-to-buffer (current-buffer))))

;;;###autoload
(defun init-dwim-for-category (category)
  "Run `init-dwim' filtered to actions in CATEGORY.

When called interactively, prompt for a category from the currently available
actions."
  (interactive
   (let* ((all (init-dwim-collect-actions))
          (cats (delete-dups (mapcar #'init-dwim-action-category all))))
     (list (completing-read "Category: " cats nil t))))
  (let* ((all (init-dwim-collect-actions))
         (filtered (seq-filter
                    (lambda (a) (string= (init-dwim-action-category a) category))
                    all)))
    (init-dwim-execute-action (init-dwim-read-action filtered))))

;;;; Helpers

(defun init-dwim--gptel-available-p ()
  "Return non-nil when gptel is usable (loaded and a backend configured)."
  (and (fboundp 'gptel-send)
       (fboundp 'gptel-request)
       (bound-and-true-p gptel-backend)))

(defun init-dwim--gptel-in-chat-p ()
  "Return non-nil when the current buffer is an active gptel chat buffer."
  (and (fboundp 'gptel-mode)
       (bound-and-true-p gptel-mode)))

(defun init-dwim--gptel-open-chat (name &optional system-prompt)
  "Pop to a gptel chat buffer named NAME, setting SYSTEM-PROMPT when given."
  (let ((buf (get-buffer-create name)))
    (with-current-buffer buf
      (org-mode)
      (unless (bound-and-true-p gptel-mode)
        (gptel-mode 1))
      (when system-prompt
        (setq-local gptel--system-message system-prompt))
      (goto-char (point-max)))
    (pop-to-buffer buf)
    buf))

(defun init-dwim--gptel-send-with-prompt (system-prompt user-text &optional buf-name)
  "Send USER-TEXT to the AI with SYSTEM-PROMPT as the system message.
Opens (or reuses) a chat buffer named BUF-NAME (default \"*gptel-dwim*\"),
inserts USER-TEXT and fires `gptel-send'."
  (let* ((name (or buf-name "*gptel-dwim*"))
         (buf  (init-dwim--gptel-open-chat name system-prompt)))
    (with-current-buffer buf
      (goto-char (point-max))
      (unless (bolp) (insert "\n"))
      (insert user-text "\n"))
    (with-current-buffer buf
      (gptel-send))))

(defun init-dwim--gptel-request-to-buffer (system-prompt prompt &optional result-buf-name)
  "Send PROMPT (with SYSTEM-PROMPT) via `gptel-request' and stream into a buffer.
The result buffer RESULT-BUF-NAME (default \"*gptel-result*\") is shown."
  (let* ((rname (or result-buf-name "*gptel-result*"))
         (rbuf  (get-buffer-create rname)))
    (with-current-buffer rbuf
      (unless (eq major-mode 'org-mode) (org-mode))
      (goto-char (point-max))
      (unless (bolp) (insert "\n")))
    (pop-to-buffer rbuf)
    (gptel-request prompt
                   :system system-prompt
                   :buffer rbuf
                   :position (with-current-buffer rbuf (point-max-marker))
                   :stream t)))

(defun init-dwim--gptel-region-text ()
  "Return the active region as a string, or nil."
  (when (use-region-p)
    (buffer-substring-no-properties (region-beginning) (region-end))))

(defun init-dwim--gptel-defun-text ()
  "Return the text of the defun at point, or nil."
  (save-excursion
    (beginning-of-defun)
    (let ((beg (point)))
      (end-of-defun)
      (buffer-substring-no-properties beg (point)))))

(defun init-dwim--gptel-context-around-point (&optional radius)
  "Return a string of text RADIUS chars around point (default 600)."
  (let ((r (or radius 600)))
    (buffer-substring-no-properties
     (max (point-min) (- (point) r))
     (min (point-max) (+ (point) r)))))

(defun init-dwim--gptel-staged-diff ()
  "Return the git staged diff for the current project, or nil."
  (when-let ((root (init-dwim--project-root)))
    (let ((diff (shell-command-to-string
                 (format "git -C %s diff --cached"
                         (shell-quote-argument root)))))
      (unless (string-empty-p (string-trim diff)) diff))))

(defun init-dwim--gptel-branch-log ()
  "Return a one-line git log for the current branch vs main/master."
  (when-let ((root (init-dwim--project-root)))
    (or (let ((s (shell-command-to-string
                  (format "git -C %s log main...HEAD --oneline 2>/dev/null"
                          (shell-quote-argument root)))))
          (unless (string-empty-p (string-trim s)) s))
        (let ((s (shell-command-to-string
                  (format "git -C %s log master...HEAD --oneline 2>/dev/null"
                          (shell-quote-argument root)))))
          (unless (string-empty-p (string-trim s)) s)))))

(defun init-dwim-extra--make-prettier-action (category &optional priority)
  "Return a `Format with prettier' action for CATEGORY at PRIORITY."
  (init-dwim-make-action
   :title "Format with prettier"
   :description "Format file with prettier or apheleia"
   :category category
   :priority (or priority 86)
   :predicate (lambda ()
                (and (init-dwim--buffer-file-p)
                     (or (executable-find "prettier")
                         (fboundp 'apheleia-format-buffer))))
   :action #'init-dwim-extra--prettier-format-file))

(defun init-dwim-extra--prettier-format-file ()
  "Format the current file with prettier or apheleia."
  (if (fboundp 'apheleia-format-buffer)
      (apheleia-format-buffer)
    (compile (format "prettier --write %s"
                     (shell-quote-argument (buffer-file-name))))))

(defun init-dwim--ibuffer-buffer-p ()
  "Return non-nil when the current buffer is an IBuffer buffer."
  (derived-mode-p 'ibuffer-mode))

(defun init-dwim--proced-buffer-p ()
  "Return non-nil when the current buffer is a proced buffer."
  (derived-mode-p 'proced-mode))

(defun init-dwim--vundo-buffer-p ()
  "Return non-nil when the current buffer is a vundo tree buffer."
  (derived-mode-p 'vundo-mode))

(defun init-dwim--compile-buffer-p ()
  "Return non-nil when inside a compilation-mode buffer."
  (derived-mode-p 'compilation-mode))

(defun init-dwim--eshell-buffer-p ()
  "Return non-nil when inside an Eshell buffer."
  (derived-mode-p 'eshell-mode))

(defun init-dwim--image-buffer-p ()
  "Return non-nil when the current buffer is displaying an image."
  (derived-mode-p 'image-mode))

(defun init-dwim--csv-mode-p ()
  "Return non-nil in CSV or TSV buffers."
  (or (derived-mode-p 'csv-mode)
      (and (buffer-file-name)
           (string-match-p "\\.csv\\'" (buffer-file-name)))))

(defun init-dwim--org-src-block-p ()
  "Return non-nil when point is inside or on an Org source block."
  (and (derived-mode-p 'org-mode)
       (org-in-src-block-p)))

(defun init-dwim-extra--append-org-note (heading body)
  "Append HEADING and BODY to `init-dwim-extra-inbox-file'."
  (make-directory (file-name-directory init-dwim-extra-inbox-file) t)
  (with-current-buffer (find-file-noselect init-dwim-extra-inbox-file)
    (goto-char (point-max))
    (unless (bolp) (insert "\n"))
    (insert "* " heading "\n")
    (insert "  " (format-time-string "[%Y-%m-%d %a %H:%M]") "\n")
    (when body
      (insert "\n" body "\n"))
    (save-buffer)))

(defun init-dwim-extra--docker-compose-file-p ()
  "Return non-nil when the project has a Docker Compose file."
  (init-dwim-extra--project-has-any-file-p "compose.yaml"
                                           "compose.yml"
                                           "docker-compose.yaml"
                                           "docker-compose.yml"))

(defun init-dwim-extra--eglot-managed-p ()
  "Return non-nil when current buffer is managed by Eglot."
  (and (featurep 'eglot)
       (fboundp 'eglot-managed-p)
       (eglot-managed-p)))

(defun init-dwim-extra--package-json-scripts ()
  "Return script names from package.json in the current project."
  (when-let ((json (init-dwim-extra--json-file-read "package.json")))
    (when-let ((scripts (alist-get 'scripts json)))
      (mapcar (lambda (cell) (symbol-name (car cell))) scripts))))

(defun init-dwim-extra--package-script-action (script &optional priority)
  "Create an action that runs package.json SCRIPT with the project's package manager."
  (let* ((manager (init-dwim-extra--js-package-manager))
         (command (format "%s run %s" manager (shell-quote-argument script))))
    (init-dwim-make-action
     :title (format "%s run %s" manager script)
     :description (format "Run package.json script: %s" script)
     :category "Project"
     :priority (or priority 74)
     :predicate (lambda () (executable-find manager))
     :action (lambda ()
               (init-dwim--run-in-project command)))))

(defun init-dwim-extra--project-file (file)
  "Return absolute path to FILE in the current project."
  (expand-file-name file (init-dwim--project-root)))

(defun init-dwim-extra--project-has-file-p (file)
  "Return non-nil when FILE exists in the current project."
  (file-exists-p (init-dwim-extra--project-file file)))

(defun init-dwim-extra--buffer-file-relative-name ()
  "Return current buffer file path relative to project root, or nil."
  (when-let ((file (buffer-file-name)))
    (file-relative-name file (init-dwim--project-root))))

(defun init-dwim-extra--json-file-read (file)
  "Read JSON FILE from project root and return an alist, or nil."
  (let ((path (init-dwim-extra--project-file file)))
    (when (file-readable-p path)
      (with-temp-buffer
        (insert-file-contents path)
        (let ((json-object-type 'alist)
              (json-array-type 'list)
              (json-key-type 'symbol))
          (json-read))))))

(defun init-dwim--gptel-buffer-p ()
  "Return non-nil when inside a gptel chat buffer."
  (and (fboundp 'gptel-mode)
       (bound-and-true-p gptel-mode)))

(defun init-dwim--python-mode-p ()
  "Return non-nil in Python buffers."
  (derived-mode-p 'python-mode 'python-ts-mode))

(defun init-dwim--sp-active-p ()
  "Return non-nil when smartparens-mode is active."
  (bound-and-true-p smartparens-mode))

(defun init-dwim--focus-mode-active-p ()
  "Return non-nil if any focus/writing mode is active."
  (or (and (boundp 'writeroom-mode) writeroom-mode)
      (and (boundp 'olivetti-mode) olivetti-mode)
      (and (boundp 'darkroom-mode) darkroom-mode)))

(defun init-dwim--eat-buffer-p ()
  "Return non-nil when inside an eat terminal buffer."
  (derived-mode-p 'eat-mode))

(defun init-dwim--restclient-mode-p ()
  "Return non-nil in restclient or verb buffers."
  (or (derived-mode-p 'restclient-mode)
      (derived-mode-p 'verb-mode)
      (and (init-dwim--buffer-file-p)
           (string-match-p "\\.http\\'" (buffer-file-name)))))

(defun init-dwim--elisp-mode-p ()
  "Return non-nil in Emacs Lisp buffers."
  (derived-mode-p 'emacs-lisp-mode 'lisp-interaction-mode))

(defun init-dwim--number-at-point ()
  "Return the number at point as a number, or nil."
  (number-at-point))

(defun init-dwim--number-bounds-at-point ()
  "Return bounds of number at point, or nil."
  (bounds-of-thing-at-point 'number))

(defun init-dwim--replace-number-at-point (n)
  "Replace the number at point with N."
  (when-let ((bounds (init-dwim--number-bounds-at-point)))
    (delete-region (car bounds) (cdr bounds))
    (insert (number-to-string n))))

(defun init-dwim--region-bounds ()
  "Return active region bounds as a cons cell, or nil."
  (when (use-region-p)
    (cons (region-beginning) (region-end))))

(defun init-dwim--region-string ()
  "Return active region string without text properties."
  (when-let ((bounds (init-dwim--region-bounds)))
    (buffer-substring-no-properties (car bounds) (cdr bounds))))

(defun init-dwim--symbol-string ()
  "Return symbol at point as a string, or nil."
  (let ((sym (thing-at-point 'symbol t)))
    (when (and sym (not (string-empty-p sym)))
      (substring-no-properties sym))))

(defun init-dwim--url-at-point ()
  "Return URL at point, or nil."
  (or (when (fboundp 'thing-at-point-url-at-point)
        (thing-at-point-url-at-point))
      (thing-at-point 'url t)))

(defun init-dwim--bounds-of-url-at-point ()
  "Return URL bounds at point, or nil."
  (bounds-of-thing-at-point 'url))

(defun init-dwim--clean-path (path)
  "Clean PATH extracted from point."
  (when path
    (string-trim path "[\"'`<({[]" "[\"'`>)}\n\t ]")))

(defun init-dwim--file-path-at-point ()
  "Return existing file path at point, or nil."
  (when-let* ((raw (or (thing-at-point 'filename t)
                       (thing-at-point 'word t)))
              (path (init-dwim--clean-path raw))
              (expanded (expand-file-name path default-directory)))
    (when (file-exists-p expanded)
      expanded)))

(defun init-dwim--project-root ()
  "Return current project root, falling back to `default-directory'.
Tries project.el, then Projectile, then `vc-root-dir', then
`default-directory' so callers always receive a usable directory."
  (or
   (when (and (fboundp 'project-current)
              (project-current nil))
     (expand-file-name
      (if (fboundp 'project-root)
          (project-root (project-current nil))
        (car (project-roots (project-current nil))))))
   (when (and (fboundp 'projectile-project-p)
              (ignore-errors (projectile-project-p))
              (fboundp 'projectile-project-root))
     (projectile-project-root))
   (when (fboundp 'vc-root-dir)
     (vc-root-dir))
   default-directory))

(defun init-dwim--project-detected-p ()
  "Return non-nil if the current buffer is inside a recognized project."
  (or
   (and (fboundp 'projectile-project-p)
        (ignore-errors (projectile-project-p)))
   (and (fboundp 'project-current)
        (project-current nil))
   (and (fboundp 'vc-root-dir)
        (vc-root-dir))))

(defun init-dwim--lsp-available-p ()
  "Return non-nil when LSP-style actions are available in this buffer."
  (or
   (and (boundp 'lsp-mode) lsp-mode)
   (and (fboundp 'eglot-current-server)
        (ignore-errors (eglot-current-server)))))

(defun init-dwim--format-region (beg end)
  "Format region from BEG to END using the best available formatter."
  (cond
   ((and (fboundp 'eglot-format) (ignore-errors (eglot-current-server)))
    (eglot-format beg end))
   ((and (boundp 'lsp-mode) lsp-mode (fboundp 'lsp-format-region))
    (lsp-format-region beg end))
   ((fboundp 'apheleia-format-region)
    (apheleia-format-region beg end))
   ((fboundp 'format-all-region)
    (format-all-region beg end))
   (t
    (indent-region beg end))))

(defun init-dwim--format-buffer ()
  "Format current buffer using the best available formatter."
  (cond
   ((and (fboundp 'eglot-format) (ignore-errors (eglot-current-server)))
    (eglot-format (point-min) (point-max)))
   ((and (boundp 'lsp-mode) lsp-mode (fboundp 'lsp-format-buffer))
    (lsp-format-buffer))
   ((fboundp 'apheleia-format-buffer)
    (apheleia-format-buffer))
   ((fboundp 'format-all-buffer)
    (format-all-buffer))
   (t
    (indent-region (point-min) (point-max)))))

(defun init-dwim--project-search (query)
  "Search current project for QUERY."
  (cond
   ((and (fboundp 'consult-ripgrep) (init-dwim--project-root))
    (consult-ripgrep (init-dwim--project-root) query))
   ((and (fboundp 'projectile-ripgrep) (init-dwim--project-root))
    (projectile-ripgrep query))
   ((and (fboundp 'projectile-grep) (init-dwim--project-root))
    (projectile-grep query))
   ((and (fboundp 'rgrep) (init-dwim--project-root))
    (rgrep query "*" (init-dwim--project-root)))
   (t
    (grep (read-shell-command "Grep command: "
                              (format "grep -RIn %s ."
                                      (shell-quote-argument query)))))))

(defun init-dwim--find-project-file ()
  "Find a file in the current project."
  (cond
   ((and (fboundp 'projectile-find-file) (init-dwim--project-root))
    (projectile-find-file))
   ((and (fboundp 'project-find-file) (project-current nil))
    (project-find-file))
   (t
    (call-interactively #'find-file))))

(defun init-dwim--switch-project ()
  "Switch project using Projectile or project.el."
  (cond
   ((fboundp 'projectile-switch-project)
    (projectile-switch-project))
   ((fboundp 'project-switch-project)
    (call-interactively #'project-switch-project))
   (t
    (user-error "No project switching command available"))))

(defun init-dwim--open-project-dired ()
  "Open current project root in Dired."
  (if-let ((root (init-dwim--project-root)))
      (dired root)
    (user-error "No project root found")))

(defun init-dwim--open-git-status (&optional dir)
  "Open Git status for DIR or current project."
  (let ((root (or dir (init-dwim--project-root) default-directory)))
    (cond
     ((fboundp 'magit-status)
      (magit-status root))
     ((fboundp 'vc-dir)
      (vc-dir root))
     (t
      (user-error "Neither Magit nor vc-dir is available")))))

(defun init-dwim--open-externally (path)
  "Open PATH externally using the platform's default handler."
  (cond
   ((fboundp 'browse-url-of-file)
    (browse-url-of-file path))
   ((eq system-type 'darwin)
    (start-process "init-dwim-open" nil "open" path))
   ((eq system-type 'windows-nt)
    (w32-shell-execute "open" path))
   ((executable-find "xdg-open")
    (start-process "init-dwim-open" nil "xdg-open" path))
   (t
    (user-error "No external opener available"))))

(defun init-dwim--replace-bounds-with (bounds text)
  "Replace BOUNDS with TEXT."
  (delete-region (car bounds) (cdr bounds))
  (insert text))

(defun init-dwim--fetch-url-title (url)
  "Fetch URL title synchronously and copy it to the kill ring.

This function uses a short timeout and performs minimal HTML title extraction."
  (unless (fboundp 'url-retrieve-synchronously)
    (user-error "url-retrieve-synchronously is unavailable"))
  (let ((buffer (url-retrieve-synchronously url t t 5)))
    (unless buffer
      (user-error "Could not retrieve URL"))
    (unwind-protect
        (with-current-buffer buffer
          (goto-char (point-min))
          (let ((case-fold-search t))
            (if (re-search-forward "<title[^>]*>\\([^<]+\\)</title>" nil t)
                (let ((title (string-trim
                              (replace-regexp-in-string
                               "[\n\t ]+" " "
                               (match-string-no-properties 1)))))
                  (kill-new title)
                  (message "Copied title: %s" title))
              (user-error "No title found"))))
      (kill-buffer buffer))))

(defun init-dwim--insert-markdown-link (url)
  "Replace URL at point with a Markdown link."
  (let* ((bounds (init-dwim--bounds-of-url-at-point))
         (title (read-string "Markdown link text: " url)))
    (if bounds
        (init-dwim--replace-bounds-with bounds (format "[%s](%s)" title url))
      (insert (format "[%s](%s)" title url)))))

(defun init-dwim--insert-org-link (url)
  "Replace URL at point with an Org link."
  (let* ((bounds (init-dwim--bounds-of-url-at-point))
         (title (read-string "Org link description: " url)))
    (if bounds
        (init-dwim--replace-bounds-with bounds (format "[[%s][%s]]" url title))
      (insert (format "[[%s][%s]]" url title)))))

(defun init-dwim--markdown-mode-p ()
  "Return non-nil if current buffer is a Markdown buffer."
  (or (derived-mode-p 'markdown-mode)
      (derived-mode-p 'gfm-mode)))

(defun init-dwim--text-like-mode-p ()
  "Return non-nil if current buffer is a text-like buffer."
  (and (derived-mode-p 'text-mode)
       (not (derived-mode-p 'org-mode))
       (not (derived-mode-p 'special-mode))))

;;; New helper: AI backend detection

(defun init-dwim--ai-available-p ()
  "Return non-nil if any AI backend is available."
  (or (fboundp 'gptel)
      (fboundp 'gptel-send)
      (fboundp 'ellama-ask-about)
      (and (boundp 'copilot-mode) copilot-mode)
      (fboundp 'chatgpt-shell-send-region)))

(defun init-dwim--ai-send-region (beg end &optional prompt)
  "Send region from BEG to END to the available AI backend, with optional PROMPT."
  (let ((text (buffer-substring-no-properties beg end)))
    (cond
     ((fboundp 'gptel-send)
      ;; gptel: open a dedicated chat buffer seeded with the region
      (let ((buf (get-buffer-create "*init-dwim-gptel*")))
        (with-current-buffer buf
          (unless (eq major-mode 'gptel-mode)
            (gptel-mode 1))
          (goto-char (point-max))
          (when prompt (insert prompt "\n"))
          (insert text))
        (pop-to-buffer buf)
        (when (fboundp 'gptel-send)
          (gptel-send))))
     ((fboundp 'ellama-ask-about)
      (ellama-ask-about text (or prompt "What does this code do?")))
     ((fboundp 'chatgpt-shell-send-region)
      (chatgpt-shell-send-region beg end))
     (t
      (user-error "No AI backend available")))))


(defun init-dwim--in-smerge-conflict-p ()
  "Return non-nil if point is inside a smerge conflict marker."
  (and (fboundp 'smerge-check)
       (ignore-errors (smerge-check 1))))

;;; New helper: buffer writable check

(defun init-dwim--buffer-file-p ()
  "Return non-nil if the current buffer is visiting a file."
  (buffer-file-name))

(defun init-dwim--json-mode-p ()
  "Return non-nil in JSON buffers."
  (or (derived-mode-p 'json-mode 'json-ts-mode)
      (and (init-dwim--buffer-file-p)
           (string-match-p "\\.json\\'" (buffer-file-name)))))

(defun init-dwim--yaml-mode-p ()
  "Return non-nil in YAML buffers."
  (or (derived-mode-p 'yaml-mode 'yaml-ts-mode)
      (and (init-dwim--buffer-file-p)
           (string-match-p "\\.ya?ml\\'" (buffer-file-name)))))

(defun init-dwim--json-path-at-point ()
  "Return a simple dot-notation JSON path for the key at point, or nil.
Walks up by counting matching braces/brackets — best-effort, not a parser."
  (save-excursion
    (let ((keys '()))
      (condition-case nil
          (progn
            (while t
              (backward-up-list)
              (let ((ch (char-after)))
                (cond
                 ((eq ch ?\{)
                  ;; look backward for the key that opened this object value
                  (save-excursion
                    (backward-sexp)
                    (when (looking-at "\"\\([^\"]+\\)\"")
                      (push (match-string 1) keys))))
                 ((eq ch ?\[)
                  (push "[]" keys))))))
        (scan-error nil))
      (when keys
        (string-join (nreverse keys) ".")))))

;;; New helpers: project file, run-in-project, mode predicates

(defun init-dwim-extra--project-has-any-file-p (&rest files)
  "Return non-nil when ANY of FILES exists in the current project root."
  (cl-some #'init-dwim-extra--project-has-file-p files))

(defun init-dwim--project-compilation-buffer-name (mode project-root command)
  "Return a unique compilation buffer name."
  (let* ((project-name
          (file-name-nondirectory
           (directory-file-name project-root)))
         (project-id
          (substring (secure-hash 'sha1 project-root) 0 8))
         (command-name
          command))
    (generate-new-buffer-name
     (format "*dwimacs: %s [%s] %s*"
             project-name
             project-id
             command-name))))

(defun init-dwim--run-in-project (command &optional async)
  "Run COMMAND from the current project root.
If ASYNC is non-nil use `async-shell-command', otherwise use `compile'."
  (let* ((default-directory (init-dwim--project-root))
         (compilation-buffer-name-function
          (lambda (mode)
            (init-dwim--project-compilation-buffer-name
             mode default-directory command))))
    (if async
        (async-shell-command command)
      (compile command))))

(defun init-dwim--clojure-mode-p ()
  "Return non-nil in Clojure buffers."
  (derived-mode-p 'clojure-mode 'clojurescript-mode 'clojurec-mode
                  'clojure-ts-mode))

(defun init-dwim--common-lisp-mode-p ()
  "Return non-nil in Common Lisp buffers."
  (derived-mode-p 'lisp-mode 'sly-mrepl-mode))

(defun init-dwim--rust-mode-p ()
  "Return non-nil in Rust buffers."
  (derived-mode-p 'rust-mode 'rust-ts-mode))

(defun init-dwim--go-mode-p ()
  "Return non-nil in Go buffers."
  (derived-mode-p 'go-mode 'go-ts-mode))

(defun init-dwim--typescript-mode-p ()
  "Return non-nil in TypeScript buffers."
  (derived-mode-p 'typescript-mode 'typescript-ts-mode 'tsx-ts-mode))

(defun init-dwim--javascript-mode-p ()
  "Return non-nil in JavaScript buffers (but not TypeScript)."
  (and (derived-mode-p 'js-mode 'js-ts-mode 'js2-mode)
       (not (init-dwim--typescript-mode-p))))

(defun init-dwim--ruby-mode-p ()
  "Return non-nil in Ruby buffers."
  (derived-mode-p 'ruby-mode 'ruby-ts-mode))

(defun init-dwim--sh-mode-p ()
  "Return non-nil in shell-script buffers."
  (derived-mode-p 'sh-mode 'bash-ts-mode))

(defun init-dwim--eww-buffer-p ()
  "Return non-nil when the current buffer is an EWW browser buffer."
  (derived-mode-p 'eww-mode))

(defun init-dwim--info-buffer-p ()
  "Return non-nil when the current buffer is an Info buffer."
  (derived-mode-p 'Info-mode))

(defun init-dwim--dap-session-active-p ()
  "Return non-nil when a DAP debug session is running."
  (and (featurep 'dap-mode)
       (fboundp 'dap--cur-session)
       (dap--cur-session)))

(defun init-dwim--occur-buffer-p ()
  "Return non-nil when the current buffer is an Occur results buffer."
  (derived-mode-p 'occur-mode))

(defun init-dwim--man-buffer-p ()
  "Return non-nil when the current buffer is a Man or WoMan buffer."
  (or (derived-mode-p 'Man-mode)
      (derived-mode-p 'woman-mode)))

(defun init-dwim--markdown-table-p ()
  "Return non-nil when point is inside a Markdown table."
  (and (init-dwim--markdown-mode-p)
       (save-excursion
         (beginning-of-line)
         (looking-at-p "[ \t]*|"))))

(defun init-dwim--tramp-buffer-p ()
  "Return non-nil when the current buffer is visiting a remote file via TRAMP."
  (and (fboundp 'file-remote-p)
       (file-remote-p default-directory)))

(defun init-dwim--match-at-point (regexp)
  "Return (BEG END TEXT) of a REGEXP match on this line that contains point."
  (save-excursion
    (let ((pt (point)) (eol (line-end-position)) result)
      (beginning-of-line)
      (while (and (not result) (re-search-forward regexp eol t))
        (when (and (<= (match-beginning 0) pt) (<= pt (match-end 0)))
          (setq result (list (match-beginning 0) (match-end 0)
                             (match-string-no-properties 0)))))
      result)))

(defun init-dwim--replace-span (beg end text)
  "Replace BEG..END with TEXT."
  (goto-char beg)
  (delete-region beg end)
  (insert text))

(defun init-dwim--local-project-root ()
  "Return the project root for local buffers, nil for remote ones."
  (and (not (file-remote-p default-directory))
       (init-dwim--project-root)))

(defun init-dwim--git-output (&rest args)
  "Run git with ARGS in the project root; return trimmed stdout or nil."
  (when-let ((dir (init-dwim--local-project-root)))
    (let ((default-directory dir))
      (ignore-errors
        (with-temp-buffer
          (when (zerop (apply #'process-file "git" nil (list t nil) nil args))
            (let ((s (string-trim (buffer-string))))
              (unless (string-empty-p s) s))))))))

(defun init-dwim--git-branch ()
  "Return current branch name, \"HEAD\" if detached, or nil."
  (init-dwim--git-output "rev-parse" "--abbrev-ref" "HEAD"))

;;; Remote / forge info (cached for 60 s per project)

(defvar init-dwim--git-remote-cache (make-hash-table :test 'equal))

(defun init-dwim--git-parse-remote-url (url)
  "Parse git remote URL into a plist (:host :path :base :kind), or nil."
  (when (string-match
         "\\`\\(?:[a-zA-Z+]+://\\)?\\(?:[^@/]+@\\)?\\([^:/]+\\)\\(?::[0-9]+\\)?[:/]\\(.+?\\)\\(?:\\.git\\)?/?\\'"
         url)
    (let ((host (match-string 1 url))
          (path (match-string 2 url)))
      (list :host host :path path
            :base (format "https://%s/%s" host path)
            :kind (cond ((string-match-p "gitlab" host) 'gitlab)
                        ((string-match-p "bitbucket" host) 'bitbucket)
                        (t 'github))))))

(defun init-dwim--git-remote-info ()
  "Return parsed info for the `origin' remote of the current project."
  (when-let ((dir (init-dwim--local-project-root)))
    (let ((hit (gethash dir init-dwim--git-remote-cache)))
      (if (and hit (< (- (float-time) (car hit)) 60))
          (cdr hit)
        (let* ((url (init-dwim--git-output "remote" "get-url" "origin"))
               (info (and url (init-dwim--git-parse-remote-url url))))
          (puthash dir (cons (float-time) info) init-dwim--git-remote-cache)
          info)))))

(defun init-dwim--line-range ()
  "Return (START . END) line numbers for the region or the current line."
  (if (use-region-p)
      (let* ((beg (region-beginning))
             (end (save-excursion
                    (goto-char (region-end))
                    (if (and (bolp) (> (point) beg)) (1- (point)) (point)))))
        (cons (line-number-at-pos beg) (line-number-at-pos end)))
    (let ((l (line-number-at-pos))) (cons l l))))

(defun init-dwim--git-relative-path ()
  "Return the visited file's path relative to the git top level, or nil."
  (when-let* ((file (buffer-file-name))
              ((not (file-remote-p file)))
              (top (init-dwim--git-output "rev-parse" "--show-toplevel")))
    (let ((rel (file-relative-name (file-truename file) (file-truename top))))
      (unless (string-prefix-p ".." rel) rel))))

(defun init-dwim--forge-file-url (info rev relpath range)
  "Build a forge URL for RELPATH at REV with line RANGE (START . END)."
  (let* ((base (plist-get info :base))
         (kind (plist-get info :kind))
         (path (mapconcat #'url-hexify-string (split-string relpath "/") "/"))
         (s (car range)) (e (cdr range))
         (frag (pcase kind
                 ('gitlab    (if (= s e) (format "#L%d" s) (format "#L%d-%d" s e)))
                 ('bitbucket (if (= s e) (format "#lines-%d" s) (format "#lines-%d:%d" s e)))
                 (_          (if (= s e) (format "#L%d" s) (format "#L%d-L%d" s e))))))
    (pcase kind
      ('gitlab    (format "%s/-/blob/%s/%s%s" base rev path frag))
      ('bitbucket (format "%s/src/%s/%s%s" base rev path frag))
      (_          (format "%s/blob/%s/%s%s" base rev path frag)))))

(defun init-dwim--forge-commit-url (info sha)
  "Return the forge URL of commit SHA."
  (let ((base (plist-get info :base)))
    (pcase (plist-get info :kind)
      ('gitlab    (format "%s/-/commit/%s" base sha))
      ('bitbucket (format "%s/commits/%s" base sha))
      (_          (format "%s/commit/%s" base sha)))))

(defun init-dwim--forge-issue-url (info number)
  "Return the forge URL of issue NUMBER."
  (let ((base (plist-get info :base)))
    (pcase (plist-get info :kind)
      ('gitlab (format "%s/-/issues/%s" base number))
      (_       (format "%s/issues/%s" base number)))))

(defun init-dwim--forge-pr-url (info branch)
  "Return the URL that opens a PR/MR for BRANCH."
  (let ((base (plist-get info :base))
        (br (url-hexify-string branch)))
    (pcase (plist-get info :kind)
      ('gitlab    (format "%s/-/merge_requests/new?merge_request[source_branch]=%s" base br))
      ('bitbucket (format "%s/pull-requests/new?source=%s" base br))
      (_          (format "%s/pull/new/%s" base branch)))))

(defun init-dwim--org-heading-has-cookie-p ()
  "Return non-nil when the current subtree heading has a [/] or [%] cookie."
  (save-excursion
    (org-back-to-heading t)
    (string-match-p "\\[[0-9]*\\(?:/[0-9]*\\|%\\)\\]"
                    (buffer-substring-no-properties
                     (line-beginning-position) (line-end-position)))))

(defun init-dwim--org-add-cookie ()
  "Add a [/] progress cookie to the current heading."
  (save-excursion
    (org-back-to-heading t)
    (when (re-search-forward "\\(?:[ \t]+:[[:alnum:]_@#%:]+:\\)?[ \t]*$"
                             (line-end-position) t)
      (goto-char (match-beginning 0))
      (insert " [/]")))
  (org-update-statistics-cookies 'all))

(defun init-dwim--org-remove-cookie ()
  "Remove the progress cookie from the current heading."
  (save-excursion
    (org-back-to-heading t)
    (when (re-search-forward "[ \t]*\\[[0-9]*\\(?:/[0-9]*\\|%\\)\\]"
                             (line-end-position) t)
      (replace-match ""))))

(defun init-dwim--diagnostic-code (diag)
  "Return the LSP diagnostic code of DIAG as a string, or nil."
  (ignore-errors
    (let* ((data (flymake-diagnostic-data diag))
           (lsp  (and (listp data) (alist-get 'eglot-lsp-diag data)))
           (code (and lsp (plist-get lsp :code))))
      (and code (format "%s" code)))))

(defun init-dwim--diagnostic-suppression (code)
  "Return (WHERE . TEXT) to suppress a diagnostic with CODE, or nil.
WHERE is `eol' (append to line) or `above' (new line above)."
  (cond
   ((init-dwim--python-mode-p)
    (cons 'eol
          (cond ((and code (string-match-p "\\`[A-Z]+[0-9]+\\'" code))
                 (format "# noqa: %s" code))
                ((and code (string-match-p "\\`[a-z][a-z-]+\\'" code))
                 (format "# type: ignore[%s]" code))
                (t "# type: ignore"))))
   ((or (init-dwim--typescript-mode-p) (init-dwim--javascript-mode-p))
    (cons 'above
          (cond ((and code (string-match-p "\\`[0-9]+\\'" code)) "// @ts-expect-error")
                (code (format "// eslint-disable-next-line %s" code))
                (t "// eslint-disable-next-line"))))
   ((init-dwim--go-mode-p)
    (cons 'eol (if code (format "//nolint:%s" code) "//nolint")))
   ((init-dwim--ruby-mode-p)
    (when (and code (string-match-p "/" code))
      (cons 'eol (format "# rubocop:disable %s" code))))
   ((init-dwim--sh-mode-p)
    (when code
      (cons 'above
            (format "# shellcheck disable=%s"
                    (if (string-match-p "\\`[0-9]+\\'" code) (concat "SC" code) code)))))))

(defun init-dwim--insert-suppression (spec)
  "Insert the suppression comment described by SPEC on the current line."
  (save-excursion
    (pcase (car spec)
      ('eol (end-of-line)
            (insert (if (bolp) "" "  ") (cdr spec)))
      ('above (beginning-of-line)
              (let ((indent (buffer-substring
                             (point)
                             (save-excursion (back-to-indentation) (point)))))
                (insert indent (cdr spec) "\n"))))))

(defun init-dwim--commit-sha-at-point ()
  "Return a hex token at point that looks like a commit SHA, or nil."
  (when-let* ((m (init-dwim--match-at-point "\\b[0-9a-f]\\{7,40\\}\\b"))
              (txt (nth 2 m))
              ((string-match-p "[0-9]" txt))
              ((string-match-p "[a-f]" txt)))
    txt))

(defun init-dwim--issue-reference-at-point ()
  "Return \"#123\" or \"PROJ-123\" at point, or nil."
  (when-let ((m (init-dwim--match-at-point
                 "#[0-9]\\{1,5\\}\\b\\|\\b[A-Z][A-Z0-9]+-[0-9]+\\b")))
    (let ((txt (nth 2 m))
          (before (and (> (nth 0 m) (point-min)) (char-before (nth 0 m)))))
      (cond
       ((string-prefix-p "#" txt)
        (unless (or (and before (or (eq before ?&) (<= ?0 before ?9)
                                    (<= ?a before ?z) (<= ?A before ?Z)))
                    (derived-mode-p 'css-mode 'scss-mode 'html-mode 'mhtml-mode))
          txt))
       (t txt)))))

(defun init-dwim--gh-async (&rest args)
  "Run the `gh' CLI with ARGS asynchronously from the project root."
  (let ((default-directory (init-dwim--project-root)))
    (apply #'start-process "init-dwim-gh" "*init-dwim-gh*" "gh" args)
    (message "gh %s ..." (string-join args " "))))

(defun init-dwim--commit-message-buffer-p ()
  "Return non-nil in a git commit message buffer."
  (or (derived-mode-p 'git-commit-mode)
      (and buffer-file-name
           (string-match-p "/COMMIT_EDITMSG\\'" buffer-file-name))))

(defun init-dwim--commit-comment-start ()
  "Return the position where the comment block starts (or `point-max')."
  (save-excursion
    (goto-char (point-min))
    (if (re-search-forward "^#" nil t) (match-beginning 0) (point-max))))

(defun init-dwim--insert-commit-trailer (key value)
  "Insert the trailer KEY: VALUE after the message body."
  (when (string-empty-p (string-trim (buffer-substring-no-properties
                                      (point-min) (init-dwim--commit-comment-start))))
    (user-error "Write a subject line first"))
  (save-excursion
    (goto-char (init-dwim--commit-comment-start))
    (skip-chars-backward "\n")
    (let ((last-line (buffer-substring-no-properties (line-beginning-position) (point))))
      (insert (if (string-match-p "\\`[A-Za-z-]+: " last-line) "\n" "\n\n")
              key ": " value))))

(defun init-dwim--set-conventional-prefix ()
  "Prompt for and set a Conventional Commits prefix on the subject line."
  (let* ((type (completing-read "Type: " init-dwim-conventional-commit-types nil t))
         (scope (read-string "Scope (optional): "))
         (breaking (y-or-n-p "Breaking change? "))
         (prefix (format "%s%s%s: " type
                         (if (string-empty-p scope) "" (format "(%s)" scope))
                         (if breaking "!" ""))))
    (save-excursion
      (goto-char (point-min))
      (when (looking-at "[a-z]+\\(?:([^)\n]*)\\)?!?: ")
        (delete-region (match-beginning 0) (match-end 0)))
      (insert prefix))))

(defun init-dwim--branch-ticket ()
  "Extract a ticket id (PROJ-12 or #12) from the branch name, or nil."
  (when-let ((br (init-dwim--git-branch)))
    (cond ((string-match "\\b\\([A-Z][A-Z0-9]+-[0-9]+\\)\\b" br) (match-string 1 br))
          ((string-match "\\(?:^\\|/\\)\\([0-9]+\\)[-_]" br)
           (concat "#" (match-string 1 br))))))

(defun init-dwim--ai-draft-commit-message ()
  "Insert an AI-drafted commit message from the staged diff."
  (let ((diff (or (init-dwim--gptel-staged-diff) (user-error "No staged changes")))
        (buf (current-buffer)))
    (message "Drafting commit message...")
    (gptel-request
     (format "Write a Conventional Commit message for this staged diff. Output only the message: subject under 72 chars, blank line, then a short body if useful.\n\n%s"
             (substring diff 0 (min 12000 (length diff))))
     :system init-dwim-ai-system-prompt
     :callback (lambda (response _info)
                 (when (and (stringp response) (buffer-live-p buf))
                   (with-current-buffer buf
                     (save-excursion
                       (goto-char (point-min))
                       (insert (string-trim
                                (replace-regexp-in-string
                                 "\\`[ \t\n]*```[a-z]*\n\\|\n```[ \t\n]*\\'" "" response))
                               "\n"))))))))

(defun init-dwim--clipboard-string ()
  "Return the head of the kill ring as a plain string, or nil."
  (when-let ((s (ignore-errors (current-kill 0 t))))
    (and (stringp s)
         (not (string-empty-p (string-trim s)))
         (<= (length s) 200000)
         (substring-no-properties s))))

(defun init-dwim--link-string (url desc)
  "Return a link to URL with DESC in Org/Markdown buffers, else nil."
  (cond ((derived-mode-p 'org-mode) (format "[[%s][%s]]" url desc))
        ((init-dwim--markdown-mode-p) (format "[%s](%s)" desc url))))

(defun init-dwim--paste-text (text beg end &optional own-line)
  "Insert TEXT, replacing BEG..END when non-nil; OWN-LINE starts a fresh line."
  (when beg
    (delete-region beg end)
    (goto-char beg)
    (deactivate-mark))
  (when (and own-line (not (bolp))) (insert "\n"))
  (insert text))

(defun init-dwim--prefix-lines (text prefix)
  "Prefix each non-blank line of TEXT with PREFIX."
  (mapconcat (lambda (l) (if (string-empty-p l) l (concat prefix l)))
             (split-string text "\n") "\n"))

(defun init-dwim--uuid4 ()
  "Return a random (version 4) UUID string."
  (format "%08x-%04x-4%03x-%04x-%012x"
          (random #x100000000) (random #x10000) (random #x1000)
          (logior #x8000 (random #x4000)) (random #x1000000000000)))

(defun init-dwim--bump-semver (txt part)
  "Return semver TXT with PART (`major', `minor' or `patch') bumped."
  (when (string-match "\\`\\(v?\\)\\([0-9]+\\)\\.\\([0-9]+\\)\\.\\([0-9]+\\)" txt)
    (let ((v  (match-string 1 txt))
          (ma (string-to-number (match-string 2 txt)))
          (mi (string-to-number (match-string 3 txt)))
          (pa (string-to-number (match-string 4 txt))))
      (pcase part
        ('major (setq ma (1+ ma) mi 0 pa 0))
        ('minor (setq mi (1+ mi) pa 0))
        ('patch (setq pa (1+ pa))))
      (format "%s%d.%d.%d" v ma mi pa))))

(defun init-dwim--hex-to-rgb (hex)
  "Return (R G B) 0-255 for a #RGB or #RRGGBB string HEX, or nil.
Parsed by hand: `color-name-to-rgb' snaps to ANSI colors on TTY frames."
  (when (string-match "\\`#\\([0-9a-fA-F]\\{3\\}\\|[0-9a-fA-F]\\{6\\}\\)\\'" hex)
    (let ((h (match-string 1 hex)))
      (when (= (length h) 3)
        (setq h (mapconcat (lambda (c) (string c c)) h "")))
      (list (string-to-number (substring h 0 2) 16)
            (string-to-number (substring h 2 4) 16)
            (string-to-number (substring h 4 6) 16)))))

(defun init-dwim--split-identifier (s)
  "Split identifier S into lower-case words."
  (let ((case-fold-search nil))
    (setq s (replace-regexp-in-string "\\([a-z0-9]\\)\\([A-Z]\\)" "\\1 \\2" s))
    (setq s (replace-regexp-in-string "\\([A-Z]+\\)\\([A-Z][a-z]\\)" "\\1 \\2" s))
    (split-string (downcase s) "[-_ ]+" t)))

(defun init-dwim--string-bounds ()
  "Return (BEG . END) of the plain string around point, or nil."
  (let ((ppss (syntax-ppss)))
    (when (nth 3 ppss)
      (let ((beg (nth 8 ppss)))
        (save-excursion
          (goto-char beg)
          (ignore-errors (forward-sexp) (cons beg (point))))))))

(defun init-dwim--toggle-quotes (beg end)
  "Switch the string BEG..END between single and double quotes."
  (let* ((old (char-after beg))
         (new (if (eq old ?\") ?' ?\"))
         (inner (buffer-substring-no-properties (1+ beg) (1- end))))
    (setq inner (replace-regexp-in-string
                 (regexp-quote (string ?\\ old)) (string old) inner t t))
    (setq inner (replace-regexp-in-string
                 (regexp-quote (string new)) (string ?\\ new) inner t t))
    (init-dwim--replace-span beg end (concat (string new) inner (string new)))))

(defvar init-dwim-extra--file-cache (make-hash-table :test 'equal)
  "Cache of parsed project files, keyed by absolute file name.")

(defun init-dwim-extra--cached-file-parse (file parser)
  "Run PARSER in a temp buffer holding FILE; cache the result by mtime."
  (when (file-readable-p file)
    (let* ((mtime (file-attribute-modification-time (file-attributes file)))
           (hit (gethash file init-dwim-extra--file-cache)))
      (if (and hit (equal (car hit) mtime))
          (cdr hit)
        (let ((value (with-temp-buffer
                       (insert-file-contents file nil 0 200000)
                       (goto-char (point-min))
                       (funcall parser))))
          (puthash file (cons mtime value) init-dwim-extra--file-cache)
          value)))))

(defun init-dwim-extra--parse-make-targets ()
  "Return the Makefile target names in the current buffer."
  (let (targets)
    (while (re-search-forward
            "^\\([A-Za-z0-9][A-Za-z0-9_./-]*\\)[ \t]*:\\(?:[^=:]\\|$\\)" nil t)
      (let ((target (match-string 1)))
        (unless (or (member target targets) (string-match-p "%" target))
          (push target targets))))
    (seq-take (nreverse targets) 40)))

(defun init-dwim-extra--parse-taskfile ()
  "Return task names (two-space indented keys under `tasks:')."
  (let (names)
    (when (re-search-forward "^tasks:[ \t]*$" nil t)
      (forward-line 1)
      (while (and (not (eobp))
                  (looking-at "\\(?:[ \t]+.*\\|[ \t]*#.*\\|[ \t]*\\)$"))
        (when (looking-at "  \\([A-Za-z0-9_:.-]+\\):")
          (push (match-string 1) names))
        (forward-line 1)))
    (seq-take (nreverse names) 40)))

(defun init-dwim-extra--task-priority (name)
  "Return a priority for a project task called NAME."
  (cond
   ((member name '("test" "tests" "check")) 90)
   ((member name '("build" "all" "compile")) 86)
   ((member name '("lint" "fmt" "format")) 82)
   ((member name '("run" "dev" "start" "serve")) 78)
   ((member name '("clean")) 60)
   (t 66)))

(defun init-dwim-extra--js-package-manager ()
  "Return the JavaScript package manager used by the current project."
  (cond
   ((init-dwim-extra--project-has-any-file-p "bun.lockb" "bun.lock") "bun")
   ((init-dwim-extra--project-has-file-p "pnpm-lock.yaml") "pnpm")
   ((init-dwim-extra--project-has-file-p "yarn.lock") "yarn")
   (t "npm")))

(defun init-dwim-extra--project-command-action (program argument &optional priority)
  "Create an action that runs PROGRAM with ARGUMENT from the project root."
  (let ((command (format "%s %s" program (shell-quote-argument argument)))
        (executable (car (split-string program))))
    (init-dwim-make-action
     :title (format "%s %s" program argument)
     :description (format "Run `%s %s' in the project" program argument)
     :category "Project"
     :priority (or priority 66)
     :predicate (lambda () (executable-find executable))
     :action (lambda () (init-dwim--run-in-project command)))))

(defun init-dwim--git-directory ()
  "Return the git directory of the current project, or nil."
  (when-let* ((root (init-dwim--local-project-root))
              (dotgit (expand-file-name ".git" root)))
    (cond
     ((file-directory-p dotgit) dotgit)
     ((file-regular-p dotgit)
      (with-temp-buffer
        (insert-file-contents dotgit nil 0 512)
        (when (re-search-forward "^gitdir: \\(.+\\)$" nil t)
          (expand-file-name (match-string 1) root)))))))

(defun init-dwim--git-operation ()
  "Return the in-progress git operation as a symbol, or nil.
The result is one of `merge', `rebase', `cherry-pick' or `revert'."
  (when-let ((dir (init-dwim--git-directory)))
    (cond
     ((file-exists-p (expand-file-name "MERGE_HEAD" dir)) 'merge)
     ((or (file-directory-p (expand-file-name "rebase-merge" dir))
          (file-directory-p (expand-file-name "rebase-apply" dir)))
      'rebase)
     ((file-exists-p (expand-file-name "CHERRY_PICK_HEAD" dir)) 'cherry-pick)
     ((file-exists-p (expand-file-name "REVERT_HEAD" dir)) 'revert))))

(defun init-dwim--unmerged-files ()
  "Return the files with unresolved conflicts, relative to the git top level."
  (when-let ((output (init-dwim--git-output "diff" "--name-only" "--diff-filter=U")))
    (split-string output "\n" t)))

(defun init-dwim--visit-conflicted-file (file)
  "Visit FILE, relative to the git top level, at its first conflict marker."
  (let ((top (or (init-dwim--git-output "rev-parse" "--show-toplevel")
                 (init-dwim--project-root))))
    (find-file (expand-file-name file top))
    (goto-char (point-min))
    (when (re-search-forward "^<<<<<<< " nil t)
      (beginning-of-line))
    (when (fboundp 'smerge-mode)
      (smerge-mode 1))))


;;;; Persistent project command history

(defvar init-dwim--project-command-history
  (make-hash-table :test 'equal)
  "Commands run through `compile', keyed by project root, newest first.")

(defvar init-dwim--project-command-registry-file
  (expand-file-name
   "project-command-registry.sexp"
   (file-name-directory
    (or load-file-name user-init-file)))
  "Global file containing persistent project command history.")

(defvar init-dwim--project-command-history-load-error nil
  "Non-nil when the project command registry could not be loaded.")

(defun init-dwim--project-command-root (&optional root)
  "Return ROOT, or the current project root, in normalized form."
  (when-let ((directory (or root
                            (init-dwim--local-project-root))))
    (directory-file-name (expand-file-name directory))))

(defun init-dwim--load-project-command-history ()
  "Load project command history from the global registry."
  (let ((file init-dwim--project-command-registry-file))
    (when (file-exists-p file)
      (condition-case err
          (let ((read-eval nil)
                (read-circle nil)
                registry)
            (with-temp-buffer
              (insert-file-contents file)
              (setq registry (read (current-buffer)))
              (skip-chars-forward " \t\r\n")
              (unless (eobp)
                (error "Unexpected data after registry expression")))

            ;; Validate the complete structure before changing the hash.
            (unless
                (and
                 (listp registry)
                 (cl-every
                  (lambda (entry)
                    (and
                     (consp entry)
                     (stringp (car entry))
                     (listp (cdr entry))
                     (cl-every #'stringp (cdr entry))))
                  registry))
              (error "Invalid project command registry structure"))

            (clrhash init-dwim--project-command-history)
            (dolist (entry registry)
              (puthash
               (init-dwim--project-command-root (car entry))
               (seq-take (cdr entry) 20)
               init-dwim--project-command-history)))

        (error
         (setq init-dwim--project-command-history-load-error t)
         (display-warning
          'init-dwim
          (format "Could not load project command registry: %s"
                  (error-message-string err))
          :warning))))))

(defun init-dwim--save-project-command-history ()
  "Persist project command history to the global registry.

Write through a temporary file and rename it into place so that
an interrupted write does not leave a partially written registry."
  (unless init-dwim--project-command-history-load-error
    (let ((file init-dwim--project-command-registry-file)
          registry
          temporary-file)
      (maphash
       (lambda (root commands)
         (when commands
           (push (cons root (seq-take commands 20)) registry)))
       init-dwim--project-command-history)

      (setq registry
            (sort registry
                  (lambda (a b)
                    (string< (car a) (car b)))))

      (make-directory
       (file-name-directory file) t)

      (unwind-protect
          (progn
            (setq temporary-file
                  (make-temp-file
                   (expand-file-name
                    ".project-command-registry-"
                    (file-name-directory file))))

            (with-temp-file temporary-file
              (let ((print-length nil)
                    (print-level nil))
                (insert ";; Persistent project command registry.\n")
                (insert ";; Generated automatically by dwimacs.\n\n")
                (prin1 registry (current-buffer))
                (insert "\n")))

            (rename-file temporary-file file t)
            (setq temporary-file nil))

        (when (and temporary-file
                   (file-exists-p temporary-file))
          (delete-file temporary-file))))))

(defun init-dwim--record-project-command (&optional _process)
  "Remember and persist the command of the compilation that is starting."
  (when-let* ((command (car-safe compilation-arguments))
              ((stringp command))
              (root (init-dwim--project-command-root)))
    (puthash
     root
     (seq-take
      (cons command
            (delete command
                    (gethash root init-dwim--project-command-history)))
      20)
     init-dwim--project-command-history)

    (init-dwim--save-project-command-history)))

;; Restore history before any project command is recorded.
(init-dwim--load-project-command-history)

(add-hook 'compilation-start-hook
          #'init-dwim--record-project-command)

(defvar init-dwim--closed-files nil
  "List of (FILE . POINT) for recently killed file buffers, newest first.")

(defun init-dwim--record-closed-file ()
  "Remember the file and position of the buffer being killed."
  (when-let* ((file buffer-file-name)
              ((not (file-remote-p file)))
              ((not (string-prefix-p (expand-file-name temporary-file-directory) file)))
              ((not (string-match-p "/COMMIT_EDITMSG\\'" file))))
    (setq init-dwim--closed-files
          (seq-take (cons (cons file (point))
                          (assoc-delete-all file init-dwim--closed-files))
                    30))))

(add-hook 'kill-buffer-hook #'init-dwim--record-closed-file)

(defun init-dwim--reopenable-files ()
  "Return recently closed (FILE . POINT) entries that exist and are not open."
  (seq-filter (lambda (entry)
                (and (file-exists-p (car entry))
                     (not (get-file-buffer (car entry)))))
              init-dwim--closed-files))

(defun init-dwim--reopen-file (entry)
  "Visit the file of ENTRY, a (FILE . POINT) cons, at its last position."
  (find-file (car entry))
  (goto-char (min (cdr entry) (point-max))))

(defun init-dwim--grep-result-files ()
  "Return the existing files that have matches in the current grep buffer."
  (let (files)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "^\\(?:\\./\\)?\\([^:\n]+\\):[0-9]+:" nil t)
        (let ((file (expand-file-name (match-string 1) default-directory)))
          (when (and (not (member file files)) (file-regular-p file))
            (push file files)))))
    (nreverse files)))

(defun init-dwim--decode-jwt (token)
  "Return the pretty-printed header and payload of the JWT TOKEN, or nil."
  (when (string-match
         "\\`\\([A-Za-z0-9_-]+\\)\\.\\([A-Za-z0-9_-]+\\)\\.[A-Za-z0-9_-]*\\'" token)
    (mapconcat
     (lambda (part)
       (with-temp-buffer
         (insert (decode-coding-string
                  (base64-decode-string
                   (concat part (make-string (mod (- 4 (mod (length part) 4)) 4) ?=))
                   t)
                  'utf-8))
         (ignore-errors (json-pretty-print-buffer))
         (string-trim (buffer-string))))
     (list (match-string 1 token) (match-string 2 token))
     "\n\n")))

(defun init-dwim--diff-hunk-text ()
  "Return the diff hunk around point, with its file header, or nil."
  (save-excursion
    (end-of-line)
    (when (re-search-backward "^@@ " nil t)
      (let ((beg (line-beginning-position))
            (file (save-excursion
                    (when (re-search-backward "^\\+\\+\\+ \\(.*\\)$" nil t)
                      (match-string-no-properties 1)))))
        (forward-line 1)
        (let ((end (if (re-search-forward "^\\(?:@@ \\|diff \\)" nil t)
                       (match-beginning 0)
                     (point-max))))
          (concat (when file (format "File: %s\n" file))
                  (buffer-substring-no-properties beg end)))))))

(defvar shr-width)
(defvar shr-use-fonts)

(defun init-dwim--fetch-url-text (url callback)
  "Fetch URL asynchronously and call CALLBACK with its readable text."
  (require 'shr)
  (url-retrieve
   url
   (lambda (status callback)
     (if (plist-get status :error)
         (message "Could not fetch URL: %s" (cdr (plist-get status :error)))
       (goto-char (point-min))
       (when (looking-at "\\(?:HTTP/\\|Content-[Tt]ype:\\)")
         (re-search-forward "\r?\n\r?\n" nil 'move))
       (let* ((html (buffer-substring-no-properties (point) (point-max)))
              (text (if (and (fboundp 'libxml-available-p) (libxml-available-p))
                        (let ((shr-width 200)
                              (shr-use-fonts nil))
                          (with-temp-buffer
                            (shr-insert-document
                             (with-temp-buffer
                               (insert html)
                               (libxml-parse-html-region (point-min) (point-max))))
                            (buffer-string)))
                      (replace-regexp-in-string "<[^>]*>" " " html))))
         (kill-buffer (current-buffer))
         (funcall callback (string-trim text)))))
   (list callback) t t))

(defun init-dwim--date-string (days)
  "Return the ISO date DAYS days from today."
  (format-time-string "%F" (time-add (current-time) (* days 86400))))

(defun init-dwim--file-sha256 (file)
  "Return the SHA-256 digest of FILE, or nil when it is larger than 100 MB."
  (when (<= (file-attribute-size (file-attributes file)) (* 100 1024 1024))
    (with-temp-buffer
      (set-buffer-multibyte nil)
      (insert-file-contents-literally file)
      (secure-hash 'sha256 (current-buffer)))))

(defun init-dwim--decimal-at-point (&optional allow-float)
  "Return (BEG END TEXT) for the decimal number at point, or nil.
A leading minus is part of the number unless it follows a word character or
a closing bracket, where it is a subtraction.  Parts of floats, versions and
prefixed literals such as 0xFF are ignored.  With ALLOW-FLOAT, accept a
fractional part."
  (when-let ((m (init-dwim--match-at-point
                 (if allow-float
                     "-?\\b[0-9]+\\(?:\\.[0-9]+\\)?\\b"
                   "-?\\b[0-9]+\\b"))))
    (let ((beg (nth 0 m)) (end (nth 1 m)) (text (nth 2 m)))
      (when (and (string-prefix-p "-" text)
                 (> beg (point-min))
                 (string-match-p "[[:alnum:])]" (string (char-before beg))))
        (setq beg (1+ beg)
              text (substring text 1)))
      (unless (or (save-excursion (goto-char end) (looking-at-p "\\.[0-9]"))
                  (save-excursion
                    (goto-char beg)
                    (looking-back "[0-9]\\." (max (point-min) (- beg 2)))))
        (list beg end text)))))

(defun init-dwim--integer-to-binary (n)
  "Return the binary digits of the integer N, with a leading minus when negative."
  (if (zerop n)
      "0"
    (let ((digits "") (m (abs n)))
      (while (> m 0)
        (setq digits (concat (number-to-string (% m 2)) digits)
              m (/ m 2)))
      (if (< n 0) (concat "-" digits) digits))))

(defun init-dwim--dockerfile-buffer-p ()
  "Return non-nil when the current buffer visits a Dockerfile."
  (when-let ((file buffer-file-name))
    (string-match-p
     "\\`\\(?:Dockerfile\\|Containerfile\\)\\(?:\\..+\\)?\\'\\|\\.[Dd]ockerfile\\'"
     (file-name-nondirectory file))))

(defun init-dwim-extra--parse-compose-services ()
  "Return service names (two-space indented keys under `services:')."
  (let (names)
    (when (re-search-forward "^services:[ \t]*$" nil t)
      (forward-line 1)
      (while (and (not (eobp))
                  (looking-at "\\(?:[ \t]+.*\\|[ \t]*#.*\\|[ \t]*\\)$"))
        (when (looking-at "  \\([A-Za-z0-9_.-]+\\):")
          (push (match-string 1) names))
        (forward-line 1)))
    (seq-take (nreverse names) 12)))

(defun init-dwim--url-without-tracking (url)
  "Return URL without common tracking query parameters."
  (let* ((hash (string-match "#" url))
         (fragment (and hash (substring url hash)))
         (base (if hash (substring url 0 hash) url))
         (query (string-match "\\?" base)))
    (if (not query)
        url
      (let ((kept (seq-remove
                   (lambda (param)
                     (string-match-p
                      "\\`\\(?:utm_[A-Za-z0-9_]+\\|fbclid\\|gclid\\|dclid\\|msclkid\\|mc_eid\\|mc_cid\\|igshid\\|yclid\\|_hsenc\\|_hsmi\\)\\(?:=\\|\\'\\)"
                      param))
                   (split-string (substring base (1+ query)) "&" t))))
        (concat (substring base 0 query)
                (when kept (concat "?" (string-join kept "&")))
                fragment)))))

(defun init-dwim--recent-directories ()
  "Return the distinct local directories of the recently visited files."
  (delete-dups
   (delq nil
         (mapcar (lambda (file)
                   (unless (file-remote-p file)
                     (file-name-directory file)))
                 (seq-take (bound-and-true-p recentf-list) 200)))))

(defun init-dwim--treesit-named-node-at-point ()
  "Return the named tree-sitter node at point, or nil."
  (treesit-node-at (point) nil t))

(defun init-dwim--swap-spans (beg1 end1 beg2 end2)
  "Swap the text of two spans, the first lying entirely before the second."
  (let ((text1 (buffer-substring beg1 end1))
        (text2 (buffer-substring beg2 end2)))
    (goto-char beg2)
    (delete-region beg2 end2)
    (insert text1)
    (goto-char beg1)
    (delete-region beg1 end1)
    (insert text2)))

;;;; Providers

;;; ── Region ────────────────────────────────────────────────────────────────

(defun init-dwim-region-provider ()
  "Return actions relevant to an active region."
  (when-let ((bounds (init-dwim--region-bounds)))
    (let ((beg (car bounds))
          (end (cdr bounds))
          (text (init-dwim--region-string)))
      (list
       (init-dwim-make-action
        :title "Copy region"
        :description "Copy the selected text to the kill ring"
        :category "Region"
        :priority 100
        :action (lambda () (kill-new text) (message "Region copied")))

       (init-dwim-make-action
        :title "URL-encode region"
        :description "Percent-encode the selected text"
        :category "Region"
        :priority 70
        :predicate (lambda () (fboundp 'url-hexify-string))
        :action (lambda ()
                  (delete-region beg end)
                  (insert (url-hexify-string text))))

       (init-dwim-make-action
        :title "URL-decode region"
        :description "Decode percent-encoding in the selected text"
        :category "Region"
        :priority 68
        :predicate (lambda () (fboundp 'url-unhex-string))
        :action (lambda ()
                  (delete-region beg end)
                  (insert (url-unhex-string text))))

       (init-dwim-make-action
        :title "JSON pretty-print region"
        :description "Format the selected JSON text"
        :category "Region"
        :priority 80
        :action (lambda ()
                  (condition-case err
                      (let* ((parsed (json-read-from-string text))
                             (pretty (with-temp-buffer
                                       (insert (json-encode parsed))
                                       (json-pretty-print (point-min) (point-max))
                                       (buffer-string))))
                        (delete-region beg end)
                        (insert pretty))
                    (error (user-error "Invalid JSON: %s" err)))))

       (init-dwim-make-action
        :title "Kill region"
        :description "Cut the selected text"
        :category "Region"
        :priority 95
        :action (lambda () (kill-region beg end)))

       (init-dwim-make-action
        :title "Indent region"
        :description "Indent the selected text"
        :category "Region"
        :priority 85
        :action (lambda () (indent-region beg end)))

       (init-dwim-make-action
        :title "Format region"
        :description "Format the selected text if a formatter is available"
        :category "Region"
        :priority 82
        :predicate (lambda ()
                     (or (and (boundp 'lsp-mode) lsp-mode
                              (fboundp 'lsp-format-region))
                         (and (fboundp 'eglot-current-server)
                              (ignore-errors (eglot-current-server)))
                         (fboundp 'apheleia-format-region)
                         (fboundp 'format-all-region)))
        :action (lambda () (init-dwim--format-region beg end)))

       (init-dwim-make-action
        :title "Comment or uncomment region"
        :description "Toggle comments in the selected text"
        :category "Region"
        :priority 80
        :predicate (lambda () (fboundp 'comment-or-uncomment-region))
        :action (lambda () (comment-or-uncomment-region beg end)))

       (init-dwim-make-action
        :title "Search region in project"
        :description "Search for the selected text in the current project"
        :category "Region"
        :priority 78
        :predicate #'init-dwim--project-detected-p
        :action (lambda ()
                  (deactivate-mark)
                  (init-dwim--project-search text)))

       (init-dwim-make-action
        :title "Send region to AI"
        :description "Send the selected text to an AI backend (gptel, ellama, etc.)"
        :category "Region"
        :priority 72
        :predicate #'init-dwim--ai-available-p
        :action (lambda ()
                  (let ((prompt (read-string "Ask AI: " "Explain this: ")))
                    (init-dwim--ai-send-region beg end prompt))))

       (init-dwim-make-action
        :title "Sort lines in region"
        :description "Sort the lines in the selected region alphabetically"
        :category "Region"
        :priority 60
        :action (lambda () (sort-lines nil beg end)))

       (init-dwim-make-action
        :title "Reverse region lines"
        :description "Reverse the order of lines in the selection"
        :category "Region"
        :priority 55
        :action (lambda ()
                  (let* ((lines (split-string text "\n"))
                         (reversed (string-join (nreverse lines) "\n")))
                    (delete-region beg end)
                    (insert reversed))))

       (init-dwim-make-action
        :title "Delete duplicate lines"
        :description "Remove duplicate lines from the selected region"
        :category "Region"
        :priority 55
        :action (lambda () (delete-duplicate-lines beg end)))

       (init-dwim-make-action
        :title "Upcase region"
        :description "Convert the selected text to uppercase"
        :category "Region"
        :priority 50
        :action (lambda () (upcase-region beg end)))

       (init-dwim-make-action
        :title "Downcase region"
        :description "Convert the selected text to lowercase"
        :category "Region"
        :priority 49
        :action (lambda () (downcase-region beg end)))

       (init-dwim-make-action
        :title "Fill region"
        :description "Fill (re-wrap) the selected text to fill-column"
        :category "Region"
        :priority 45
        :action (lambda () (fill-region beg end)))

       (init-dwim-make-action
        :title "Narrow to region"
        :description "Narrow the buffer to show only the selected region"
        :category "Region"
        :priority 42
        :action (lambda () (narrow-to-region beg end)))

       (init-dwim-make-action
        :title "Write region to file"
        :description "Save the selected region as a new file"
        :category "Region"
        :priority 38
        :action (lambda ()
                  (let ((file (read-file-name "Write region to file: ")))
                    (write-region beg end file))))

       (init-dwim-make-action
        :title "Capitalize region"
        :description "Capitalize every word in the selected region"
        :category "Region"
        :priority 48
        :action (lambda () (capitalize-region beg end)))

       (init-dwim-make-action
        :title "Base64 encode region"
        :description "Base64-encode the selected text in place"
        :category "Region"
        :priority 35
        :action (lambda () (base64-encode-region beg end t)))

       (init-dwim-make-action
        :title "Base64 decode region"
        :description "Base64-decode the selected text in place"
        :category "Region"
        :priority 34
        :action (lambda () (base64-decode-region beg end)))

       (init-dwim-make-action
        :title "Pipe region through shell command"
        :description "Pass region through a shell command, replacing it with output"
        :category "Region"
        :priority 58
        :action (lambda ()
                  (let ((cmd (read-shell-command "Pipe region through: ")))
                    (shell-command-on-region beg end cmd nil t))))

       (init-dwim-make-action
        :title "Align region"
        :description "Align region to a regexp (align-regexp)"
        :category "Region"
        :priority 44
        :action (lambda () (call-interactively #'align-regexp)))

       (init-dwim-make-action
        :title "Replace in region"
        :description "Query-replace a pattern within the active region only"
        :category "Region"
        :priority 85
        :action (lambda ()
                  ;; query-replace restricts to region when region is active
                  (call-interactively #'query-replace-regexp)))

       (init-dwim-make-action
        :title "Count pattern occurrences"
        :description "Count occurrences of a regexp in the region"
        :category "Region"
        :priority 32
        :action (lambda ()
                  (let ((re (read-regexp "Count occurrences of: "
                                         (regexp-quote text))))
                    (message "%d occurrence(s) of %s"
                             (count-matches re beg end)
                             re))))

       (init-dwim-make-action
        :title "HTML-escape region"
        :description "Escape <, >, &, and \" for safe HTML embedding"
        :category "Region"
        :priority 36
        :action (lambda ()
                  (let ((escaped
                         (replace-regexp-in-string
                          "&" "&amp;"
                          (replace-regexp-in-string
                           "<" "&lt;"
                           (replace-regexp-in-string
                            ">" "&gt;"
                            (replace-regexp-in-string
                             "\"" "&quot;" text))))))
                    (delete-region beg end)
                    (insert escaped))))

       (init-dwim-make-action
        :title "HTML-unescape region"
        :description "Decode HTML entities in the selected text"
        :category "Region"
        :priority 35
        :action (lambda ()
                  (let ((unescaped
                         (replace-regexp-in-string
                          "&amp;" "&"
                          (replace-regexp-in-string
                           "&lt;" "<"
                           (replace-regexp-in-string
                            "&gt;" ">"
                            (replace-regexp-in-string
                             "&quot;" "\"" text))))))
                    (delete-region beg end)
                    (insert unescaped))))

       (init-dwim-make-action
        :title "ROT13 region"
        :description "Apply ROT13 substitution cipher to the selection"
        :category "Region"
        :priority 20
        :action (lambda () (rot13-region beg end)))

       (init-dwim-make-action
        :title "SHA-256 hash region"
        :description "Replace selection with its SHA-256 hex digest"
        :category "Region"
        :priority 30
        :action (lambda ()
                  (let ((hash (secure-hash 'sha256 text)))
                    (delete-region beg end)
                    (insert hash))))

       (init-dwim-make-action
        :title "XML-escape region"
        :description "Escape <, >, &, \", and ' in the selected text"
        :category "Region"
        :priority 66
        :action (lambda ()
                  (let* ((s text)
                         (result (replace-regexp-in-string
                                  "&" "&amp;"
                                  (replace-regexp-in-string
                                   "<" "&lt;"
                                   (replace-regexp-in-string
                                    ">" "&gt;"
                                    (replace-regexp-in-string
                                     "\"" "&quot;"
                                     (replace-regexp-in-string
                                      "'" "&#39;" s)))))))
                    (delete-region beg end)
                    (insert result))))

       (init-dwim-make-action
        :title "XML-unescape region"
        :description "Unescape XML entities in the selected text"
        :category "Region"
        :priority 64
        :action (lambda ()
                  (let* ((s text)
                         (result (replace-regexp-in-string
                                  "&amp;" "&"
                                  (replace-regexp-in-string
                                   "&lt;" "<"
                                   (replace-regexp-in-string
                                    "&gt;" ">"
                                    (replace-regexp-in-string
                                     "&quot;" "\""
                                     (replace-regexp-in-string
                                      "&#39;" "'" s)))))))
                    (delete-region beg end)
                    (insert result))))

       (init-dwim-make-action
        :title "Dedent region"
        :description "Remove one level of indentation from the selected lines"
        :category "Region"
        :priority 83
        :action (lambda ()
                  (let ((amount (read-number "Dedent by (spaces): " 4)))
                    (indent-rigidly beg end (- amount)))))

       (init-dwim-make-action
        :title "CamelCase to snake_case"
        :description "Convert CamelCase identifiers in the region to snake_case"
        :category "Region"
        :priority 62
        :action (lambda ()
                  (let ((result
                         (replace-regexp-in-string
                          "\\([A-Z]\\)" "_\\1"
                          (replace-regexp-in-string
                           "\\([A-Z]\\)\\([A-Z][a-z]\\)" "\\1_\\2"
                           text)
                          t)))
                    (delete-region beg end)
                    (insert (downcase
                             (if (string-prefix-p "_" result)
                                 (substring result 1)
                               result))))))
       
       (init-dwim-make-action
        :title "Titlecase region"
        :description "Capitalise the first letter of every word (upcase-initials)"
        :category "Region"
        :priority 47
        :action (lambda ()
                  (delete-region beg end)
                  (insert (upcase-initials text))))))))

(defun init-dwim-region-extra-provider ()
  "Additional actions for the active region."
  (when (use-region-p)
    (let* ((bounds (init-dwim--region-bounds))
           (beg (car bounds))
           (end (cdr bounds))
           (text (init-dwim--region-string))
           (range (init-dwim--line-range))
           (clip (init-dwim--clipboard-string))
           (actions nil))
      (when (init-dwim--elisp-mode-p)
        (push
         (init-dwim-make-action
          :title "Evaluate region as Elisp"
          :description "Evaluate every form in the selected text"
          :category "Region"
          :priority 84
          :action (lambda ()
                    (eval-region beg end)
                    (message "Evaluated region")))
         actions))

      (push
       (init-dwim-make-action
        :title "Copy region with file location"
        :description "Copy the text preceded by a path:line header, ready to share"
        :category "Region"
        :priority 74
        :action (lambda ()
                  (let* ((file (buffer-file-name))
                         (root (init-dwim--project-root))
                         (name (if (and file root)
                                   (file-relative-name file root)
                                 (buffer-name)))
                         (header (if (= (car range) (cdr range))
                                     (format "%s:%d" name (car range))
                                   (format "%s:%d-%d" name (car range) (cdr range)))))
                    (kill-new (concat header "\n" text))
                    (message "Copied %s" header))))
       actions)

      (push
       (init-dwim-make-action
        :title "Sort lines numerically"
        :description "Sort the lines by the first number on each line"
        :category "Region"
        :priority 59
        :action (lambda () (sort-numeric-fields 1 beg end)))
       actions)

      (push
       (init-dwim-make-action
        :title "Join region lines"
        :description "Replace line breaks with single spaces"
        :category "Region"
        :priority 58
        :action (lambda ()
                  (init-dwim--replace-span
                   beg end
                   (mapconcat #'identity (split-string text "[ \t]*\n[ \t]*" t) " "))))
       actions)

      (push
       (init-dwim-make-action
        :title "Convert lines to comma-separated list"
        :description "Turn one item per line into a single comma-separated line"
        :category "Region"
        :priority 57
        :action (lambda ()
                  (init-dwim--replace-span
                   beg end
                   (string-join (split-string text "\n" t "[ \t]+") ", "))))
       actions)

      (push
       (init-dwim-make-action
        :title "Surround region with delimiters"
        :description "Wrap the selected text in a pair of delimiters"
        :category "Region"
        :priority 56
        :action (lambda ()
                  (let* ((pair (completing-read
                                "Surround with: "
                                '("\"\"" "''" "()" "[]" "{}" "``" "<>") nil t)))
                    (init-dwim--replace-span
                     beg end
                     (concat (substring pair 0 1) text (substring pair 1))))))
       actions)

      (push
       (init-dwim-make-action
        :title "Add prefix to each line"
        :description "Insert a string at the start of every non-blank line"
        :category "Region"
        :priority 54
        :action (lambda ()
                  (init-dwim--replace-span
                   beg end
                   (init-dwim--prefix-lines text (read-string "Prefix: ")))))
       actions)

      (push
       (init-dwim-make-action
        :title "Add suffix to each line"
        :description "Append a string to the end of every non-blank line"
        :category "Region"
        :priority 53
        :action (lambda ()
                  (let ((suffix (read-string "Suffix: ")))
                    (init-dwim--replace-span
                     beg end
                     (mapconcat (lambda (line)
                                  (if (string-empty-p line) line (concat line suffix)))
                                (split-string text "\n") "\n")))))
       actions)

      (push
       (init-dwim-make-action
        :title "Shell-quote region"
        :description "Escape the text so it is safe as a single shell argument"
        :category "Region"
        :priority 52
        :action (lambda ()
                  (init-dwim--replace-span beg end (shell-quote-argument text))))
       actions)

      (push
       (init-dwim-make-action
        :title "JSON-escape region as string"
        :description "Replace the text with a quoted, escaped JSON string"
        :category "Region"
        :priority 50
        :action (lambda ()
                  (init-dwim--replace-span beg end (json-encode-string text))))
       actions)

      (when (string-prefix-p "\"" (string-trim text))
        (push
         (init-dwim-make-action
          :title "JSON-unescape region string"
          :description "Replace a quoted JSON string with its unescaped contents"
          :category "Region"
          :priority 49
          :action (lambda ()
                    (init-dwim--replace-span
                     beg end (json-parse-string (string-trim text)))))
         actions))

      (when (string-match-p
             "\\`[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]*\\'" (string-trim text))
        (push
         (init-dwim-make-action
          :title "Decode JWT in region"
          :description "Show the decoded header and payload of the token"
          :category "Region"
          :priority 48
          :action (lambda ()
                    (let ((decoded (or (ignore-errors (init-dwim--decode-jwt (string-trim text)))
                                       (user-error "Not a decodable JWT"))))
                      (with-current-buffer (get-buffer-create "*JWT*")
                        (erase-buffer)
                        (insert decoded "\n")
                        (goto-char (point-min))
                        (pop-to-buffer (current-buffer))))))
         actions))

      (when clip
        (push
         (init-dwim-make-action
          :title "Diff region against clipboard"
          :description "Show the differences between the selection and the kill ring head"
          :category "Region"
          :priority 46
          :action (lambda ()
                    (let ((old (generate-new-buffer "*region*"))
                          (new (generate-new-buffer "*clipboard*")))
                      (with-current-buffer old (insert text "\n"))
                      (with-current-buffer new (insert clip "\n"))
                      (unwind-protect
                          (diff old new nil t)
                        (kill-buffer old)
                        (kill-buffer new)))))
         actions))

      (push
       (init-dwim-make-action
        :title "Open region in new buffer"
        :description "Copy the selected text into a fresh scratch buffer"
        :category "Region"
        :priority 40
        :action (lambda ()
                  (let ((buffer (generate-new-buffer "*region*")))
                    (with-current-buffer buffer (insert text))
                    (pop-to-buffer buffer))))
       actions)

      (push
       (init-dwim-make-action
        :title "MD5 hash region"
        :description "Show the MD5 digest of the text and copy it"
        :category "Region"
        :priority 31
        :action (lambda ()
                  (let ((hash (secure-hash 'md5 text)))
                    (kill-new hash)
                    (message "MD5: %s" hash))))
       actions)

      (push
       (init-dwim-make-action
        :title "SHA-1 hash region"
        :description "Show the SHA-1 digest of the text and copy it"
        :category "Region"
        :priority 31
        :action (lambda ()
                  (let ((hash (secure-hash 'sha1 text)))
                    (kill-new hash)
                    (message "SHA-1: %s" hash))))
       actions)
      actions)))

(defun init-dwim-clipboard-provider ()
  "Actions that depend on what the clipboard contains."
  (when (and (not buffer-read-only) (init-dwim--clipboard-string))
    (let* ((clip     (init-dwim--clipboard-string))
           (trimmed  (string-trim clip))
           (region   (init-dwim--region-bounds))
           (rb       (car region))
           (re       (cdr region))
           (rtext    (init-dwim--region-string))
           (multi    (string-match-p "\n" trimmed))
           (url-p    (string-match-p "\\`https?://[^[:space:]]+\\'" trimmed))
           (file     (and (not multi)
                          (< (length trimmed) 512)
                          (not (file-remote-p default-directory))
                          (not (file-remote-p trimmed))
                          (ignore-errors
                            (let ((f (expand-file-name (init-dwim--clean-path trimmed))))
                              (and (file-exists-p f) f)))))
           (json-p   (and (string-match-p "\\`[[{]" trimmed)
                          (fboundp 'json-parse-string)
                          (and (ignore-errors (json-parse-string trimmed)) t)))
           (actions nil))
      (when url-p
        (when (and region (init-dwim--link-string "x" "x"))
          (push
           (init-dwim-make-action
            :title "Link region to clipboard URL"
            :description "Turn the selected text into a link to the clipboard URL"
            :category "Paste"
            :priority 93
            :action (lambda ()
                      (init-dwim--paste-text
                       (init-dwim--link-string trimmed rtext) rb re)))
           actions))

        (when (and (not region) (init-dwim--link-string "x" "x"))
          (push
           (init-dwim-make-action
            :title "Paste clipboard URL as link"
            :description "Insert the clipboard URL as a link with text you enter"
            :category "Paste"
            :priority 88
            :action (lambda ()
                      (insert (init-dwim--link-string
                               trimmed (read-string "Link text: " trimmed)))))
           actions))

        (push
         (init-dwim-make-action
          :title "Open clipboard URL"
          :description "Open the URL held in the clipboard in a browser"
          :category "Paste"
          :priority 60
          :action (lambda () (browse-url trimmed)))
         actions))

      (when file
        (push
         (init-dwim-make-action
          :title "Open file from clipboard"
          :description "Visit the file whose path is in the clipboard"
          :category "Paste"
          :priority 80
          :action (lambda () (find-file file)))
         actions)

        (push
         (init-dwim-make-action
          :title "Paste clipboard path relative to buffer"
          :description "Insert the clipboard file path relative to the current directory"
          :category "Paste"
          :priority 70
          :action (lambda ()
                    (init-dwim--paste-text
                     (file-relative-name file default-directory) rb re)))
         actions))

      (when json-p
        (push
         (init-dwim-make-action
          :title "Paste clipboard JSON pretty-printed"
          :description "Insert the clipboard JSON with indentation"
          :category "Paste"
          :priority 85
          :action (lambda ()
                    (init-dwim--paste-text
                     (with-temp-buffer
                       (insert trimmed)
                       (json-pretty-print-buffer)
                       (string-trim-right (buffer-string)))
                     rb re)))
         actions))

      (when region
        (push
         (init-dwim-make-action
          :title "Replace region with clipboard"
          :description "Swap the selected text for the clipboard contents"
          :category "Paste"
          :priority 86
          :action (lambda () (init-dwim--paste-text clip rb re)))
         actions))

      (when multi
        (push
         (init-dwim-make-action
          :title "Paste clipboard as quoted lines"
          :description "Prefix every line with \"> \""
          :category "Paste"
          :priority 62
          :action (lambda ()
                    (init-dwim--paste-text
                     (mapconcat (lambda (l) (if (string-empty-p l) ">" (concat "> " l)))
                                (split-string (string-trim-right clip "\n+") "\n") "\n")
                     rb re)))
         actions)

        (push
         (init-dwim-make-action
          :title "Paste clipboard as single line"
          :description "Join the clipboard lines into one line"
          :category "Paste"
          :priority 58
          :action (lambda ()
                    (init-dwim--paste-text
                     (mapconcat #'identity (split-string trimmed "[ \t\n]+" t) " ")
                     rb re)))
         actions))

      (push
       (init-dwim-make-action
        :title "Paste clipboard indented"
        :description "Insert the clipboard text indented by a chosen amount"
        :category "Paste"
        :priority 56
        :action (lambda ()
                  (let ((n (read-number "Indent by columns: " 4)))
                    (init-dwim--paste-text
                     (init-dwim--prefix-lines (string-trim-right clip "\n+")
                                              (make-string (max 0 (floor n)) ?\s))
                     rb re))))
       actions)

      (when comment-start
        (push
         (init-dwim-make-action
          :title "Paste clipboard as comment"
          :description "Insert the clipboard text commented out for this mode"
          :category "Paste"
          :priority 57
          :action (lambda ()
                    (let ((start (or rb (point))))
                      (init-dwim--paste-text (string-trim-right clip "\n+") rb re)
                      (comment-region start (point)))))
         actions))

      (when (or (derived-mode-p 'org-mode) (init-dwim--markdown-mode-p))
        (push
         (init-dwim-make-action
          :title "Paste clipboard as code block"
          :description "Insert the clipboard text in a fenced or src block"
          :category "Paste"
          :priority 64
          :action (lambda ()
                    (let* ((lang (read-string "Language: "))
                           (body (string-trim-right clip "\n+")))
                      (init-dwim--paste-text
                       (if (derived-mode-p 'org-mode)
                           (format "#+begin_src %s\n%s\n#+end_src\n" lang body)
                         (format "```%s\n%s\n```\n" lang body))
                       rb re t))))
         actions))

      (push
       (init-dwim-make-action
        :title "Paste clipboard as plain text"
        :description "Insert the kill-ring head without text properties"
        :category "Paste"
        :priority 48
        :action (lambda () (init-dwim--paste-text clip rb re)))
       actions)
      actions)))

;;; ── URL ───────────────────────────────────────────────────────────────────

(defun init-dwim-url-provider ()
  "Return actions relevant to a URL at point."
  (when-let ((url (init-dwim--url-at-point)))
    (list
     (init-dwim-make-action
      :title "Open URL"
      :description "Open the URL in a browser"
      :category "URL"
      :priority 100
      :action (lambda () (browse-url url)))

     (init-dwim-make-action
      :title "Copy URL"
      :description "Copy the URL at point"
      :category "URL"
      :priority 95
      :action (lambda () (kill-new url) (message "Copied URL: %s" url)))

     (init-dwim-make-action
      :title "Format as Markdown link"
      :description "Replace the URL with a Markdown link"
      :category "URL"
      :priority 80
      :action (lambda () (init-dwim--insert-markdown-link url)))

     (init-dwim-make-action
      :title "Insert Org link"
      :description "Replace the URL with an Org link"
      :category "URL"
      :priority 80
      :action (lambda () (init-dwim--insert-org-link url)))

     (init-dwim-make-action
      :title "Fetch URL title"
      :description "Fetch the page title and copy it"
      :category "URL"
      :priority 60
      :confidence 'low
      :predicate (lambda () (fboundp 'url-retrieve-synchronously))
      :action (lambda () (init-dwim--fetch-url-title url)))

     (init-dwim-make-action
      :title "Open URL in EWW"
      :description "Open the URL in Emacs' built-in browser (EWW)"
      :category "URL"
      :priority 58
      :predicate (lambda () (fboundp 'eww))
      :action (lambda () (eww url)))

     (init-dwim-make-action
      :title "Copy as Org link with fetched title"
      :description "Fetch the page title and insert a formatted Org link"
      :category "URL"
      :priority 55
      :predicate (lambda () (fboundp 'url-retrieve-synchronously))
      :action (lambda ()
                (let ((buf (url-retrieve-synchronously url t t 5)))
                  (if (not buf)
                      (user-error "Could not retrieve URL")
                    (unwind-protect
                        (with-current-buffer buf
                          (goto-char (point-min))
                          (let* ((case-fold-search t)
                                 (title (if (re-search-forward
                                             "<title[^>]*>\\([^<]+\\)</title>"
                                             nil t)
                                            (string-trim
                                             (replace-regexp-in-string
                                              "[\n\t ]+" " "
                                              (match-string-no-properties 1)))
                                          url))
                                 (link (format "[[%s][%s]]" url title)))
                            (kill-new link)
                            (message "Copied Org link: %s" link)))
                      (kill-buffer buf))))))

     (init-dwim-make-action
      :title "Extract domain"
      :description "Copy just the host/domain part of the URL"
      :category "URL"
      :priority 45
      :predicate (lambda () (fboundp 'url-host))
      :action (lambda ()
                (require 'url-parse)
                (let ((host (url-host (url-generic-parse-url url))))
                  (if (and host (not (string-empty-p host)))
                      (progn (kill-new host)
                             (message "Copied domain: %s" host))
                    (user-error "Could not extract domain from URL")))))

     (init-dwim-make-action
      :title "Download URL"
      :description "Download the URL using curl (progress shown in *compilation*)"
      :category "URL"
      :priority 42
      :confidence 'low
      :predicate (lambda () (executable-find "curl"))
      :action (lambda ()
                (let ((dest (read-file-name "Download to: ")))
                  (compile (format "curl -L -o %s %s"
                                   (shell-quote-argument
                                    (expand-file-name dest))
                                   (shell-quote-argument url))))))

     (init-dwim-make-action
      :title "Open in Wayback Machine"
      :description "Open the URL via web.archive.org"
      :category "URL"
      :priority 38
      :confidence 'low
      :action (lambda ()
                (browse-url
                 (concat "https://web.archive.org/web/*/" url))))

     (init-dwim-make-action
      :title "Submit URL to Wayback Machine"
      :description "Ask the Wayback Machine to save the URL at point now"
      :category "URL"
      :priority 55
      :predicate (lambda ()
                   (and (init-dwim--url-at-point)
                        (fboundp 'url-retrieve)))
      :action (lambda ()
                (let* ((url (init-dwim--url-at-point))
                       (save-url (format "https://web.archive.org/save/%s" url)))
                  (message "Submitting to Wayback Machine: %s" url)
                  (url-retrieve save-url
                                (lambda (_status)
                                  (message "Wayback Machine save requested for %s" url))
                                nil t))))
     
     (init-dwim-make-action
      :title "Search URL in project"
      :description "Find all occurrences of this URL in the current project"
      :category "URL"
      :priority 40
      :predicate #'init-dwim--project-detected-p
      :action (lambda () (init-dwim--project-search url))))))

(defun init-dwim-url-extra-provider ()
  "Additional URL actions: curl, REST client, status check and tracking removal."
  (let ((url (init-dwim--url-at-point))
        (span (init-dwim--match-at-point "https?://[^ \t\n<>\"')]+"))
        (actions nil))
    (when url
      (push
       (init-dwim-make-action
        :title "Copy as curl command"
        :description "Copy a curl command that fetches this URL"
        :category "URL"
        :priority 58
        :action (lambda ()
                  (let ((command (format "curl -sSL '%s'"
                                         (replace-regexp-in-string "'" "'\\\\''" url))))
                    (kill-new command)
                    (message "Copied: %s" command))))
       actions)

      (push
       (init-dwim-make-action
        :title "Open in REST client"
        :description "Add a GET request for this URL to the REST client buffer"
        :category "URL"
        :priority 56
        :predicate (lambda () (fboundp 'restclient-mode))
        :action (lambda ()
                  (with-current-buffer (get-buffer-create "*http requests*")
                    (restclient-mode)
                    (goto-char (point-max))
                    (unless (bobp) (insert "\n#\n"))
                    (insert "GET " url "\n")
                    (pop-to-buffer (current-buffer)))))
       actions)

      (push
       (init-dwim-make-action
        :title "Check HTTP status"
        :description "Request the URL in the background and report the status code"
        :category "URL"
        :priority 54
        :predicate (lambda () (executable-find "curl"))
        :action (lambda ()
                  (let ((output (generate-new-buffer " *http status*")))
                    (message "Checking %s ..." url)
                    (make-process
                     :name "init-dwim-http-status"
                     :buffer output
                     :command (list "curl" "-sS" "-L" "-m" "15" "-o" "/dev/null"
                                    "-w" "%{http_code} %{url_effective}" url)
                     :sentinel (lambda (process _event)
                                 (when (memq (process-status process) '(exit signal))
                                   (message "%s -> %s" url
                                            (string-trim (with-current-buffer output
                                                           (buffer-string))))
                                   (kill-buffer output)))))))
       actions))

    (when span
      (let ((beg (nth 0 span)) (end (nth 1 span)) (text (nth 2 span)))
        (let ((clean (init-dwim--url-without-tracking text)))
          (unless (equal clean text)
            (push
             (init-dwim-make-action
              :title "Remove tracking parameters from URL"
              :description "Strip utm_*, fbclid, gclid and similar parameters in place"
              :category "URL"
              :priority 74
              :action (lambda () (init-dwim--replace-span beg end clean)))
             actions)

            (push
             (init-dwim-make-action
              :title "Copy URL without tracking parameters"
              :description "Copy the cleaned URL without changing the buffer"
              :category "URL"
              :priority 72
              :action (lambda () (kill-new clean) (message "Copied: %s" clean)))
             actions)))))
    actions))

;;; ── File path ─────────────────────────────────────────────────────────────

(defun init-dwim-file-path-provider ()
  "Return actions relevant to a file path at point."
  (when-let ((path (init-dwim--file-path-at-point)))
    (list
     (init-dwim-make-action
      :title "Open file"
      :description "Open the file path at point"
      :category "File"
      :priority 100
      :action (lambda () (find-file path)))

     (init-dwim-make-action
      :title "Copy path"
      :description "Copy the file path at point"
      :category "File"
      :priority 95
      :action (lambda () (kill-new path) (message "Copied path: %s" path)))

     (init-dwim-make-action
      :title "Reveal in Dired"
      :description "Open Dired at the file's directory"
      :category "File"
      :priority 85
      :action (lambda ()
                (dired (file-name-directory path))
                (when (fboundp 'dired-goto-file)
                  (dired-goto-file path))))

     (init-dwim-make-action
      :title "Open externally"
      :description "Open the file with the system default application"
      :category "File"
      :priority 75
      :action (lambda () (init-dwim--open-externally path)))

     (init-dwim-make-action
      :title "Insert Org file link"
      :description "Insert an Org link to this file"
      :category "File"
      :priority 65
      :action (lambda ()
                (insert (format "[[file:%s][%s]]"
                                path
                                (file-name-nondirectory path)))))

     (init-dwim-make-action
      :title "Insert Markdown file link"
      :description "Insert a Markdown link to this file"
      :category "File"
      :priority 65
      :action (lambda ()
                (insert (format "[%s](%s)"
                                (file-name-nondirectory path)
                                path))))

     (init-dwim-make-action
      :title "Delete file"
      :description "Delete the file at point (with confirmation)"
      :category "File"
      :priority 40
      :action (lambda ()
                (when (yes-or-no-p (format "Delete file %s? " path))
                  (delete-file path t)
                  (message "Deleted %s" path))))

     (init-dwim-make-action
      :title "Copy file to…"
      :description "Copy the file at point to another location"
      :category "File"
      :priority 55
      :action (lambda ()
                (let ((dest (read-file-name "Copy to: "
                                            (file-name-directory path))))
                  (copy-file path dest 1)
                  (message "Copied %s → %s" path dest))))

     (init-dwim-make-action
      :title "Diff file with…"
      :description "Diff the file at point against another file"
      :category "File"
      :priority 48
      :action (lambda ()
                (let ((other (read-file-name "Diff against: "
                                             (file-name-directory path))))
                  (diff path other))))

     (init-dwim-make-action
      :title "Open file in other window"
      :description "Open the file at point in another window"
      :category "File"
      :priority 90
      :action (lambda () (find-file-other-window path)))

     (init-dwim-make-action
      :title "Rename/move file"
      :description "Move the file at point to a new name or directory"
      :category "File"
      :priority 52
      :action (lambda ()
                (let ((dest (read-file-name "Move to: "
                                            (file-name-directory path)
                                            nil nil
                                            (file-name-nondirectory path))))
                  (rename-file path dest 1)
                  (message "Moved %s → %s" path dest))))

     (init-dwim-make-action
      :title "Show file attributes"
      :description "Display size, modification time, and permissions for the file"
      :category "File"
      :priority 30
      :action (lambda ()
                (let* ((attrs (file-attributes path))
                       (size  (nth 7 attrs))
                       (mtime (format-time-string "%Y-%m-%d %H:%M" (nth 5 attrs)))
                       (modes (nth 8 attrs)))
                  (message "%s  size:%d  modified:%s  modes:%s"
                           (file-name-nondirectory path)
                           size mtime modes))))

     (init-dwim-make-action
      :title "View in hexl"
      :description "Open the file in Emacs' hex-dump viewer"
      :category "File"
      :priority 28
      :action (lambda () (hexl-find-file path)))

     (init-dwim-make-action
      :title "SHA-256 checksum"
      :description "Compute SHA-256 of the file and copy it to the kill ring"
      :category "File"
      :priority 26
      :action (lambda ()
                (let* ((cmd (cond
                             ((executable-find "sha256sum")
                              (format "sha256sum %s" (shell-quote-argument path)))
                             ((executable-find "shasum")
                              (format "shasum -a 256 %s" (shell-quote-argument path)))
                             (t nil)))
                       (result (if cmd
                                   (car (split-string
                                         (shell-command-to-string cmd)))
                                 (with-temp-buffer
                                   (insert-file-contents-literally path)
                                   (secure-hash 'sha256 (current-buffer))))))
                  (kill-new result)
                  (message "SHA-256: %s" result))))

     (init-dwim-make-action
      :title "Set file permissions (chmod)"
      :description "Change the file's permission bits"
      :category "File"
      :priority 24
      :action (lambda ()
                (let* ((current (format "%o" (file-modes path)))
                       (new-mode (read-string
                                  (format "New permissions (octal, current %s): "
                                          current)
                                  current)))
                  (set-file-modes path (string-to-number new-mode 8))
                  (message "Permissions set to %s on %s"
                           new-mode (file-name-nondirectory path))))))))

;;; ── File utility ──────────────────────────────────────────────────────────

(defun init-dwim-file-utility-provider ()
  "Return utility actions for the current file/buffer."
  (let ((file (buffer-file-name)))
    (when file
      (list
       (init-dwim-make-action
        :title "Copy relative file path"
        :description "Copy current file path relative to project root"
        :category "File"
        :priority 91
        :action
        (lambda ()
          (let ((relative (init-dwim-extra--buffer-file-relative-name)))
            (kill-new relative)
            (message "Copied: %s" relative))))

       (init-dwim-make-action
        :title "Copy file path with line"
        :description "Copy file path plus current line number"
        :category "File"
        :priority 89
        :action
        (lambda ()
          (let ((location
                 (format "%s:%d"
                         (or (init-dwim-extra--buffer-file-relative-name)
                             file)
                         (line-number-at-pos))))
            (kill-new location)
            (message "Copied: %s" location))))

       (init-dwim-make-action
        :title "Make file executable"
        :description "Add executable bit to the current file"
        :category "File"
        :priority 82
        :predicate
        (lambda ()
          (and file
               (not (file-executable-p file))
               (not (file-directory-p file))))
        :action
        (lambda ()
          (set-file-modes file
                          (logior (file-modes file) #o111))
          (message "Made executable: %s" file)))

       (init-dwim-make-action
        :title "Edit file as root"
        :description "Reopen current file using sudo via TRAMP"
        :category "File"
        :priority 78
        :predicate
        (lambda ()
          (and file
               (not (file-remote-p file))))
        :action
        (lambda ()
          (find-alternate-file
           (concat "/sudo:root@localhost:" file))))

       (init-dwim-make-action
        :title "Open file URL in browser"
        :description "Open the current file using a file:// URL"
        :category "File"
        :priority 66
        :predicate
        (lambda ()
          (and file
               (fboundp 'browse-url-of-file)))
        :action
        (lambda ()
          (browse-url-of-file file)))

       (init-dwim-make-action
        :title "Copy directory path"
        :description "Copy the directory of the current file"
        :category "File"
        :priority 64
        :action
        (lambda ()
          (let ((dir (file-name-directory file)))
            (kill-new dir)
            (message "Copied: %s" dir))))

       (init-dwim-make-action
        :title "Add to .gitignore"
        :description "Append this file's name to the project .gitignore"
        :category "File"
        :priority 60
        :predicate
        (lambda ()
          (and file (init-dwim--project-detected-p)))
        :action
        (lambda ()
          (let* ((root (init-dwim--project-root))
                 (gitignore (expand-file-name ".gitignore" root))
                 (rel (file-relative-name file root)))
            (with-current-buffer (find-file-noselect gitignore)
              (goto-char (point-max))
              (unless (bolp) (insert "\n"))
              (insert rel "\n")
              (save-buffer))
            (message "Added %s to .gitignore" rel))))

       (init-dwim-make-action
        :title "Find file at point (ffap)"
        :description "Visit the file whose path is at point"
        :category "File"
        :priority 88
        :predicate (lambda () (fboundp 'find-file-at-point))
        :action (lambda () (find-file-at-point)))

       (init-dwim-make-action
        :title "Insert file contents at point"
        :description "Insert the contents of a chosen file at point"
        :category "File"
        :priority 55
        :action (lambda ()
                  (let ((file (read-file-name "Insert file: ")))
                    (insert-file-contents file))))

       (init-dwim-make-action
        :title "Touch file"
        :description "Update the current file's modification timestamp"
        :category "File"
        :priority 40
        :predicate (lambda () (buffer-file-name))
        :action (lambda ()
                  (let ((file (buffer-file-name)))
                    (shell-command (format "touch %s"
                                           (shell-quote-argument file)))
                    (message "Touched: %s" (file-name-nondirectory file)))))

       (init-dwim-make-action
        :title "Compare buffer with clipboard"
        :description "Diff the current buffer against the kill-ring top entry"
        :category "File"
        :priority 38
        :predicate (lambda () (car kill-ring))
        :action (lambda ()
                  (let ((clip-buf (get-buffer-create " *dwim-clip-diff*")))
                    (with-current-buffer clip-buf
                      (erase-buffer)
                      (insert (car kill-ring)))
                    (diff-buffers clip-buf (current-buffer)))))
       
       (init-dwim-make-action
        :title "Auto-insert template"
        :description "Insert the configured file template for this buffer's mode or filename"
        :category "File"
        :priority 55
        :predicate (lambda () (fboundp 'auto-insert))
        :action (lambda () (auto-insert)))
       
       (init-dwim-make-action
        :title "Toggle auto-save"
        :description "Enable or disable auto-save for this buffer"
        :category "File"
        :priority 55
        :action
        (lambda ()
          (auto-save-mode 'toggle)
          (message "Auto-save %s"
                   (if buffer-auto-save-file-name "on" "off"))))))))

(defun init-dwim-reopen-closed-file-provider ()
  "Actions to visit recently closed files again."
  (when-let* ((entries (init-dwim--reopenable-files)))
    (let ((actions nil))
      (push
       (init-dwim-make-action
        :title (format "Reopen %s" (file-name-nondirectory (car (car entries))))
        :description "Visit the most recently closed file again, at its last position"
        :category "History"
        :priority 79
        :action (lambda () (init-dwim--reopen-file (car entries))))
       actions)

      (when (cdr entries)
        (push
         (init-dwim-make-action
          :title "Pick a recently closed file"
          :description "Choose among the files closed during this session"
          :category "History"
          :priority 66
          :action (lambda ()
                    (let* ((names (mapcar (lambda (entry)
                                            (cons (abbreviate-file-name (car entry)) entry))
                                          entries))
                           (choice (completing-read "Reopen: " names nil t)))
                      (init-dwim--reopen-file (cdr (assoc choice names))))))
         actions))
      actions)))

;;; ── Symbol ────────────────────────────────────────────────────────────────

(defun init-dwim-symbol-provider ()
  "Return actions relevant to the symbol at point."
  (when-let ((symbol (init-dwim--symbol-string)))
    (list
     (init-dwim-make-action
      :title "Jump to definition"
      :description "Jump to the definition of the symbol at point"
      :category "Symbol"
      :priority 100
      :predicate (lambda () (fboundp 'xref-find-definitions))
      :action (lambda () (xref-find-definitions symbol)))

     (init-dwim-make-action
      :title "Find references"
      :description "Find references to the symbol at point"
      :category "Symbol"
      :priority 95
      :predicate (lambda () (fboundp 'xref-find-references))
      :action (lambda () (xref-find-references symbol)))

     (init-dwim-make-action
      :title "Rename symbol"
      :description "Rename the symbol through LSP/Eglot when available"
      :category "Symbol"
      :priority 90
      :predicate #'init-dwim--lsp-available-p
      :action (lambda ()
                (cond
                 ((and (boundp 'lsp-mode) lsp-mode (fboundp 'lsp-rename))
                  (call-interactively #'lsp-rename))
                 ((and (fboundp 'eglot-rename)
                       (ignore-errors (eglot-current-server)))
                  (call-interactively #'eglot-rename))
                 (t
                  (user-error "No LSP rename command available")))))

     (init-dwim-make-action
      :title "Search symbol in project"
      :description "Search for the symbol in the current project"
      :category "Symbol"
      :priority 85
      :predicate #'init-dwim--project-detected-p
      :action (lambda () (init-dwim--project-search symbol)))

     (init-dwim-make-action
      :title "Copy symbol"
      :description "Copy the symbol at point"
      :category "Symbol"
      :priority 70
      :action (lambda () (kill-new symbol) (message "Copied symbol: %s" symbol)))

     (init-dwim-make-action
      :title "Occur: list all occurrences"
      :description "List all occurrences of the symbol in the current buffer"
      :category "Symbol"
      :priority 68
      :action (lambda () (occur (regexp-quote symbol))))

     (init-dwim-make-action
      :title "Query-replace symbol"
      :description "Interactively replace the symbol across the buffer"
      :category "Symbol"
      :priority 65
      :action (lambda ()
                (let ((replacement (read-string
                                    (format "Replace %s with: " symbol)
                                    symbol)))
                  (query-replace symbol replacement))))

     (init-dwim-make-action
      :title "Show eldoc"
      :description "Show eldoc documentation for the symbol at point"
      :category "Symbol"
      :priority 58
      :predicate (lambda ()
                   (and (fboundp 'eldoc-doc-buffer)
                        (or (and (boundp 'lsp-mode) lsp-mode)
                            (and (fboundp 'eglot-current-server)
                                 (ignore-errors (eglot-current-server)))
                            (derived-mode-p 'emacs-lisp-mode))))
      :action (lambda () (eldoc-doc-buffer)))

     (init-dwim-make-action
      :title "Code actions (LSP)"
      :description "Show LSP/Eglot code actions at point"
      :category "Symbol"
      :priority 88
      :predicate #'init-dwim--lsp-available-p
      :action (lambda ()
                (cond
                 ((and (boundp 'lsp-mode) lsp-mode (fboundp 'lsp-execute-code-action))
                  (call-interactively #'lsp-execute-code-action))
                 ((and (fboundp 'eglot-code-actions)
                       (ignore-errors (eglot-current-server)))
                  (call-interactively #'eglot-code-actions))
                 (t
                  (user-error "No LSP code-actions command available")))))

     (init-dwim-make-action
      :title "Peek hover type"
      :description "Show type/hover documentation for the symbol at point"
      :category "Symbol"
      :priority 59
      :predicate #'init-dwim--lsp-available-p
      :action (lambda ()
                (cond
                 ((and (boundp 'lsp-mode) lsp-mode (fboundp 'lsp-describe-thing-at-point))
                  (lsp-describe-thing-at-point))
                 ((and (fboundp 'eglot-current-server)
                       (ignore-errors (eglot-current-server))
                       (fboundp 'eldoc-doc-buffer))
                  (eldoc-doc-buffer))
                 (t (user-error "No hover command available")))))

     (init-dwim-make-action
      :title "Add TODO comment above"
      :description "Insert a TODO comment at the start of the current defun"
      :category "Symbol"
      :priority 40
      :predicate (lambda () (derived-mode-p 'prog-mode))
      :action (lambda ()
                (save-excursion
                  (beginning-of-defun)
                  (open-line 1)
                  (insert
                   (format "%s TODO: " comment-start))
                  (end-of-line))))

     (init-dwim-make-action
      :title "Pulse / flash symbol"
      :description "Briefly highlight all occurrences for visual confirmation"
      :category "Symbol"
      :priority 38
      :predicate (lambda () (fboundp 'pulse-momentary-highlight-region))
      :action (lambda ()
                (save-excursion
                  (goto-char (point-min))
                  (while (re-search-forward (regexp-quote symbol) nil t)
                    (pulse-momentary-highlight-region
                     (match-beginning 0) (match-end 0))))))

     (init-dwim-make-action
      :title "Search symbol on GitHub"
      :description "Open a GitHub code search for the symbol at point"
      :category "Symbol"
      :priority 42
      :predicate (lambda () (init-dwim--symbol-string))
      :action (lambda ()
                (let ((sym (init-dwim--symbol-string)))
                  (browse-url
                   (format "https://github.com/search?type=code&q=%s"
                           (url-hexify-string sym))))))

     (init-dwim-make-action
      :title "Search symbol on grep.app"
      :description "Open a grep.app code search for the symbol at point"
      :category "Symbol"
      :priority 40
      :predicate (lambda () (init-dwim--symbol-string))
      :action (lambda ()
                (let ((sym (init-dwim--symbol-string)))
                  (browse-url
                   (format "https://grep.app/search?q=%s"
                           (url-hexify-string sym))))))
     
     (init-dwim-make-action
      :title "Extract function from region"
      :description "Prompt for a name and wrap the region in a new function definition"
      :category "Symbol"
      :priority 37
      :predicate (lambda ()
                   (and (derived-mode-p 'prog-mode)
                        (use-region-p)))
      :action (lambda ()
                (let* ((name (read-string "New function name: "))
                       (text (buffer-substring-no-properties
                              (region-beginning) (region-end))))
                  (delete-region (region-beginning) (region-end))
                  (insert (format "(%s)" name))
                  (save-excursion
                    (beginning-of-defun)
                    (open-line 2)
                    (insert (format "(defun %s ()\n  %s)\n" name text))))))

     (init-dwim-make-action
      :title "List TODO/FIXME near symbol"
      :description "Occur search for TODO/FIXME within the current defun"
      :category "Symbol"
      :priority 36
      :predicate (lambda () (derived-mode-p 'prog-mode))
      :action (lambda ()
                (save-restriction
                  (save-excursion
                    (narrow-to-defun)
                    (occur "\\bTODO\\b\\|\\bFIXME\\b\\|\\bHACK\\b\\|\\bXXX\\b")))))

     (init-dwim-make-action
      :title "Copy fully-qualified symbol"
      :description "Copy the symbol including its package/module prefix"
      :category "Symbol"
      :priority 35
      :predicate (lambda ()
                   (or (init-dwim--clojure-mode-p)
                       (init-dwim--common-lisp-mode-p)
                       (init-dwim--python-mode-p)))
      :action (lambda ()
                (let* ((sym (thing-at-point 'symbol t))
                       (full (cond
                              ((and (init-dwim--python-mode-p)
                                    (fboundp 'python-info-current-defun))
                               (python-info-current-defun))
                              (t sym))))
                  (kill-new (or full sym ""))
                  (message "Copied: %s" (or full sym)))))
     
     (init-dwim-make-action
      :title "Add to .dir-locals"
      :description "Append a dir-locals entry for the symbol at point"
      :category "Symbol"
      :priority 35
      :predicate (lambda () (init-dwim--project-detected-p))
      :action (lambda ()
                (let* ((var (intern symbol))
                       (val (read--expression
                             (format "Value for %s: " symbol)))
                       (root (init-dwim--project-root))
                       (dir-locals (expand-file-name ".dir-locals.el" root)))
                  (with-current-buffer (find-file-noselect dir-locals)
                    (goto-char (point-max))
                    (unless (bolp) (insert "\n"))
                    (insert (format ";; Added by init-dwim\n((nil . ((%s . %S))))\n"
                                    var val))
                    (save-buffer))
                  (message "Added %s to .dir-locals.el" symbol)))))))

;;; ── Org ───────────────────────────────────────────────────────────────────

(defun init-dwim-org-provider ()
  "Return actions relevant to Org headings."
  (when (derived-mode-p 'org-mode)
    (list
     (init-dwim-make-action
      :title "Toggle TODO state"
      :description "Cycle the TODO state for this heading"
      :category "Org"
      :priority 100
      :predicate (lambda () (fboundp 'org-todo))
      :action (lambda () (call-interactively #'org-todo)))

     (init-dwim-make-action
      :title "Schedule"
      :description "Set or change the scheduled date"
      :category "Org"
      :priority 95
      :predicate (lambda () (fboundp 'org-schedule))
      :action (lambda () (call-interactively #'org-schedule)))

     (init-dwim-make-action
      :title "Set deadline"
      :description "Set or change the deadline"
      :category "Org"
      :priority 94
      :predicate (lambda () (fboundp 'org-deadline))
      :action (lambda () (call-interactively #'org-deadline)))

     (init-dwim-make-action
      :title "Refile subtree"
      :description "Refile this Org subtree"
      :category "Org"
      :priority 90
      :predicate (lambda () (fboundp 'org-refile))
      :action (lambda () (call-interactively #'org-refile)))

     (init-dwim-make-action
      :title "Archive subtree"
      :description "Archive this Org subtree"
      :category "Org"
      :priority 85
      :predicate (lambda () (fboundp 'org-archive-subtree))
      :action (lambda () (call-interactively #'org-archive-subtree)))

     (init-dwim-make-action
      :title "Clock in"
      :description "Clock into this heading"
      :category "Org"
      :priority 80
      :predicate (lambda () (fboundp 'org-clock-in))
      :action (lambda () (call-interactively #'org-clock-in)))

     (init-dwim-make-action
      :title "Copy link to heading"
      :description "Store a link to this heading and copy it"
      :category "Org"
      :priority 78
      :predicate (lambda () (and (fboundp 'org-store-link)
                                 (boundp 'org-stored-links)))
      :action (lambda ()
                (require 'org)
                (org-store-link nil)
                (let ((link (caar org-stored-links)))
                  (kill-new link)
                  (message "Copied Org link: %s" link))))

     (init-dwim-make-action
      :title "Export subtree"
      :description "Export this Org subtree"
      :category "Org"
      :priority 70
      :predicate (lambda () (fboundp 'org-export-dispatch))
      :action (lambda ()
                (let ((current-prefix-arg '(4)))
                  (call-interactively #'org-export-dispatch))))

     (init-dwim-make-action
      :title "Export buffer"
      :description "Export this Org file via the export dispatcher"
      :category "Org"
      :priority 80
      :predicate (lambda () (fboundp 'org-export-dispatch))
      :action (lambda () (call-interactively #'org-export-dispatch)))
     
     (init-dwim-make-action
      :title "Set tags"
      :description "Add or change tags on this heading"
      :category "Org"
      :priority 83
      :predicate (lambda () (fboundp 'org-set-tags-command))
      :action (lambda () (call-interactively #'org-set-tags-command)))

     (init-dwim-make-action
      :title "Set property"
      :description "Set a property on this heading"
      :category "Org"
      :priority 76
      :predicate (lambda () (fboundp 'org-set-property))
      :action (lambda () (call-interactively #'org-set-property)))

     (init-dwim-make-action
      :title "Set priority"
      :description "Set or change the priority cookie"
      :category "Org"
      :priority 77
      :predicate (lambda () (fboundp 'org-priority))
      :action (lambda () (call-interactively #'org-priority)))

     (init-dwim-make-action
      :title "Insert heading below"
      :description "Insert a new sibling heading below the current one"
      :category "Org"
      :priority 74
      :predicate (lambda () (fboundp 'org-insert-heading-respect-content))
      :action (lambda () (org-insert-heading-respect-content)))

     (init-dwim-make-action
      :title "Promote subtree"
      :description "Promote this heading one level up"
      :category "Org"
      :priority 72
      :predicate (lambda () (fboundp 'org-promote-subtree))
      :action (lambda () (org-promote-subtree)))

     (init-dwim-make-action
      :title "Demote subtree"
      :description "Demote this heading one level down"
      :category "Org"
      :priority 71
      :predicate (lambda () (fboundp 'org-demote-subtree))
      :action (lambda () (org-demote-subtree)))

     (init-dwim-make-action
      :title "Move subtree up"
      :description "Move this subtree before the previous heading"
      :category "Org"
      :priority 69
      :predicate (lambda () (fboundp 'org-move-subtree-up))
      :action (lambda () (org-move-subtree-up)))

     (init-dwim-make-action
      :title "Move subtree down"
      :description "Move this subtree after the next heading"
      :category "Org"
      :priority 68
      :predicate (lambda () (fboundp 'org-move-subtree-down))
      :action (lambda () (org-move-subtree-down)))

     (init-dwim-make-action
      :title "Insert template / structure"
      :description "Insert an Org structure template (#+BEGIN_…)"
      :category "Org"
      :priority 55
      :predicate (lambda () (fboundp 'org-insert-structure-template))
      :action (lambda () (call-interactively #'org-insert-structure-template)))

     (init-dwim-make-action
      :title "Capture to Org"
      :description "Open the Org capture menu"
      :category "Org"
      :priority 50
      :predicate (lambda () (fboundp 'org-capture))
      :action (lambda () (call-interactively #'org-capture)))

     (init-dwim-make-action
      :title "Show agenda"
      :description "Open the Org agenda"
      :category "Org"
      :priority 48
      :predicate (lambda () (fboundp 'org-agenda))
      :action (lambda () (call-interactively #'org-agenda)))

     (init-dwim-make-action
      :title "Toggle heading visibility"
      :description "Fold or unfold this heading (org-cycle)"
      :category "Org"
      :priority 92
      :predicate (lambda () (fboundp 'org-cycle))
      :action (lambda () (org-cycle)))

     (init-dwim-make-action
      :title "Cycle global visibility"
      :description "Cycle all headings between folded/children/subtree views"
      :category "Org"
      :priority 75
      :predicate (lambda () (fboundp 'org-global-cycle))
      :action (lambda () (org-global-cycle nil)))
     
     (init-dwim-make-action
      :title "Show sparse todo tree"
      :description "Show all TODO items in a sparse tree"
      :category "Org"
      :priority 72
      :predicate (lambda () (fboundp 'org-show-todo-tree))
      :action (lambda () (org-show-todo-tree nil)))
     
     (init-dwim-make-action
      :title "Insert date stamp"
      :description "Insert an inactive date stamp at point"
      :category "Org"
      :priority 70
      :predicate (lambda () (fboundp 'org-time-stamp-inactive))
      :action (lambda () (call-interactively #'org-time-stamp-inactive)))
     
     (init-dwim-make-action
      :title "Insert active timestamp"
      :description "Insert an active (agenda-visible) timestamp at point"
      :category "Org"
      :priority 68
      :predicate (lambda () (fboundp 'org-time-stamp))
      :action (lambda () (call-interactively #'org-time-stamp)))
     
     (init-dwim-make-action
      :title "Update all dynamic blocks"
      :description "Recalculate all dynamic blocks in the file"
      :category "Org"
      :priority 55
      :predicate (lambda () (fboundp 'org-update-all-dblocks))
      :action (lambda () (org-update-all-dblocks)))
     
     (init-dwim-make-action
      :title "Align all tags"
      :description "Re-align tag columns across all headings"
      :category "Org"
      :priority 50
      :predicate (lambda () (fboundp 'org-align-all-tags))
      :action (lambda () (org-align-all-tags)))
     
     (init-dwim-make-action
      :title "Column view"
      :description "Enter Org column view for this heading"
      :category "Org"
      :priority 42
      :predicate (lambda () (fboundp 'org-columns))
      :action (lambda () (org-columns)))

     (init-dwim-make-action
      :title "Cut subtree"
      :description "Cut this Org subtree to the kill ring"
      :category "Org"
      :priority 67
      :predicate (lambda () (fboundp 'org-cut-subtree))
      :action (lambda () (org-cut-subtree)))

     (init-dwim-make-action
      :title "Copy subtree"
      :description "Copy this Org subtree to the kill ring"
      :category "Org"
      :priority 66
      :predicate (lambda () (fboundp 'org-copy-subtree))
      :action (lambda () (org-copy-subtree)))

     (init-dwim-make-action
      :title "Paste subtree"
      :description "Paste a previously cut/copied Org subtree"
      :category "Org"
      :priority 65
      :predicate (lambda () (fboundp 'org-paste-subtree))
      :action (lambda () (org-paste-subtree)))

     (init-dwim-make-action
      :title "Narrow to subtree"
      :description "Narrow the buffer to show only this subtree"
      :category "Org"
      :priority 64
      :predicate (lambda () (fboundp 'org-narrow-to-subtree))
      :action (lambda () (org-narrow-to-subtree)))

     (init-dwim-make-action
      :title "Mark subtree"
      :description "Select the entire current subtree as the active region"
      :category "Org"
      :priority 63
      :predicate (lambda () (fboundp 'org-mark-subtree))
      :action (lambda () (org-mark-subtree)))

     (init-dwim-make-action
      :title "Sparse tree by tag"
      :description "Show a sparse tree filtered by tag"
      :category "Org"
      :priority 62
      :predicate (lambda () (fboundp 'org-match-sparse-tree))
      :action (lambda () (call-interactively #'org-match-sparse-tree)))

     (init-dwim-make-action
      :title "Insert drawer"
      :description "Insert a named drawer at point"
      :category "Org"
      :priority 55
      :predicate (lambda () (fboundp 'org-insert-drawer))
      :action (lambda () (call-interactively #'org-insert-drawer)))

     (init-dwim-make-action
      :title "Add footnote"
      :description "Insert a footnote reference and definition"
      :category "Org"
      :priority 52
      :predicate (lambda () (fboundp 'org-footnote-action))
      :action (lambda () (org-footnote-action)))

     (init-dwim-make-action
      :title "Generate heading ID"
      :description "Create or return a unique :ID: property for this heading"
      :category "Org"
      :priority 50
      :predicate (lambda () (fboundp 'org-id-get-create))
      :action (lambda ()
                (let ((id (org-id-get-create)))
                  (message "Heading ID: %s" id))))

     (init-dwim-make-action
      :title "Toggle checkbox"
      :description "Toggle the checkbox state at point"
      :category "Org"
      :priority 48
      :predicate (lambda () (fboundp 'org-toggle-checkbox))
      :action (lambda () (org-toggle-checkbox)))

     (init-dwim-make-action
      :title "Sparse tree by property"
      :description "Show only headings matching a given property value"
      :category "Org"
      :priority 46
      :predicate (lambda () (fboundp 'org-match-sparse-tree))
      :action (lambda () (call-interactively #'org-match-sparse-tree)))

     (init-dwim-make-action
      :title "Export to HTML and open"
      :description "Export the buffer to HTML and open in a browser"
      :category "Org"
      :priority 44
      :predicate (lambda () (fboundp 'org-html-export-to-html))
      :action (lambda ()
                (let ((file (org-html-export-to-html)))
                  (browse-url (concat "file://" (expand-file-name file))))))

     (init-dwim-make-action
      :title "Insert capture template"
      :description "Run org-capture with a prompted template key"
      :category "Org"
      :priority 42
      :predicate (lambda () (fboundp 'org-capture))
      :action (lambda () (call-interactively #'org-capture))))))

;;; ── Programming ──────────────────────────────────────────────────────────

(defun init-dwim-programming-provider ()
  "Return actions relevant to programming buffers."
  (when (derived-mode-p 'prog-mode)
    (list
     (init-dwim-make-action
      :title "Open related test/source file"
      :description "Switch between implementation and test file when possible"
      :category "Code"
      :priority 74
      :predicate (lambda ()
                   (or (fboundp 'projectile-toggle-between-implementation-and-test)
                       (fboundp 'ff-find-other-file)))
      :action (lambda ()
                (cond
                 ((fboundp 'projectile-toggle-between-implementation-and-test)
                  (projectile-toggle-between-implementation-and-test))
                 ((fboundp 'ff-find-other-file)
                  (ff-find-other-file))
                 (t
                  (user-error "No related-file command available")))))

     (init-dwim-make-action
      :title "Imenu jump"
      :description "Jump to a definition via imenu"
      :category "Code"
      :priority 73
      :predicate (lambda ()
                   (or (fboundp 'consult-imenu)
                       (fboundp 'imenu)))
      :action (lambda ()
                (if (fboundp 'consult-imenu)
                    (consult-imenu)
                  (call-interactively #'imenu))))

     (init-dwim-make-action
      :title "Toggle comment (line)"
      :description "Comment or uncomment the current line"
      :category "Code"
      :priority 67
      :predicate (lambda () (not (use-region-p)))
      :action (lambda ()
                (comment-or-uncomment-region
                 (line-beginning-position)
                 (line-end-position))))

     (init-dwim-make-action
      :title "Insert inline doc comment"
      :description "Insert a language-appropriate documentation comment"
      :category "Code"
      :priority 56
      :predicate (lambda ()
                   (or (fboundp 'add-log-current-defun)
                       (derived-mode-p 'emacs-lisp-mode 'python-mode
                                       'java-mode 'js-mode 'typescript-mode)))
      :action (lambda ()
                (let* ((defun-name (or (add-log-current-defun) "function"))
                       (doc (read-string
                             (format "Doc comment for %s: " defun-name))))
                  (beginning-of-defun)
                  (open-line 1)
                  (cond
                   ((derived-mode-p 'emacs-lisp-mode)
                    (insert (format ";; %s" doc)))
                   ((derived-mode-p 'python-mode)
                    (insert (format "# %s" doc)))
                   (t
                    (insert (format "// %s" doc)))))))

     (init-dwim-make-action
      :title "Toggle breakpoint"
      :description "Add or remove a breakpoint at the current line"
      :category "Code"
      :priority 62
      :predicate (lambda ()
                   (or (and (fboundp 'dap-breakpoint-toggle)
                            (bound-and-true-p dap-mode))
                       (fboundp 'realgud:cmd-break)))
      :action (lambda ()
                (cond
                 ((and (fboundp 'dap-breakpoint-toggle)
                       (bound-and-true-p dap-mode))
                  (dap-breakpoint-toggle))
                 ((fboundp 'realgud:cmd-break)
                  (realgud:cmd-break))
                 (t (user-error "No breakpoint command available")))))

     (init-dwim-make-action
      :title "Fold / unfold function"
      :description "Toggle code folding for the function at point"
      :category "Code"
      :priority 58
      :predicate (lambda ()
                   (or (fboundp 'hs-toggle-hiding)
                       (fboundp 'evil-toggle-fold)))
      :action (lambda ()
                (cond
                 ((fboundp 'hs-toggle-hiding)
                  (hs-minor-mode 1)
                  (hs-toggle-hiding))
                 ((fboundp 'evil-toggle-fold)
                  (evil-toggle-fold))
                 (t (user-error "No fold command available")))))

     (init-dwim-make-action
      :title "Copy function signature"
      :description "Copy the current defun's signature line to the kill ring"
      :category "Code"
      :priority 50
      :predicate (lambda () (fboundp 'add-log-current-defun))
      :action (lambda ()
                (save-excursion
                  (beginning-of-defun)
                  (let ((sig (buffer-substring-no-properties
                              (line-beginning-position)
                              (line-end-position))))
                    (kill-new sig)
                    (message "Copied: %s" sig))))))))

;;; ── Eglot workspace ───────────────────────────────────────────────────────

(defun init-dwim-eglot-workspace-provider ()
  "Return workspace-level Eglot actions."
  (when (init-dwim-extra--eglot-managed-p)
    (list
     (init-dwim-make-action
      :title "LSP workspace symbols"
      :description "Search workspace symbols through Eglot"
      :category "LSP"
      :priority 91
      :predicate (lambda () (fboundp 'eglot-workspace-symbol))
      :action #'eglot-workspace-symbol)

     (init-dwim-make-action
      :title "LSP organize imports"
      :description "Ask the language server to organize imports"
      :category "LSP"
      :priority 88
      :predicate (lambda () (fboundp 'eglot-code-actions))
      :action
      (lambda ()
        (eglot-code-actions nil nil "source.organizeImports" t)))

     (init-dwim-make-action
      :title "LSP reconnect"
      :description "Reconnect Eglot for this buffer"
      :category "LSP"
      :priority 72
      :predicate (lambda () (fboundp 'eglot-reconnect))
      :action #'eglot-reconnect)

     (init-dwim-make-action
      :title "LSP shutdown server"
      :description "Shutdown the current Eglot server"
      :category "LSP"
      :priority 62
      :predicate (lambda () (fboundp 'eglot-shutdown))
      :action #'eglot-shutdown))))

(defun init-dwim-eglot-extra-provider ()
  "Additional Eglot actions: refactoring code actions, navigation and diagnostics."
  (when (init-dwim-extra--eglot-managed-p)
    (let (actions)
      (push
       (init-dwim-make-action
        :title "LSP extract with code action"
        :description "Ask the language server to extract the selection or expression"
        :category "LSP"
        :priority 87
        :predicate (lambda () (commandp 'eglot-code-action-extract))
        :action (lambda () (call-interactively #'eglot-code-action-extract)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP inline with code action"
        :description "Ask the language server to inline the symbol at point"
        :category "LSP"
        :priority 86
        :predicate (lambda () (commandp 'eglot-code-action-inline))
        :action (lambda () (call-interactively #'eglot-code-action-inline)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP rewrite with code action"
        :description "Ask the language server to rewrite the code at point"
        :category "LSP"
        :priority 85
        :predicate (lambda () (commandp 'eglot-code-action-rewrite))
        :action (lambda () (call-interactively #'eglot-code-action-rewrite)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP find implementation"
        :description "Jump to the implementations of the symbol at point"
        :category "LSP"
        :priority 84
        :predicate (lambda () (commandp 'eglot-find-implementation))
        :action (lambda () (call-interactively #'eglot-find-implementation)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP find type definition"
        :description "Jump to the definition of the type of the symbol at point"
        :category "LSP"
        :priority 83
        :predicate (lambda () (commandp 'eglot-find-typeDefinition))
        :action (lambda () (call-interactively #'eglot-find-typeDefinition)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP format buffer"
        :description "Format the whole buffer with the language server"
        :category "LSP"
        :priority 79
        :predicate (lambda () (commandp 'eglot-format-buffer))
        :action (lambda () (call-interactively #'eglot-format-buffer)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP toggle inlay hints"
        :description "Show or hide type and parameter hints"
        :category "LSP"
        :priority 66
        :predicate (lambda () (commandp 'eglot-inlay-hints-mode))
        :action (lambda () (call-interactively #'eglot-inlay-hints-mode)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP show events buffer"
        :description "Open the protocol log of the language server"
        :category "LSP"
        :priority 56
        :predicate (lambda () (commandp 'eglot-events-buffer))
        :action (lambda () (call-interactively #'eglot-events-buffer)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP show server stderr"
        :description "Open the error output of the language server"
        :category "LSP"
        :priority 55
        :predicate (lambda () (commandp 'eglot-stderr-buffer))
        :action (lambda () (call-interactively #'eglot-stderr-buffer)))
       actions)

      (push
       (init-dwim-make-action
        :title "LSP show workspace configuration"
        :description "Display the settings sent to the language server"
        :category "LSP"
        :priority 54
        :predicate (lambda () (commandp 'eglot-show-workspace-configuration))
        :action (lambda () (call-interactively #'eglot-show-workspace-configuration)))
       actions)
      actions)))

;;; ── Text / Markdown ───────────────────────────────────────────────────────

(defun init-dwim-text-provider ()
  "Return actions relevant to Markdown and text buffers."
  (when (or (init-dwim--markdown-mode-p)
            (init-dwim--text-like-mode-p))
    (let ((word (or (init-dwim--region-string)
                    (init-dwim--symbol-string)
                    (thing-at-point 'word t))))
      (list
       (init-dwim-make-action
        :title "Toggle code folding (hs)"
        :description "Toggle hideshow code folding at point"
        :category "Text"
        :priority 70
        :predicate (lambda ()
                     (and (not (derived-mode-p 'outline-mode 'org-mode))
                          (fboundp 'hs-toggle-hiding)))
        :action (lambda () (hs-toggle-hiding)))

       (init-dwim-make-action
        :title "Fill paragraph"
        :description "Wrap the paragraph at point to fill-column"
        :category "Text"
        :priority 72
        :action (lambda () (fill-paragraph nil)))

       (init-dwim-make-action
        :title "Unfill paragraph"
        :description "Join all lines in the paragraph at point into one"
        :category "Text"
        :priority 70
        :predicate (lambda () (fboundp 'unfill-paragraph))
        :action (lambda ()
                  (let ((fill-column most-positive-fixnum))
                    (fill-paragraph nil))))

       (init-dwim-make-action
        :title "Center line"
        :description "Centre the current line between the margins"
        :category "Text"
        :priority 60
        :action (lambda () (center-line)))

       (init-dwim-make-action
        :title "Count sentences"
        :description "Display sentence count for the buffer or region"
        :category "Text"
        :priority 58
        :action (lambda ()
                  (let* ((beg (if (use-region-p) (region-beginning) (point-min)))
                         (end (if (use-region-p) (region-end) (point-max)))
                         (text (buffer-substring-no-properties beg end))
                         (count (with-temp-buffer
                                  (insert text)
                                  (goto-char (point-min))
                                  (let ((n 0))
                                    (while (forward-sentence 1)
                                      (cl-incf n))
                                    n))))
                    (message "%s: %d sentence(s)"
                             (if (use-region-p) "Region" "Buffer") count))))
       
       (init-dwim-make-action
        :title "Flush lines matching regexp"
        :description "Delete all lines in the buffer (or region) matching a regexp"
        :category "Text"
        :priority 72
        :action (lambda () (call-interactively #'flush-lines)))
       
       (init-dwim-make-action
        :title "Center region"
        :description "Center each line in the region within fill-column"
        :category "Text"
        :priority 48
        :predicate #'use-region-p
        :action (lambda () (center-region (region-beginning) (region-end))))
       
       (init-dwim-make-action
        :title "Generate Org TOC"
        :description "generate or update the Org table of contents"
        :category "Text"
        :priority 55
        :predicate (lambda ()
                     (and (derived-mode-p 'org-mode)
                          (fboundp 'org-make-toc)))
        :action (lambda () (org-make-toc)))))))

;;; ── Markdown ──────────────────────────────────────────────────────────────

(defun init-dwim-markdown-provider ()
  "Return Markdown-specific actions."
  (when (init-dwim--markdown-mode-p)
    (list
     (init-dwim-make-action
      :title "Markdown preview with grip"
      :description "Preview current Markdown file with grip-mode"
      :category "Markdown"
      :priority 90
      :predicate (lambda () (fboundp 'grip-mode))
      :action #'grip-mode)

     (init-dwim-make-action
      :title "Generate Markdown TOC"
      :description "Insert or update a Markdown table of contents"
      :category "Markdown"
      :priority 86
      :predicate (lambda () (fboundp 'markdown-toc-generate-toc))
      :action #'markdown-toc-generate-toc)

     (init-dwim-make-action
      :title "Markdown follow link"
      :description "Open the Markdown link at point"
      :category "Markdown"
      :priority 82
      :predicate (lambda () (fboundp 'markdown-follow-thing-at-point))
      :action #'markdown-follow-thing-at-point)

     (init-dwim-make-action
      :title "Markdown insert link"
      :description "Insert a Markdown link"
      :category "Markdown"
      :priority 72
      :predicate (lambda () (fboundp 'markdown-insert-link))
      :action #'markdown-insert-link)

     (init-dwim-make-action
      :title "Markdown toggle markup hiding"
      :description "Toggle Markdown markup visibility"
      :category "Markdown"
      :priority 60
      :predicate (lambda () (boundp 'markdown-hide-markup))
      :action
      (lambda ()
        (setq-local markdown-hide-markup
                    (not markdown-hide-markup))
        (font-lock-flush))))))

;;; ── Markdown table ────────────────────────────────────────────────────────

(defun init-dwim-markdown-table-provider ()
  "Return actions for Markdown tables when point is inside one."
  (when (init-dwim--markdown-table-p)
    (list
     (init-dwim-make-action
      :title "Align Markdown table"
      :description "Re-align the table at point using markdown-mode"
      :category "MdTable"
      :priority 95
      :predicate (lambda () (fboundp 'markdown-table-align))
      :action (lambda () (markdown-table-align)))

     (init-dwim-make-action
      :title "Insert table row"
      :description "Insert a new row below point"
      :category "MdTable"
      :priority 88
      :predicate (lambda () (fboundp 'markdown-table-insert-row))
      :action (lambda () (markdown-table-insert-row)))

     (init-dwim-make-action
      :title "Insert table column"
      :description "Insert a new column to the right of point"
      :category "MdTable"
      :priority 86
      :predicate (lambda () (fboundp 'markdown-table-insert-column))
      :action (lambda () (markdown-table-insert-column)))

     (init-dwim-make-action
      :title "Delete table row"
      :description "Delete the table row at point"
      :category "MdTable"
      :priority 82
      :predicate (lambda () (fboundp 'markdown-table-delete-row))
      :action (lambda () (markdown-table-delete-row)))

     (init-dwim-make-action
      :title "Delete table column"
      :description "Delete the table column at point"
      :category "MdTable"
      :priority 80
      :predicate (lambda () (fboundp 'markdown-table-delete-column))
      :action (lambda () (markdown-table-delete-column)))

     (init-dwim-make-action
      :title "Move table row up"
      :description "Swap the current row with the one above"
      :category "MdTable"
      :priority 75
      :predicate (lambda () (fboundp 'markdown-table-move-row-up))
      :action (lambda () (markdown-table-move-row-up)))

     (init-dwim-make-action
      :title "Move table row down"
      :description "Swap the current row with the one below"
      :category "MdTable"
      :priority 73
      :predicate (lambda () (fboundp 'markdown-table-move-row-down))
      :action (lambda () (markdown-table-move-row-down)))

     (init-dwim-make-action
      :title "Sort table column"
      :description "Sort the table by the column at point"
      :category "MdTable"
      :priority 68
      :predicate (lambda () (fboundp 'markdown-table-sort-lines))
      :action (lambda () (markdown-table-sort-lines nil)))

     (init-dwim-make-action
      :title "Convert Markdown table to Org table"
      :description "Replace the current table with an Org-mode table"
      :category "MdTable"
      :priority 55
      :predicate (lambda () (fboundp 'org-table-convert-region))
      :action (lambda ()
                (let ((beg (save-excursion
                             (while (and (not (bobp))
                                         (save-excursion
                                           (beginning-of-line)
                                           (looking-at-p "[ \t]*|")))
                               (forward-line -1))
                             (point)))
                      (end (save-excursion
                             (while (and (not (eobp))
                                         (save-excursion
                                           (beginning-of-line)
                                           (looking-at-p "[ \t]*|")))
                               (forward-line 1))
                             (point))))
                  (org-table-convert-region beg end)))))))

;;; ── Dired ─────────────────────────────────────────────────────────────────

(defun init-dwim-find-dired-provider ()
  "Return file-search actions that produce Dired buffers."
  (list
   (init-dwim-make-action
    :title "Find files by name (find-name-dired)"
    :description "Search for files by glob pattern under a directory"
    :category "File"
    :priority 62
    :action (lambda () (call-interactively #'find-name-dired)))

   (init-dwim-make-action
    :title "Find files containing (find-grep-dired)"
    :description "Search for files containing a grep pattern under a directory"
    :category "File"
    :priority 60
    :action (lambda () (call-interactively #'find-grep-dired)))

   (init-dwim-make-action
    :title "Locate file (system locate)"
    :description "Search the system locate database for files by name"
    :category "File"
    :priority 58
    :predicate (lambda () (fboundp 'locate))
    :action (lambda () (call-interactively #'locate)))))

(defun init-dwim-dired-provider ()
  "Return actions relevant to Dired buffers."
  (when (derived-mode-p 'dired-mode)
    (let ((file (ignore-errors (dired-get-file-for-visit))))
      (list
       (init-dwim-make-action
        :title "Rename"
        :description "Rename the Dired file at point"
        :category "Dired"
        :priority 95
        :predicate (lambda () (fboundp 'dired-do-rename))
        :action (lambda () (call-interactively #'dired-do-rename)))

       (init-dwim-make-action
        :title "Copy"
        :description "Copy the Dired file at point"
        :category "Dired"
        :priority 90
        :predicate (lambda () (fboundp 'dired-do-copy))
        :action (lambda () (call-interactively #'dired-do-copy)))

       (init-dwim-make-action
        :title "Delete"
        :description "Delete the Dired file at point"
        :category "Dired"
        :priority 85
        :predicate (lambda () (fboundp 'dired-do-delete))
        :action (lambda () (call-interactively #'dired-do-delete)))

       (init-dwim-make-action
        :title "Compress"
        :description "Compress the Dired file at point"
        :category "Dired"
        :priority 80
        :predicate (lambda () (fboundp 'dired-do-compress))
        :action (lambda () (call-interactively #'dired-do-compress)))

       (init-dwim-make-action
        :title "Git status for directory"
        :description "Open Git status for this Dired directory"
        :category "Dired"
        :priority 70
        :predicate (lambda () (or (fboundp 'magit-status)
                                  (fboundp 'vc-dir)))
        :action (lambda () (init-dwim--open-git-status default-directory)))

       ;; ── New Dired actions ───────────────────────────────────────────────

       (init-dwim-make-action
        :title "Mark by extension"
        :description "Mark all files with a given extension"
        :category "Dired"
        :priority 65
        :predicate (lambda () (fboundp 'dired-mark-files-regexp))
        :action (lambda ()
                  (let ((ext (read-string "Extension (without dot): ")))
                    (dired-mark-files-regexp (format "\\.%s$" ext)))))

       (init-dwim-make-action
        :title "Search file contents"
        :description "Grep inside Dired-marked files"
        :category "Dired"
        :priority 62
        :predicate (lambda () (fboundp 'dired-do-find-regexp))
        :action (lambda () (call-interactively #'dired-do-find-regexp)))

       (init-dwim-make-action
        :title "Diff marked files"
        :description "Show diff between two marked Dired files"
        :category "Dired"
        :priority 58
        :predicate (lambda () (fboundp 'dired-diff))
        :action (lambda () (call-interactively #'dired-diff)))

       (init-dwim-make-action
        :title "Open in wdired"
        :description "Edit file names inline (wdired mode)"
        :category "Dired"
        :priority 55
        :predicate (lambda () (fboundp 'wdired-change-to-wdired-mode))
        :action (lambda () (wdired-change-to-wdired-mode)))

       (init-dwim-make-action
        :title "Sort by date / name / size"
        :description "Toggle or change Dired sort order"
        :category "Dired"
        :priority 50
        :predicate (lambda () (fboundp 'dired-sort-toggle-or-edit))
        :action (lambda () (dired-sort-toggle-or-edit)))

       (init-dwim-make-action
        :title "Create directory"
        :description "Create a new subdirectory here"
        :category "Dired"
        :priority 48
        :predicate (lambda () (fboundp 'dired-create-directory))
        :action (lambda () (call-interactively #'dired-create-directory)))

       (init-dwim-make-action
        :title "Ediff marked files"
        :description "Open Ediff on two marked Dired files"
        :category "Dired"
        :priority 45
        :predicate (lambda () (fboundp 'ediff-files))
        :action (lambda ()
                  (let ((files (dired-get-marked-files)))
                    (if (= (length files) 2)
                        (ediff-files (car files) (cadr files))
                      (user-error "Mark exactly two files for ediff")))))

       (init-dwim-make-action
        :title "Create symlink"
        :description "Create a symbolic link to the file at point"
        :category "Dired"
        :priority 42
        :predicate (lambda () (fboundp 'dired-do-symlink))
        :action (lambda () (call-interactively #'dired-do-symlink)))

       (init-dwim-make-action
        :title "Unmark all"
        :description "Remove all marks in this Dired buffer"
        :category "Dired"
        :priority 38
        :predicate (lambda () (fboundp 'dired-unmark-all-marks))
        :action (lambda () (dired-unmark-all-marks)))

       (init-dwim-make-action
        :title "Open marked files"
        :description "Visit all marked files in separate buffers"
        :category "Dired"
        :priority 36
        :predicate (lambda () (fboundp 'dired-do-find-marked-files))
        :action (lambda () (dired-do-find-marked-files)))

       (init-dwim-make-action
        :title "Copy file list to kill ring"
        :description "Copy the names of all marked files as a newline-separated string"
        :category "Dired"
        :priority 55
        :predicate (lambda () (fboundp 'dired-get-marked-files))
        :action (lambda ()
                  (let ((files (dired-get-marked-files t)))
                    (if files
                        (progn
                          (kill-new (string-join files "\n"))
                          (message "Copied %d file name(s)" (length files)))
                      (message "No files marked")))))

       (init-dwim-make-action
        :title "Async rsync copy"
        :description "Copy marked files to a destination using rsync"
        :category "Dired"
        :priority 52
        :predicate (lambda ()
                     (and (executable-find "rsync")
                          (fboundp 'dired-get-marked-files)))
        :action (lambda ()
                  (let* ((files (dired-get-marked-files))
                         (dest (read-directory-name "rsync destination: ")))
                    (async-shell-command
                     (format "rsync -av %s %s"
                             (mapconcat #'shell-quote-argument files " ")
                             (shell-quote-argument dest))))))
       
       (init-dwim-make-action
        :title "Toggle hidden files"
        :description "Show or hide dot-files via dired-omit-mode"
        :category "Dired"
        :priority 34
        :predicate (lambda () (fboundp 'dired-omit-mode))
        :action (lambda ()
                  (require 'dired-x)
                  (dired-omit-mode 'toggle)
                  (message "Hidden files %s"
                           (if dired-omit-mode "hidden" "visible"))))))))

(defun init-dwim-dired-extra-provider ()
  "Additional Dired actions: paths, external open, git and file statistics."
  (when (derived-mode-p 'dired-mode)
    (let ((file (ignore-errors (dired-get-filename nil t)))
          (marked (ignore-errors (dired-get-marked-files)))
          (in-git (locate-dominating-file default-directory ".git"))
          (actions nil))
      (when file
        (push
         (init-dwim-make-action
          :title "Copy full path"
          :description "Copy the absolute path of the file at point"
          :category "Dired"
          :priority 78
          :action (lambda () (kill-new file) (message "Copied %s" file)))
         actions)

        (push
         (init-dwim-make-action
          :title "Copy file name"
          :description "Copy the name of the file at point without its directory"
          :category "Dired"
          :priority 77
          :action (lambda ()
                    (kill-new (file-name-nondirectory file))
                    (message "Copied %s" (file-name-nondirectory file))))
         actions)

        (push
         (init-dwim-make-action
          :title "Open externally"
          :description "Open the file with the system's default application"
          :category "Dired"
          :priority 74
          :action (lambda () (init-dwim--open-externally file)))
         actions))

      (when marked
        (push
         (init-dwim-make-action
          :title "Run shell command on marked files"
          :description "Run a shell command on the marked files, or the file at point"
          :category "Dired"
          :priority 56
          :predicate (lambda () (commandp 'dired-do-shell-command))
          :action (lambda () (call-interactively #'dired-do-shell-command)))
         actions)

        (push
         (init-dwim-make-action
          :title "Hash marked files"
          :description "List the SHA-256 digest of each marked file"
          :category "Dired"
          :priority 48
          :action (lambda ()
                    (let ((files (seq-filter #'file-regular-p marked)))
                      (unless files (user-error "No regular files selected"))
                      (with-current-buffer (get-buffer-create "*File hashes*")
                        (erase-buffer)
                        (dolist (path files)
                          (insert (or (init-dwim--file-sha256 path) "(file too large)")
                                  "  " (file-name-nondirectory path) "\n"))
                        (goto-char (point-min))
                        (pop-to-buffer (current-buffer))))))
         actions)

        (push
         (init-dwim-make-action
          :title "Show total size of marked files"
          :description "Add up the sizes of the marked files, skipping directories"
          :category "Dired"
          :priority 47
          :action (lambda ()
                    (let* ((files (seq-filter #'file-regular-p marked))
                           (total (apply #'+ (mapcar (lambda (path)
                                                       (file-attribute-size (file-attributes path)))
                                                     files))))
                      (message "%d file(s), %s (directories skipped: %d)"
                               (length files)
                               (file-size-human-readable total 'iec " ")
                               (- (length marked) (length files))))))
         actions)

        (when in-git
          (push
           (init-dwim-make-action
            :title "Git add marked files"
            :description "Stage the marked files, or the file at point"
            :category "Dired"
            :priority 68
            :predicate (lambda () (executable-find "git"))
            :action (lambda ()
                      (if (zerop (apply #'call-process "git" nil nil nil "add" "--" marked))
                          (message "Staged %d item(s)" (length marked))
                        (user-error "git add failed"))))
           actions)

          (push
           (init-dwim-make-action
            :title "Stop tracking marked files"
            :description "Remove the marked files from git while keeping them on disk"
            :category "Dired"
            :priority 52
            :predicate (lambda () (executable-find "git"))
            :action (lambda ()
                      (when (y-or-n-p (format "Remove %d item(s) from the git index? Files stay on disk. "
                                              (length marked)))
                        (if (zerop (apply #'call-process "git" nil nil nil "rm" "--cached" "-r" "--" marked))
                            (message "Untracked %d item(s)" (length marked))
                          (user-error "git rm failed")))))
           actions)))
      actions)))

;;; ── Magit ─────────────────────────────────────────────────────────────────

(defun init-dwim-magit-provider ()
  "Return actions relevant to Magit buffers, plus always-available Magit entry points."
  (let ((in-magit (derived-mode-p 'magit-mode)))
    (append
     ;; ── Always-available Magit entry points (moved from personal-provider) ─
     (list
      (init-dwim-make-action
       :title "Magit status"
       :description "Open Magit for the current repository"
       :category "Git"
       :priority 100
       :predicate (lambda () (fboundp 'magit-status))
       :action (lambda () (call-interactively #'magit-status)))

      (init-dwim-make-action
       :title "Magit project status"
       :description "Open Magit at the current project root"
       :category "Git"
       :priority 98
       :predicate (lambda ()
                    (and (fboundp 'magit-status)
                         (fboundp 'project-current)
                         (project-current nil)))
       :action (lambda ()
                 (magit-status (project-root (project-current t)))))

      (init-dwim-make-action
       :title "Magit dispatch"
       :description "Open Magit transient dispatch"
       :category "Git"
       :priority 92
       :predicate (lambda () (fboundp 'magit-dispatch))
       :action (lambda () (call-interactively #'magit-dispatch)))

      (init-dwim-make-action
       :title "Magit file dispatch"
       :description "Open Magit actions for the current file"
       :category "Git"
       :priority 88
       :predicate (lambda ()
                    (and (init-dwim--buffer-file-p) (fboundp 'magit-file-dispatch)))
       :action (lambda () (call-interactively #'magit-file-dispatch)))

      (init-dwim-make-action
       :title "Magit blame"
       :description "Show git blame annotations for the current file"
       :category "Git"
       :priority 82
       :predicate (lambda ()
                    (and (init-dwim--buffer-file-p) (fboundp 'magit-blame-addition)))
       :action (lambda () (call-interactively #'magit-blame-addition)))

      (init-dwim-make-action
       :title "Magit log all branches"
       :description "Show the log across all branches"
       :category "Git"
       :priority 68
       :predicate (lambda () (fboundp 'magit-log-all))
       :action (lambda () (magit-log-all nil)))

      (init-dwim-make-action
       :title "Magit cherry"
       :description "Show commits not yet upstream (magit-cherry)"
       :category "Git"
       :priority 62
       :predicate (lambda () (fboundp 'magit-cherry))
       :action (lambda () (call-interactively #'magit-cherry)))

      (init-dwim-make-action
       :title "Magit diff unstaged"
       :description "Show a diff of unstaged changes"
       :category "Git"
       :priority 65
       :predicate (lambda () (fboundp 'magit-diff-unstaged))
       :action (lambda () (magit-diff-unstaged)))
      
      (init-dwim-make-action
       :title "Magit blame quit"
       :description "Hide git blame annotations for the current file"
       :category "Git"
       :priority 82
       :predicate (lambda ()
                    (bound-and-true-p magit-blame-mode))
       :action (lambda () (call-interactively #'magit-blame-quit))))

     ;; ── Magit-buffer-specific actions ──────────────────────────────────────
     (when in-magit
       (list
        (init-dwim-make-action
         :title "Stage item"
         :description "Stage item at point"
         :category "Magit"
         :priority 100
         :predicate (lambda () (fboundp 'magit-stage))
         :action (lambda () (call-interactively #'magit-stage)))

        (init-dwim-make-action
         :title "Unstage item"
         :description "Unstage item at point"
         :category "Magit"
         :priority 98
         :predicate (lambda () (fboundp 'magit-unstage))
         :action (lambda () (call-interactively #'magit-unstage)))

        (init-dwim-make-action
         :title "Commit"
         :description "Create a Git commit"
         :category "Magit"
         :priority 90
         :predicate (lambda () (fboundp 'magit-commit-create))
         :action (lambda () (call-interactively #'magit-commit-create)))

        (init-dwim-make-action
         :title "Push"
         :description "Push changes"
         :category "Magit"
         :priority 85
         :predicate (lambda () (fboundp 'magit-push))
         :action (lambda () (call-interactively #'magit-push)))

        (init-dwim-make-action
         :title "Pull"
         :description "Pull changes"
         :category "Magit"
         :priority 84
         :predicate (lambda () (fboundp 'magit-pull))
         :action (lambda () (call-interactively #'magit-pull)))

        (init-dwim-make-action
         :title "Show diff"
         :description "Show diff for item at point"
         :category "Magit"
         :priority 82
         :predicate (lambda () (fboundp 'magit-diff-dwim))
         :action (lambda () (call-interactively #'magit-diff-dwim)))

        (init-dwim-make-action
         :title "Copy commit hash"
         :description "Copy commit hash at point"
         :category "Magit"
         :priority 80
         :predicate (lambda ()
                      (and (fboundp 'magit-thing-at-point)
                           (magit-thing-at-point 'git-revision t)))
         :action (lambda ()
                   (let ((rev (magit-thing-at-point 'git-revision t)))
                     (kill-new rev)
                     (message "Copied revision: %s" rev))))

        (init-dwim-make-action
         :title "Create branch"
         :description "Create and checkout a new Git branch"
         :category "Magit"
         :priority 75
         :predicate (lambda () (fboundp 'magit-branch-create))
         :action (lambda () (call-interactively #'magit-branch-create)))

        (init-dwim-make-action
         :title "Checkout branch"
         :description "Checkout an existing branch"
         :category "Magit"
         :priority 74
         :predicate (lambda () (fboundp 'magit-checkout))
         :action (lambda () (call-interactively #'magit-checkout)))

        (init-dwim-make-action
         :title "Stash changes"
         :description "Stash current working tree changes"
         :category "Magit"
         :priority 72
         :predicate (lambda () (fboundp 'magit-stash))
         :action (lambda () (call-interactively #'magit-stash)))

        (init-dwim-make-action
         :title "Pop stash"
         :description "Apply and drop the top stash"
         :category "Magit"
         :priority 71
         :predicate (lambda () (fboundp 'magit-stash-pop))
         :action (lambda () (call-interactively #'magit-stash-pop)))

        (init-dwim-make-action
         :title "Rebase"
         :description "Start an interactive rebase"
         :category "Magit"
         :priority 70
         :predicate (lambda () (fboundp 'magit-rebase))
         :action (lambda () (call-interactively #'magit-rebase)))

        (init-dwim-make-action
         :title "Cherry pick"
         :description "Cherry-pick commit at point"
         :category "Magit"
         :priority 68
         :predicate (lambda () (fboundp 'magit-cherry-pick))
         :action (lambda () (call-interactively #'magit-cherry-pick)))

        (init-dwim-make-action
         :title "Show log"
         :description "Open the Magit log"
         :category "Magit"
         :priority 65
         :predicate (lambda () (fboundp 'magit-log-current))
         :action (lambda () (magit-log-current nil)))

        (init-dwim-make-action
         :title "Fetch"
         :description "Fetch from a remote"
         :category "Magit"
         :priority 78
         :predicate (lambda () (fboundp 'magit-fetch))
         :action (lambda () (call-interactively #'magit-fetch)))

        (init-dwim-make-action
         :title "Amend last commit"
         :description "Amend the most recent commit"
         :category "Magit"
         :priority 76
         :predicate (lambda () (fboundp 'magit-commit-amend))
         :action (lambda () (call-interactively #'magit-commit-amend)))

        (init-dwim-make-action
         :title "Magit worktree"
         :description "Manage Git worktrees"
         :category "Magit"
         :priority 60
         :predicate (lambda () (fboundp 'magit-worktree))
         :action (lambda () (call-interactively #'magit-worktree)))

        (init-dwim-make-action
         :title "Magit tag"
         :description "Create, list, or delete Git tags"
         :category "Magit"
         :priority 58
         :predicate (lambda () (fboundp 'magit-tag))
         :action (lambda () (call-interactively #'magit-tag)))

        (init-dwim-make-action
         :title "Magit submodule"
         :description "Manage Git submodules"
         :category "Magit"
         :priority 56
         :predicate (lambda () (fboundp 'magit-submodule))
         :action (lambda () (call-interactively #'magit-submodule)))

        (init-dwim-make-action
         :title "Magit reverse"
         :description "Reverse the change at point in the working tree"
         :category "Magit"
         :priority 56
         :predicate (lambda () (fboundp 'magit-reverse))
         :action (lambda () (call-interactively #'magit-reverse)))

        (init-dwim-make-action
         :title "Magit bisect"
         :description "Binary search for the commit that introduced a bug"
         :category "Magit"
         :priority 54
         :predicate (lambda () (fboundp 'magit-bisect))
         :action (lambda () (call-interactively #'magit-bisect))))))))

(defun init-dwim-git-revision-provider ()
  "Actions for a commit SHA or an issue reference at point."
  (unless (file-remote-p default-directory)
    (let (actions)
      (when-let* ((sha (init-dwim--commit-sha-at-point))
                  (full (init-dwim--git-output "rev-parse" "--verify" "--quiet"
                                               (concat sha "^{commit}"))))
        (let ((short (substring full 0 7)))
          (push
           (init-dwim-make-action
            :title (format "Show commit %s" short)
            :description "Open the commit in Magit (or `git show')"
            :category "GitRef"
            :priority 97
            :action (lambda ()
                      (if (fboundp 'magit-show-commit)
                          (magit-show-commit full)
                        (let ((default-directory (init-dwim--project-root)))
                          (shell-command (format "git show %s" full))))))
           actions)

          (push
           (init-dwim-make-action
            :title "Copy full commit hash"
            :description "Copy the full 40-character hash to the kill ring"
            :category "GitRef"
            :priority 90
            :action (lambda () (kill-new full) (message "Copied %s" full)))
           actions)

          (push
           (init-dwim-make-action
            :title "Open commit on forge"
            :description "Open this commit in the browser on the remote forge"
            :category "GitRef"
            :priority 82
            :predicate (lambda () (init-dwim--git-remote-info))
            :action (lambda ()
                      (browse-url
                       (init-dwim--forge-commit-url
                        (or (init-dwim--git-remote-info)
                            (user-error "No parsable origin remote"))
                        full))))
           actions)

          (push
           (init-dwim-make-action
            :title (format "Cherry-pick %s" short)
            :description "Apply this commit onto the current branch"
            :category "GitRef"
            :priority 70
            :action (lambda ()
                      (when (y-or-n-p (format "Cherry-pick %s onto %s? "
                                              short (init-dwim--git-branch)))
                        (if (fboundp 'magit-run-git)
                            (magit-run-git "cherry-pick" full)
                          (init-dwim--run-in-project
                           (format "git cherry-pick %s" full))))))
           actions)

          (push
           (init-dwim-make-action
            :title (format "Checkout %s (detached)" short)
            :description "Check out this commit with a detached HEAD"
            :category "GitRef"
            :priority 66
            :action (lambda ()
                      (when (y-or-n-p (format "Checkout %s? " short))
                        (if (fboundp 'magit-checkout)
                            (magit-checkout full)
                          (init-dwim--run-in-project
                           (format "git checkout %s" full))))))
           actions)))

      (when-let ((ref (init-dwim--issue-reference-at-point)))
        (push
         (init-dwim-make-action
          :title (format "Copy reference %s" ref)
          :description "Copy the issue reference to the kill ring"
          :category "Issue"
          :priority 80
          :action (lambda () (kill-new ref) (message "Copied %s" ref)))
         actions)

        (if (string-prefix-p "#" ref)
            (when (init-dwim--git-remote-info)
              (push
               (init-dwim-make-action
                :title (format "Open %s on forge" ref)
                :description "Open this issue in the browser on the remote forge"
                :category "Issue"
                :priority 94
                :action (lambda ()
                          (browse-url
                           (init-dwim--forge-issue-url
                            (init-dwim--git-remote-info)
                            (substring ref 1)))))
               actions))

          (when init-dwim-issue-tracker-url-format
            (push
             (init-dwim-make-action
              :title (format "Open %s in tracker" ref)
              :description "Open this ticket in the configured issue tracker"
              :category "Issue"
              :priority 94
              :action (lambda ()
                        (browse-url
                         (format init-dwim-issue-tracker-url-format ref))))
             actions))))
      actions)))

(defun init-dwim-git-remote-provider ()
  "Open or share the current file, branch or repo on the origin forge."
  (when-let ((info (init-dwim--git-remote-info)))
    (let ((range (init-dwim--line-range))
          (file (buffer-file-name))
          (actions nil))
      (when file
        (push
         (init-dwim-make-action
          :title "Open on forge (branch, at line)"
          :description "Open this file/line (or region) on the forge"
          :category "Forge"
          :priority 78
          :action (lambda ()
                    (let* ((rel (or (init-dwim--git-relative-path)
                                    (user-error "File is not inside the git work tree")))
                           (br  (init-dwim--git-branch))
                           (rev (if (member br '(nil "HEAD"))
                                    (init-dwim--git-output "rev-parse" "HEAD")
                                  br)))
                      (browse-url (init-dwim--forge-file-url info rev rel range)))))
         actions)

        (push
         (init-dwim-make-action
          :title "Copy permalink (commit-pinned)"
          :description "Copy a link pinned to HEAD, with line or region"
          :category "Forge"
          :priority 76
          :action (lambda ()
                    (let* ((rel (or (init-dwim--git-relative-path)
                                    (user-error "File is not inside the git work tree")))
                           (rev (or (init-dwim--git-output "rev-parse" "HEAD")
                                    (user-error "No commit yet")))
                           (url (init-dwim--forge-file-url info rev rel range)))
                      (kill-new url)
                      (message "Permalink copied (%s; push it for the link to resolve)"
                               (substring rev 0 7)))))
         actions))

      (push
       (init-dwim-make-action
        :title "Open repository on forge"
        :description "Open the repository home page in the browser"
        :category "Forge"
        :priority 60
        :action (lambda () (browse-url (plist-get info :base))))
       actions)

      (push
       (init-dwim-make-action
        :title "Open PR / compare page for branch"
        :description "Open the pull request page for the current branch"
        :category "Forge"
        :priority 70
        :action (lambda ()
                  (let ((br (init-dwim--git-branch)))
                    (when (member br '(nil "HEAD"))
                      (user-error "Not on a branch"))
                    (browse-url (init-dwim--forge-pr-url info br)))))
       actions)

      (when (and (eq (plist-get info :kind) 'github) (executable-find "gh"))
        (push
         (init-dwim-make-action
          :title "gh: view PR in browser"
          :description "Open the current branch's pull request with the gh CLI"
          :category "Forge"
          :priority 66
          :action (lambda () (init-dwim--gh-async "pr" "view" "--web")))
         actions)

        (push
         (init-dwim-make-action
          :title "gh: create PR (web)"
          :description "Start a new pull request in the browser with the gh CLI"
          :category "Forge"
          :priority 64
          :action (lambda () (init-dwim--gh-async "pr" "create" "--web")))
         actions)

        (push
         (init-dwim-make-action
          :title "gh: PR checks"
          :description "Show CI check status for the current pull request"
          :category "Forge"
          :priority 62
          :action (lambda () (init-dwim--run-in-project "gh pr checks")))
         actions)

        (push
         (init-dwim-make-action
          :title "gh: recent workflow runs"
          :description "List the most recent GitHub Actions runs"
          :category "Forge"
          :priority 58
          :action (lambda () (init-dwim--run-in-project "gh run list --limit 10")))
         actions))
      actions)))

(defun init-dwim-git-state-provider ()
  "Actions for an in-progress merge, rebase, cherry-pick or revert."
  (when-let* ((operation (init-dwim--git-operation)))
    (let ((name (symbol-name operation))
          (file (buffer-file-name))
          (actions nil))
      (push
       (init-dwim-make-action
        :title (format "Continue %s" name)
        :description (format "Run `git %s --continue' once the conflicts are resolved" name)
        :category "GitState"
        :priority 98
        :action (lambda ()
                  (init-dwim--run-in-project (format "git %s --continue" name))))
       actions)

      (push
       (init-dwim-make-action
        :title (format "Abort %s" name)
        :description (format "Run `git %s --abort' and restore the previous state" name)
        :category "GitState"
        :priority 70
        :action (lambda ()
                  (when (y-or-n-p (format "Abort the %s in progress? " name))
                    (init-dwim--run-in-project (format "git %s --abort" name)))))
       actions)

      (when (eq operation 'rebase)
        (push
         (init-dwim-make-action
          :title "Skip rebase commit"
          :description "Drop the commit being applied and continue the rebase"
          :category "GitState"
          :priority 80
          :action (lambda ()
                    (init-dwim--run-in-project "git rebase --skip")))
         actions))

      (push
       (init-dwim-make-action
        :title "Open a conflicted file"
        :description "Visit a file with unresolved conflicts at its first marker"
        :category "GitState"
        :priority 92
        :action (lambda ()
                  (let ((files (or (init-dwim--unmerged-files)
                                   (user-error "No unresolved conflicts"))))
                    (init-dwim--visit-conflicted-file
                     (if (cdr files)
                         (completing-read "Conflicted file: " files nil t)
                       (car files))))))
       actions)

      (when file
        (push
         (init-dwim-make-action
          :title "Stage current file as resolved"
          :description "Save the buffer and mark the file as resolved with git add"
          :category "GitState"
          :priority 90
          :action (lambda ()
                    (when (or (not (save-excursion
                                     (goto-char (point-min))
                                     (re-search-forward "^<<<<<<< " nil t)))
                              (y-or-n-p "Conflict markers remain. Stage anyway? "))
                      (save-buffer)
                      (let ((default-directory (init-dwim--project-root)))
                        (call-process "git" nil nil nil "add" "--" file))
                      (message "Staged %s" (file-name-nondirectory file)))))
         actions))
      actions)))

(defun init-dwim-commit-message-provider ()
  "Actions for git commit message buffers."
  (when (init-dwim--commit-message-buffer-p)
    (let (actions)
      (push
       (init-dwim-make-action
        :title "Set conventional-commit prefix"
        :description "feat(scope)!: style prefix on the subject line"
        :category "Commit"
        :priority 96
        :action #'init-dwim--set-conventional-prefix)
       actions)

      (push
       (init-dwim-make-action
        :title "Add ticket from branch name"
        :description "Add a Refs trailer using the ticket id in the branch name"
        :category "Commit"
        :priority 92
        :action (lambda ()
                  (let ((ticket (or (init-dwim--branch-ticket)
                                    (user-error "No ticket id in branch name"))))
                    (init-dwim--insert-commit-trailer "Refs" ticket))))
       actions)

      (push
       (init-dwim-make-action
        :title "Add Co-authored-by trailer"
        :description "Credit another author from the recent commit history"
        :category "Commit"
        :priority 80
        :action (lambda ()
                  (let* ((out (or (init-dwim--git-output "log" "-n" "300" "--format=%aN <%aE>")
                                  (user-error "No commit authors found")))
                         (who (completing-read
                               "Co-author: "
                               (delete-dups (split-string out "\n" t)) nil nil)))
                    (init-dwim--insert-commit-trailer "Co-authored-by" who))))
       actions)

      (push
       (init-dwim-make-action
        :title "Add Signed-off-by trailer"
        :description "Add a Signed-off-by trailer from your git identity"
        :category "Commit"
        :priority 78
        :action (lambda ()
                  (let ((n (init-dwim--git-output "config" "user.name"))
                        (e (init-dwim--git-output "config" "user.email")))
                    (unless (and n e) (user-error "git user.name/user.email not set"))
                    (init-dwim--insert-commit-trailer
                     "Signed-off-by" (format "%s <%s>" n e)))))
       actions)

      (when (init-dwim--gptel-available-p)
        (push
         (init-dwim-make-action
          :title "Draft message with AI from staged diff"
          :description "Inserts a drafted message at the top of the buffer"
          :category "Commit"
          :priority 90
          :action #'init-dwim--ai-draft-commit-message)
         actions))

      (when (fboundp 'magit-diff-staged)
        (push
         (init-dwim-make-action
          :title "Show staged diff"
          :description "Display the changes that will be committed"
          :category "Commit"
          :priority 72
          :action (lambda () (magit-diff-staged)))
         actions))

      (when (fboundp 'with-editor-finish)
        (push
         (init-dwim-make-action
          :title "Finish commit"
          :description "Save the message and create the commit"
          :category "Commit"
          :priority 100
          :action (lambda () (call-interactively #'with-editor-finish)))
         actions))

      (when (fboundp 'with-editor-cancel)
        (push
         (init-dwim-make-action
          :title "Cancel commit"
          :description "Abort the commit and discard the message"
          :category "Commit"
          :priority 60
          :action (lambda () (call-interactively #'with-editor-cancel)))
         actions))
      actions)))

;;; ── Project ───────────────────────────────────────────────────────────────

(defun init-dwim-project-provider ()
  "Return actions relevant to the current project."
  (when-let ((root (init-dwim--project-root)))
    (let ((notes (and init-dwim-project-notes-file
                      (expand-file-name init-dwim-project-notes-file root))))
      (list
       (init-dwim-make-action
        :title "Search project"
        :description "Search in the current project"
        :category "Project"
        :priority 75
        :action (lambda ()
                  (init-dwim--project-search
                   (read-string "Search project for: "
                                (or (let ((region (init-dwim--region-string)))
                                      (deactivate-mark)
                                      region)
                                    (init-dwim--symbol-string)
                                    "")))))

       (init-dwim-make-action
        :title "Search project (deadgrep)"
        :description "Interactive ripgrep results buffer for the current project"
        :category "Project"
        :priority 71
        :predicate (lambda ()
                     (and (fboundp 'deadgrep)
                          (init-dwim--project-detected-p)))
        :action (lambda ()
                  (deadgrep
                   (read-string "Search: "
                                (or (let ((region (init-dwim--region-string)))
                                      (deactivate-mark)
                                      region)
                                    (init-dwim--symbol-string)
                                    "")))))
       
       (init-dwim-make-action
        :title "Open project file"
        :description "Find a file in the current project"
        :category "Project"
        :priority 72
        :action #'init-dwim--find-project-file)

       (init-dwim-make-action
        :title "Switch project"
        :description "Switch to another project"
        :category "Project"
        :priority 68
        :predicate (lambda ()
                     (or (fboundp 'projectile-switch-project)
                         (fboundp 'project-switch-project)))
        :action #'init-dwim--switch-project)

       (init-dwim-make-action
        :title "Run project command"
        :description "Compile or run a project command"
        :category "Project"
        :priority 66
        :action
        (lambda ()
          (let* ((default-directory root)
                 (command (read-shell-command "Project command: "))
                 (compilation-buffer-name-function
                  (lambda (mode)
                    (init-dwim--project-compilation-buffer-name
                     mode default-directory command)))
                 (project-compilation-buffer-name-function
                  compilation-buffer-name-function))
            (compile command))))

       (init-dwim-make-action
        :title "Open project root in Dired"
        :description "Open the project root directory"
        :category "Project"
        :priority 64
        :action #'init-dwim--open-project-dired)

       (init-dwim-make-action
        :title "Open project notes"
        :description "Open the configured project notes file"
        :category "Project"
        :priority 62
        :predicate (lambda () notes)
        :action (lambda () (find-file notes)))

       (init-dwim-make-action
        :title "Kill all project buffers"
        :description "Kill every buffer belonging to the current project"
        :category "Project"
        :priority 42
        :action (lambda ()
                  (when (yes-or-no-p
                         (format "Kill all buffers for project %s? "
                                 (abbreviate-file-name root)))
                    (cond
                     ((fboundp 'projectile-kill-buffers)
                      (projectile-kill-buffers))
                     ((fboundp 'project-kill-buffers)
                      (project-kill-buffers nil))
                     (t
                      (dolist (buf (buffer-list))
                        (when-let ((fname (buffer-file-name buf)))
                          (when (string-prefix-p root fname)
                            (kill-buffer buf)))))))))

       (init-dwim-make-action
        :title "Open project eshell"
        :description "Open an eshell rooted at the project root"
        :category "Project"
        :priority 48
        :action (lambda ()
                  (cond
                   ((fboundp 'projectile-run-eshell)
                    (projectile-run-eshell))
                   (t
                    (let ((default-directory root))
                      (eshell t))))))

       (init-dwim-make-action
        :title "Open project terminal"
        :description "Open a terminal emulator at the project root"
        :category "Project"
        :priority 47
        :predicate (lambda ()
                     (or (fboundp 'projectile-run-vterm)
                         (fboundp 'vterm)
                         (fboundp 'eat)))
        :action (lambda ()
                  (cond
                   ((fboundp 'projectile-run-vterm)
                    (projectile-run-vterm))
                   ((fboundp 'eat)
                    (let ((default-directory root)) (eat)))
                   ((fboundp 'vterm)
                    (let ((default-directory root)) (vterm)))
                   (t
                    (user-error "No terminal command available")))))

       (init-dwim-make-action
        :title "List recent project files"
        :description "Browse recently visited files in this project"
        :category "Project"
        :priority 55
        :predicate (lambda ()
                     (or (fboundp 'projectile-recentf)
                         (fboundp 'consult-recent-file)))
        :action (lambda ()
                  (cond
                   ((fboundp 'projectile-recentf)
                    (projectile-recentf))
                   ((fboundp 'consult-recent-file)
                    (consult-recent-file)))))

       (init-dwim-make-action
        :title "Find TODO/FIXME in project"
        :description "Search for TODO, FIXME, HACK, and XXX annotations"
        :category "Project"
        :priority 52
        :action (lambda ()
                  (init-dwim--project-search
                   "TODO\\|FIXME\\|HACK\\|XXX\\|REVIEW")))

       (init-dwim-make-action
        :title "Open project changelog"
        :description "Open CHANGELOG, HISTORY, or NEWS file in the project root"
        :category "Project"
        :priority 50
        :predicate (lambda ()
                     (cl-some (lambda (f)
                                (init-dwim-extra--project-has-any-file-p
                                 f (concat f ".md") (concat f ".org")
                                 (concat f ".rst") (downcase f)))
                              '("CHANGELOG" "CHANGES" "HISTORY" "NEWS")))
        :action (lambda ()
                  (let ((candidates
                         (cl-remove-if-not
                          #'file-exists-p
                          (mapcan (lambda (base)
                                    (mapcar (lambda (ext)
                                              (expand-file-name
                                               (concat base ext)
                                               (init-dwim--project-root)))
                                            '("" ".md" ".org" ".rst" ".txt")))
                                  '("CHANGELOG" "CHANGES" "HISTORY" "NEWS"
                                    "changelog" "changes" "history" "news")))))
                    (if candidates
                        (find-file (car candidates))
                      (user-error "No changelog file found")))))

       (init-dwim-make-action
        :title "Open project in new frame"
        :description "Switch to a project and open it in a dedicated frame"
        :category "Project"
        :priority 55
        :predicate #'init-dwim--project-detected-p
        :action (lambda ()
                  (let ((frame (make-frame)))
                    (select-frame frame)
                    (init-dwim--switch-project))))

       (init-dwim-make-action
        :title "Toggle whitespace display"
        :description "Show or hide invisible characters (whitespace-mode) in the project"
        :category "Project"
        :priority 40
        :action (lambda ()
                  (if (bound-and-true-p whitespace-mode)
                      (whitespace-mode -1)
                    (whitespace-mode 1))))
       
       (init-dwim-make-action
        :title "Copy project root path"
        :description "Copy the current project root directory to the kill ring"
        :category "Project"
        :priority 38
        :predicate #'init-dwim--project-detected-p
        :action (lambda ()
                  (let ((root (init-dwim--project-root)))
                    (kill-new root)
                    (message "Copied: %s" root))))

       (init-dwim-make-action
        :title "List all project buffers"
        :description "Show all open buffers belonging to this project"
        :category "Project"
        :priority 36
        :predicate #'init-dwim--project-detected-p
        :action (lambda ()
                  (let ((root (init-dwim--project-root)))
                    (ibuffer nil "*Project Buffers*"
                             `((filename . ,root))))))

       (init-dwim-make-action
        :title "Invalidate project cache"
        :description "Clear the Projectile cache for this project"
        :category "Project"
        :priority 30
        :predicate (lambda ()
                     (and (fboundp 'projectile-invalidate-cache)
                          (init-dwim--project-detected-p)))
        :action (lambda ()
                  (projectile-invalidate-cache nil)
                  (message "Project cache invalidated")))
       
       (init-dwim-make-action
        :title "Add project to known list"
        :description "Register a directory as a known project"
        :category "Project"
        :priority 45
        :predicate (lambda ()
                     (or (fboundp 'projectile-add-known-project)
                         (fboundp 'project-remember-project)))
        :action (lambda ()
                  (let ((dir (read-directory-name "Add project: ")))
                    (cond
                     ((fboundp 'projectile-add-known-project)
                      (projectile-add-known-project dir)
                      (message "Project added: %s" dir))
                     ((fboundp 'project-remember-project)
                      (project-remember-project (project-current nil dir))
                      (message "Project remembered: %s" dir))))))))))

(defun init-dwim-project-command-history-provider ()
  "Actions that re-run commands previously run in the current project."
  (when-let* ((root (init-dwim--project-command-root))
              (commands (gethash root init-dwim--project-command-history)))
    (let ((last (car commands))
          (actions nil))
      (push
       (init-dwim-make-action
        :title (format "Re-run `%s'"
                       (truncate-string-to-width last 48 nil nil "…"))
        :description "Run the most recent command of this project again"
        :category "Project"
        :priority 93
        :action (lambda ()
                  (init-dwim--run-in-project last)))
       actions)
      (when (cdr commands)
        (push
         (init-dwim-make-action
          :title "Choose from project command history"
          :description "Pick one of the recent commands run in this project"
          :category "Project"
          :priority 72
          :action (lambda ()
                    (init-dwim--run-in-project
                     (completing-read "Re-run: " commands nil nil))))
         actions))
      (push
       (init-dwim-make-action
        :title "Copy last project command"
        :description "Copy the most recent project command to the kill ring"
        :category "Project"
        :priority 48
        :action (lambda ()
                  (kill-new last)
                  (message "Copied: %s" last)))
       actions)
      actions)))

;;; ── Buffer (NEW) ──────────────────────────────────────────────────────────

(defun init-dwim-buffer-provider ()
  "Return general buffer-management actions."
  (list
   (init-dwim-make-action
    :title "Save buffer to file"
    :description "Save the current buffer to its file"
    :category "Buffer"
    :priority 100
    :predicate (lambda ()
                 (and (init-dwim--buffer-file-p)
                      (buffer-modified-p)))
    :action (lambda () (save-buffer)))

   (init-dwim-make-action
    :title "Revert buffer"
    :description "Reload the current buffer from disk"
    :category "Buffer"
    :priority 85
    :predicate #'init-dwim--buffer-file-p
    :action (lambda () (call-interactively #'revert-buffer)
              (message "Buffer reverted")))

   (init-dwim-make-action
    :title "Rename buffer"
    :description "Rename the current buffer"
    :category "Buffer"
    :priority 80
    :action (lambda () (call-interactively #'rename-buffer)))

   (init-dwim-make-action
    :title "Rename file and buffer"
    :description "Rename the file the buffer is visiting and update the buffer name"
    :category "Buffer"
    :priority 78
    :predicate #'init-dwim--buffer-file-p
    :action (lambda ()
              (let* ((old (buffer-file-name))
                     (new (read-file-name "Rename to: " (file-name-directory old)
                                          nil nil (file-name-nondirectory old))))
                (rename-file old new 1)
                (set-visited-file-name new t t)
                (message "Renamed to %s" new))))

   (init-dwim-make-action
    :title "Kill buffer"
    :description "Kill the current buffer"
    :category "Buffer"
    :priority 75
    :action (lambda () (kill-current-buffer)))

   (init-dwim-make-action
    :title "Clone buffer"
    :description "Create an indirect clone of the current buffer"
    :category "Buffer"
    :priority 60
    :action (lambda () (clone-indirect-buffer nil t)))

   (init-dwim-make-action
    :title "Copy buffer contents"
    :description "Copy the entire buffer text to the kill ring"
    :category "Buffer"
    :priority 55
    :action (lambda ()
              (kill-new (buffer-substring-no-properties (point-min) (point-max)))
              (message "Buffer contents copied (%d chars)"
                       (- (point-max) (point-min)))))

   (init-dwim-make-action
    :title "Copy absolute file path"
    :description "Copy the full path of the file this buffer is visiting"
    :category "Buffer"
    :priority 53
    :predicate #'init-dwim--buffer-file-p
    :action (lambda ()
              (let ((path (buffer-file-name)))
                (kill-new path)
                (message "Copied: %s" path))))

   (init-dwim-make-action
    :title "Toggle read-only"
    :description "Toggle the buffer's read-only state"
    :category "Buffer"
    :priority 48
    :action (lambda () (read-only-mode 'toggle)
              (message "Buffer is now %s"
                       (if buffer-read-only "read-only" "writable"))))

   (init-dwim-make-action
    :title "Toggle auto-fill"
    :description "Toggle automatic line-wrapping in this buffer"
    :category "Buffer"
    :priority 40
    :action (lambda () (auto-fill-mode 'toggle)
              (message "Auto-fill %s"
                       (if auto-fill-function "on" "off"))))

   (init-dwim-make-action
    :title "Set coding system"
    :description "Change the coding system used to save this buffer"
    :category "Buffer"
    :priority 35
    :action (lambda () (call-interactively #'set-buffer-file-coding-system)))

   (init-dwim-make-action
    :title "Whitespace cleanup"
    :description "Remove trailing whitespace and normalize the buffer"
    :category "Buffer"
    :priority 38
    :action (lambda ()
              (whitespace-cleanup)
              (message "Whitespace cleaned")))

   (init-dwim-make-action
    :title "Switch to scratch buffer"
    :description "Jump to the *scratch* buffer"
    :category "Buffer"
    :priority 30
    :action (lambda () (switch-to-buffer "*scratch*")))

   (init-dwim-make-action
    :title "Open current file in other window"
    :description "Open the current file's path in another window"
    :category "Buffer"
    :priority 32
    :predicate #'init-dwim--buffer-file-p
    :action (lambda () (find-file-other-window (buffer-file-name))))

   (init-dwim-make-action
    :title "Switch to buffer"
    :description "Switch to another buffer by name"
    :category "Buffer"
    :priority 92
    :action (lambda ()
              (if (fboundp 'consult-buffer)
                  (consult-buffer)
                (call-interactively #'switch-to-buffer))))

   (init-dwim-make-action
    :title "Kill all unmodified buffers"
    :description "Kill every buffer that has no unsaved changes"
    :category "Buffer"
    :priority 25
    :action (lambda ()
              (when (yes-or-no-p "Kill all unmodified buffers? ")
                (let ((count 0))
                  (dolist (buf (buffer-list))
                    (unless (or (buffer-modified-p buf)
                                (get-buffer-process buf)
                                (string-prefix-p " " (buffer-name buf)))
                      (kill-buffer buf)
                      (cl-incf count)))
                  (message "Killed %d buffer(s)" count)))))

   (init-dwim-make-action
    :title "Diff buffer against file"
    :description "Show what has changed since the last save"
    :category "Buffer"
    :priority 36
    :predicate #'init-dwim--buffer-file-p
    :action (lambda () (diff-buffer-with-file (current-buffer))))

   (init-dwim-make-action
    :title "Bury buffer"
    :description "Move the current buffer to the back of the buffer list"
    :category "Buffer"
    :priority 22
    :action (lambda () (bury-buffer)))

   (init-dwim-make-action
    :title "Open ibuffer"
    :description "Open the full interactive buffer manager"
    :category "Buffer"
    :priority 88
    :action (lambda () (ibuffer)))

   (init-dwim-make-action
    :title "Set major mode"
    :description "Change the major mode of this buffer"
    :category "Buffer"
    :priority 20
    :action (lambda ()
              (let* ((modes (cl-remove-if-not
                             (lambda (s) (string-suffix-p "-mode" (symbol-name s)))
                             (apropos-internal "" #'commandp)))
                     (choice (completing-read
                              "Major mode: "
                              (mapcar #'symbol-name modes)
                              nil t nil nil
                              (symbol-name major-mode))))
                (funcall (intern choice)))))

   (init-dwim-make-action
    :title "Toggle word-wrap"
    :description "Toggle wrapping of long lines at word boundaries"
    :category "Buffer"
    :priority 39
    :action (lambda ()
              (toggle-word-wrap)
              (message "Word-wrap %s"
                       (if word-wrap "on" "off"))))

   (init-dwim-make-action
    :title "Toggle whitespace-mode"
    :description "Show or hide invisible characters in this buffer"
    :category "Buffer"
    :priority 38
    :action (lambda ()
              (whitespace-mode 'toggle)))

   (init-dwim-make-action
    :title "Word and line count"
    :description "Show a detailed count of words, lines, chars, and sentences"
    :category "Buffer"
    :priority 50
    :action (lambda ()
              (let* ((beg (if (use-region-p) (region-beginning) (point-min)))
                     (end (if (use-region-p) (region-end) (point-max)))
                     (words (count-words beg end))
                     (lines (count-lines beg end))
                     (chars (- end beg)))
                (message "%s — %d words, %d lines, %d chars"
                         (if (use-region-p) "Region" "Buffer")
                         words lines chars))))
   
   (init-dwim-make-action
    :title "Toggle relative line numbers"
    :description "Switch between absolute and relative line number display"
    :category "Buffer"
    :priority 34
    :predicate (lambda () (bound-and-true-p display-line-numbers-mode))
    :action (lambda ()
              (if (eq display-line-numbers 'relative)
                  (setq-local display-line-numbers t)
                (setq-local display-line-numbers 'relative))
              (message "Line numbers: %s"
                       (if (eq display-line-numbers 'relative)
                           "relative" "absolute"))))

   (init-dwim-make-action
    :title "Lock buffer"
    :description "Prevent the current window from switching to another buffer"
    :category "Buffer"
    :priority 32
    :action (lambda ()
              (set-window-dedicated-p (selected-window)
                                      (not (window-dedicated-p)))
              (message "Window %s"
                       (if (window-dedicated-p)
                           "locked (dedicated)" "unlocked"))))

   (init-dwim-make-action
    :title "Mark buffer as modified"
    :description "Force the buffer's modified flag on or off"
    :category "Buffer"
    :priority 30
    :action (lambda ()
              (set-buffer-modified-p (not (buffer-modified-p)))
              (message "Buffer marked as %s"
                       (if (buffer-modified-p) "modified" "unmodified"))))
   
   (init-dwim-make-action
    :title "Search in buffer"
    :description "Incremental search within buffer"
    :category "Buffer"
    :priority 85
    :action (lambda () (call-interactively #'isearch-forward)))

   (init-dwim-make-action
    :title "Recover file"
    :description "Recover an auto-saved version of the current file"
    :category "Buffer"
    :priority 55
    :predicate (lambda () (and (buffer-file-name)
                               (fboundp 'recover-file)))
    :action (lambda () (recover-file (buffer-file-name))))
   
   (init-dwim-make-action
    :title "Recover session"
    :description "Restore buffers from a previous Emacs auto-save session"
    :category "Buffer"
    :priority 50
    :predicate (lambda () (fboundp 'recover-session))
    :action (lambda () (recover-session)))

   (init-dwim-make-action
    :title "Append region to file"
    :description "Append the selected region to a file on disk"
    :category "Buffer"
    :priority 50
    :predicate #'use-region-p
    :action (lambda ()
              (append-to-file (region-beginning) (region-end)
                              (read-file-name "Append region to file: "))))
   
   (init-dwim-make-action
    :title "View mode (read-only pager)"
    :description "Enter view-mode for read-only paging with q to quit"
    :category "Buffer"
    :priority 45
    :action (lambda () (view-mode 'toggle)))
   
   (init-dwim-make-action
    :title "Hexl mode"
    :description "View/edit the buffer as hex with hexl-mode"
    :category "Buffer"
    :priority 43
    :action (lambda () (hexl-mode)))
   
   (init-dwim-make-action
    :title "Toggle fill-column indicator"
    :description "Show or hide the fill-column ruler line"
    :category "Buffer"
    :priority 37
    :predicate (lambda () (fboundp 'display-fill-column-indicator-mode))
    :action (lambda ()
              (display-fill-column-indicator-mode 'toggle)
              (message "Fill-column indicator %s"
                       (if display-fill-column-indicator "on" "off"))))))

;;; ── IBuffer ───────────────────────────────────────────────────────────────

(defun init-dwim-ibuffer-provider ()
  "Return actions for IBuffer buffers."
  (when (init-dwim--ibuffer-buffer-p)
    (list
     (init-dwim-make-action
      :title "Visit buffer at point"
      :description "Open the buffer listed at point"
      :category "IBuffer"
      :priority 100
      :predicate (lambda () (fboundp 'ibuffer-visit-buffer))
      :action (lambda () (ibuffer-visit-buffer)))

     (init-dwim-make-action
      :title "Kill marked buffers"
      :description "Delete all buffers marked with 'D'"
      :category "IBuffer"
      :priority 90
      :predicate (lambda () (fboundp 'ibuffer-do-delete))
      :action (lambda () (ibuffer-do-delete)))

     (init-dwim-make-action
      :title "Save marked buffers"
      :description "Save all marked modified buffers"
      :category "IBuffer"
      :priority 88
      :predicate (lambda () (fboundp 'ibuffer-do-save))
      :action (lambda () (ibuffer-do-save)))

     (init-dwim-make-action
      :title "Mark by major mode"
      :description "Mark all buffers with a given major mode"
      :category "IBuffer"
      :priority 82
      :predicate (lambda () (fboundp 'ibuffer-mark-by-mode))
      :action (lambda () (call-interactively #'ibuffer-mark-by-mode)))

     (init-dwim-make-action
      :title "Mark by name regexp"
      :description "Mark all buffers whose name matches a regexp"
      :category "IBuffer"
      :priority 80
      :predicate (lambda () (fboundp 'ibuffer-mark-by-name-regexp))
      :action (lambda () (call-interactively #'ibuffer-mark-by-name-regexp)))

     (init-dwim-make-action
      :title "Unmark all buffers"
      :description "Remove all marks from the ibuffer list"
      :category "IBuffer"
      :priority 75
      :predicate (lambda () (fboundp 'ibuffer-unmark-all-marks))
      :action (lambda () (ibuffer-unmark-all-marks)))

     (init-dwim-make-action
      :title "Filter by project"
      :description "Show only buffers belonging to the current project"
      :category "IBuffer"
      :priority 70
      :predicate (lambda ()
                   (and (fboundp 'ibuffer-filter-by-directory)
                        (init-dwim--project-detected-p)))
      :action (lambda ()
                (ibuffer-filter-by-directory (init-dwim--project-root))))

     (init-dwim-make-action
      :title "Group by project"
      :description "Organise ibuffer groups by projectile project"
      :category "IBuffer"
      :priority 68
      :predicate (lambda () (fboundp 'ibuffer-projectile-set-filter-groups))
      :action (lambda () (ibuffer-projectile-set-filter-groups)))

     (init-dwim-make-action
      :title "Sort by major mode"
      :description "Sort the ibuffer list by major mode"
      :category "IBuffer"
      :priority 62
      :predicate (lambda () (fboundp 'ibuffer-do-sort-by-major-mode))
      :action (lambda () (ibuffer-do-sort-by-major-mode)))

     (init-dwim-make-action
      :title "Update buffer list"
      :description "Refresh the ibuffer display"
      :category "IBuffer"
      :priority 55
      :predicate (lambda () (fboundp 'ibuffer-update))
      :action (lambda () (ibuffer-update nil t))))))

;;; ── Window (NEW) ──────────────────────────────────────────────────────────

(defun init-dwim-window-provider ()
  "Return window management actions."
  (list
   (init-dwim-make-action
    :title "Split window right"
    :description "Split the current window horizontally"
    :category "Window"
    :priority 80
    :action (lambda () (split-window-right) (other-window 1)))

   (init-dwim-make-action
    :title "Split window below"
    :description "Split the current window vertically"
    :category "Window"
    :priority 78
    :action (lambda () (split-window-below) (other-window 1)))

   (init-dwim-make-action
    :title "Delete window"
    :description "Close the current window"
    :category "Window"
    :priority 75
    :predicate (lambda () (> (length (window-list)) 1))
    :action (lambda () (delete-window)))

   (init-dwim-make-action
    :title "Delete other windows"
    :description "Make the current window fill the frame"
    :category "Window"
    :priority 72
    :predicate (lambda () (> (length (window-list)) 1))
    :action (lambda () (delete-other-windows)))

   (init-dwim-make-action
    :title "Balance windows"
    :description "Make all windows the same size"
    :category "Window"
    :priority 65
    :predicate (lambda () (> (length (window-list)) 1))
    :action (lambda () (balance-windows)))

   (init-dwim-make-action
    :title "Swap buffers in windows"
    :description "Swap the buffers of the current and the next window"
    :category "Window"
    :priority 60
    :predicate (lambda () (> (length (window-list)) 1))
    :action (lambda ()
              (let* ((this-win (selected-window))
                     (next-win (next-window))
                     (this-buf (window-buffer this-win))
                     (next-buf (window-buffer next-win)))
                (set-window-buffer this-win next-buf)
                (set-window-buffer next-win this-buf)
                (other-window 1))))

   (init-dwim-make-action
    :title "Rotate windows"
    :description "Rotate all visible windows clockwise"
    :category "Window"
    :priority 55
    :predicate (lambda () (> (length (window-list)) 1))
    :action (lambda ()
              (let* ((wins (window-list))
                     (bufs (mapcar #'window-buffer wins)))
                (cl-loop for win in wins
                         for buf in (append (cdr bufs) (list (car bufs)))
                         do (set-window-buffer win buf)))))

   (init-dwim-make-action
    :title "Other window"
    :description "Move focus to the next window"
    :category "Window"
    :priority 90
    :predicate (lambda () (> (count-windows) 1))
    :action (lambda () (other-window 1)))

   (init-dwim-make-action
    :title "Previous window"
    :description "Move focus to the previous window"
    :category "Window"
    :priority 89
    :predicate (lambda () (> (count-windows) 1))
    :action (lambda () (other-window -1)))

   (init-dwim-make-action
    :title "Windmove left"
    :description "Move to the window on the left"
    :category "Window"
    :priority 86
    :predicate (lambda () (fboundp 'windmove-left))
    :action (lambda () (windmove-left)))

   (init-dwim-make-action
    :title "Windmove right"
    :description "Move to the window on the right"
    :category "Window"
    :priority 85
    :predicate (lambda () (fboundp 'windmove-right))
    :action (lambda () (windmove-right)))

   (init-dwim-make-action
    :title "Windmove up"
    :description "Move to the window above"
    :category "Window"
    :priority 84
    :predicate (lambda () (fboundp 'windmove-up))
    :action (lambda () (windmove-up)))

   (init-dwim-make-action
    :title "Windmove down"
    :description "Move to the window below"
    :category "Window"
    :priority 83
    :predicate (lambda () (fboundp 'windmove-down))
    :action (lambda () (windmove-down)))

   (init-dwim-make-action
    :title "Move buffer to new frame"
    :description "Display the current buffer in a new frame"
    :category "Window"
    :priority 45
    :action (lambda () (make-frame-command)))

   (init-dwim-make-action
    :title "Zoom / toggle frame maximization"
    :description "Maximize or restore the current frame"
    :category "Window"
    :priority 42
    :action (lambda ()
              (cond
               ((fboundp 'toggle-frame-maximized)
                (toggle-frame-maximized))
               (t
                (set-frame-parameter nil 'fullscreen
                                     (if (frame-parameter nil 'fullscreen)
                                         nil 'maximized))))))

   (init-dwim-make-action
    :title "Winner undo"
    :description "Restore the previous window layout (winner-undo)"
    :category "Window"
    :priority 70
    :predicate (lambda () (and (fboundp 'winner-undo)
                               (bound-and-true-p winner-mode)))
    :action (lambda () (winner-undo)))

   (init-dwim-make-action
    :title "Winner redo"
    :description "Re-apply the next window layout (winner-redo)"
    :category "Window"
    :priority 68
    :predicate (lambda () (and (fboundp 'winner-redo)
                               (bound-and-true-p winner-mode)))
    :action (lambda () (winner-redo)))

   (init-dwim-make-action
    :title "Dedicate window"
    :description "Toggle dedicated mode — prevent buffer switching in this window"
    :category "Window"
    :priority 40
    :action (lambda ()
              (let ((dedicated (window-dedicated-p (selected-window))))
                (set-window-dedicated-p (selected-window) (not dedicated))
                (message "Window %s"
                         (if (not dedicated) "dedicated" "undedicated")))))

   (init-dwim-make-action
    :title "Toggle maximise window"
    :description "Toggle between maximised and normal window layout"
    :category "Window"
    :priority 58
    :predicate (lambda () (fboundp 'delete-other-windows))
    :action (lambda ()
              (if (= (count-windows) 1)
                  (winner-undo)
                (delete-other-windows))))

   (init-dwim-make-action
    :title "Toggle side window"
    :description "Show or hide the side windows in the current frame"
    :category "Window"
    :priority 48
    :predicate (lambda () (fboundp 'window-toggle-side-windows))
    :action (lambda () (window-toggle-side-windows)))
   
   (init-dwim-make-action
    :title "Fit window to buffer"
    :description "Shrink the window to fit its buffer contents"
    :category "Window"
    :priority 38
    :predicate (lambda () (fboundp 'fit-window-to-buffer))
    :action (lambda () (fit-window-to-buffer)))))

;;; ── Bookmark (NEW) ────────────────────────────────────────────────────────

(defun init-dwim-bookmark-provider ()
  "Return bookmark management actions."
  (list
   (init-dwim-make-action
    :title "Set bookmark"
    :description "Create a bookmark at the current position"
    :category "Bookmark"
    :priority 80
    :action (lambda () (call-interactively #'bookmark-set)))

   (init-dwim-make-action
    :title "Jump to bookmark"
    :description "Jump to a previously set bookmark"
    :category "Bookmark"
    :priority 78
    :action (lambda ()
              (if (fboundp 'consult-bookmark)
                  (call-interactively #'consult-bookmark)
                (call-interactively #'bookmark-jump))))

   (init-dwim-make-action
    :title "List bookmarks"
    :description "Open the bookmark list buffer"
    :category "Bookmark"
    :priority 70
    :action (lambda () (bookmark-bmenu-list)))

   (init-dwim-make-action
    :title "Delete bookmark"
    :description "Delete a named bookmark"
    :category "Bookmark"
    :priority 55
    :action (lambda () (call-interactively #'bookmark-delete)))

   (init-dwim-make-action
    :title "Bookmark current project"
    :description "Create a bookmark at the current project root"
    :category "Bookmark"
    :priority 54
    :predicate #'init-dwim--project-detected-p
    :action (lambda ()
              (let ((default-directory (init-dwim--project-root)))
                (bookmark-set (read-string "Project bookmark name: "
                                           (file-name-nondirectory
                                            (directory-file-name default-directory)))))))
   (init-dwim-make-action
    :title "Bookmark current directory"
    :description "Create a bookmark for default-directory"
    :category "Bookmark"
    :priority 52
    :action (lambda ()
              (let ((default-directory default-directory))
                (bookmark-set (read-string "Directory bookmark name: "
                                           (file-name-nondirectory
                                            (directory-file-name default-directory)))))))
   (init-dwim-make-action
    :title "Bookmark current Org heading"
    :description "Create a bookmark at the current Org heading"
    :category "Bookmark"
    :priority 58
    :predicate (lambda () (derived-mode-p 'org-mode))
    :action (lambda ()
              (require 'org)
              (org-back-to-heading t)
              (bookmark-set (read-string "Org heading bookmark name: "
                                         (nth 4 (org-heading-components))))))
   
   (init-dwim-make-action
    :title "Save bookmarks"
    :description "Persist all bookmarks to disk"
    :category "Bookmark"
    :priority 45
    :action (lambda () (bookmark-save) (message "Bookmarks saved")))))

;;; ── Snippet (NEW) ─────────────────────────────────────────────────────────

(defun init-dwim-snippet-provider ()
  "Return snippet / abbreviation actions."
  (list
   (init-dwim-make-action
    :title "Expand snippet"
    :description "Expand a yasnippet at point"
    :category "Snippet"
    :priority 85
    :predicate (lambda () (and (fboundp 'yas-expand)
                               (boundp 'yas-minor-mode)
                               yas-minor-mode))
    :action (lambda () (yas-expand)))

   (init-dwim-make-action
    :title "Insert snippet"
    :description "Choose and insert a yasnippet"
    :category "Snippet"
    :priority 80
    :predicate (lambda () (and (fboundp 'yas-insert-snippet)
                               (boundp 'yas-minor-mode)
                               yas-minor-mode))
    :action (lambda () (call-interactively #'yas-insert-snippet)))

   (init-dwim-make-action
    :title "Visit Yasnippet directories"
    :description "Open the first configured snippet directory"
    :category "Snippet"
    :priority 46
    :action (lambda ()
              (let ((dir (car (if (listp yas-snippet-dirs)
                                  yas-snippet-dirs
                                (list yas-snippet-dirs)))))
                (unless dir (user-error "No yas-snippet-dirs configured"))
                (dired dir))))

   (init-dwim-make-action
    :title "Reload Yasnippets"
    :description "Reload all Yasnippet definitions"
    :category "Snippet"
    :priority 45
    :predicate (lambda () (fboundp 'yas-reload-all))
    :action #'yas-reload-all)

   (init-dwim-make-action
    :title "Create mode snippet"
    :description "Create a new snippet for the current major mode"
    :category "Snippet"
    :priority 44
    :predicate (lambda () (fboundp 'yas-new-snippet))
    :action #'yas-new-snippet)

   (init-dwim-make-action
    :title "Create snippet from region"
    :description "Use the active region as the body of a new snippet"
    :category "Snippet"
    :priority 47
    :predicate #'use-region-p
    :action (lambda ()
              (let ((body (buffer-substring-no-properties
                           (region-beginning) (region-end))))
                (yas-new-snippet)
                (goto-char (point-max))
                (insert body))))
   
   (init-dwim-make-action
    :title "List snippets for mode"
    :description "Show all yasnippets available for the current major mode"
    :category "Snippet"
    :priority 60
    :predicate (lambda () (fboundp 'yas-describe-tables))
    :action (lambda () (yas-describe-tables)))))

;;; ── Smerge (NEW) ──────────────────────────────────────────────────────────

(defun init-dwim-smerge-provider ()
  "Return smerge conflict-resolution actions when inside a conflict."
  (when (and (fboundp 'smerge-mode)
             (or (bound-and-true-p smerge-mode)
                 (save-excursion
                   (goto-char (point-min))
                   (re-search-forward "^<<<<<<" nil t))))
    (list
     (init-dwim-make-action
      :title "Keep mine (upper/ours)"
      :description "Resolve conflict by accepting the upper (ours) version"
      :category "Conflict"
      :priority 100
      :predicate (lambda () (fboundp 'smerge-keep-mine))
      :action (lambda () (smerge-keep-mine)))

     (init-dwim-make-action
      :title "Keep theirs (lower)"
      :description "Resolve conflict by accepting the lower (theirs) version"
      :category "Conflict"
      :priority 98
      :predicate (lambda () (fboundp 'smerge-keep-other))
      :action (lambda () (smerge-keep-other)))

     (init-dwim-make-action
      :title "Keep base"
      :description "Resolve conflict by accepting the base version"
      :category "Conflict"
      :priority 95
      :predicate (lambda () (fboundp 'smerge-keep-base))
      :action (lambda () (smerge-keep-base)))

     (init-dwim-make-action
      :title "Keep all (combine)"
      :description "Resolve conflict by keeping all variants"
      :category "Conflict"
      :priority 90
      :predicate (lambda () (fboundp 'smerge-keep-all))
      :action (lambda () (smerge-keep-all)))

     (init-dwim-make-action
      :title "Resolve with Ediff"
      :description "Open Ediff to resolve this conflict interactively"
      :category "Conflict"
      :priority 85
      :predicate (lambda () (fboundp 'smerge-ediff))
      :action (lambda () (smerge-ediff)))

     (init-dwim-make-action
      :title "Next conflict"
      :description "Jump to the next merge conflict in the buffer"
      :category "Conflict"
      :priority 80
      :predicate (lambda () (fboundp 'smerge-next))
      :action (lambda () (smerge-next)))

     (init-dwim-make-action
      :title "Previous conflict"
      :description "Jump to the previous merge conflict in the buffer"
      :category "Conflict"
      :priority 78
      :predicate (lambda () (fboundp 'smerge-prev))
      :action (lambda () (smerge-prev)))

     (init-dwim-make-action
      :title "Auto-resolve all"
      :description "Automatically resolve all unambiguous conflicts"
      :category "Conflict"
      :priority 60
      :predicate (lambda () (fboundp 'smerge-resolve-all))
      :action (lambda () (smerge-resolve-all)
                (message "Auto-resolved conflicts"))))))

;;; ── Diff / Patch (NEW) ────────────────────────────────────────────────────

(defun init-dwim-diff-provider ()
  "Return actions relevant to diff and patch buffers."
  (when (or (derived-mode-p 'diff-mode)
            (derived-mode-p 'ediff-mode))
    (list
     (init-dwim-make-action
      :title "Apply patch"
      :description "Apply the current diff/patch to a file"
      :category "Diff"
      :priority 100
      :predicate (lambda () (fboundp 'diff-apply-hunk))
      :action (lambda () (call-interactively #'diff-apply-hunk)))

     (init-dwim-make-action
      :title "Reverse patch"
      :description "Reverse-apply (undo) the hunk at point"
      :category "Diff"
      :priority 90
      :predicate (lambda () (fboundp 'diff-apply-hunk))
      :action (lambda () (diff-apply-hunk t)))

     (init-dwim-make-action
      :title "Jump to source"
      :description "Jump to the source file location for the hunk at point"
      :category "Diff"
      :priority 85
      :predicate (lambda () (fboundp 'diff-goto-source))
      :action (lambda () (diff-goto-source)))

     (init-dwim-make-action
      :title "Next hunk"
      :description "Move to the next diff hunk"
      :category "Diff"
      :priority 80
      :predicate (lambda () (fboundp 'diff-hunk-next))
      :action (lambda () (diff-hunk-next)))

     (init-dwim-make-action
      :title "Previous hunk"
      :description "Move to the previous diff hunk"
      :category "Diff"
      :priority 78
      :predicate (lambda () (fboundp 'diff-hunk-prev))
      :action (lambda () (diff-hunk-prev)))

     (init-dwim-make-action
      :title "Refine diff hunk"
      :description "Show word-level differences within the hunk at point"
      :category "Diff"
      :priority 72
      :predicate (lambda () (fboundp 'diff-refine-hunk))
      :action (lambda () (diff-refine-hunk)))

     (init-dwim-make-action
      :title "Split hunk"
      :description "Split the hunk at point into two separate hunks"
      :category "Diff"
      :priority 60
      :predicate (lambda () (fboundp 'diff-split-hunk))
      :action (lambda () (diff-split-hunk)))
     
     (init-dwim-make-action
      :title "Copy hunk"
      :description "Copy the hunk at point to the kill ring"
      :category "Diff"
      :priority 65
      :predicate (lambda () (fboundp 'diff-bounds-of-hunk))
      :action (lambda ()
                (let ((bounds (diff-bounds-of-hunk)))
                  (kill-new (buffer-substring-no-properties
                             (car bounds) (cdr bounds)))
                  (message "Hunk copied")))))))

;;; ── Help buffers (NEW) ────────────────────────────────────────────────────

(defun init-dwim-help-provider ()
  "Return actions relevant to help and messages buffers."
  (when (or (derived-mode-p 'help-mode)
            (string= (buffer-name) "*Messages*")
            (string= (buffer-name) "*Warnings*"))
    (list
     (init-dwim-make-action
      :title "Follow link at point"
      :description "Follow the help cross-reference link at point"
      :category "Help"
      :priority 85
      :predicate (lambda ()
                   (and (derived-mode-p 'help-mode)
                        (fboundp 'push-button)))
      :action (lambda () (push-button)))

     (init-dwim-make-action
      :title "Go back in help history"
      :description "Navigate back in the help buffer history"
      :category "Help"
      :priority 80
      :predicate (lambda ()
                   (and (derived-mode-p 'help-mode)
                        (fboundp 'help-go-back)))
      :action (lambda () (help-go-back)))

     (init-dwim-make-action
      :title "Clear messages"
      :description "Erase the *Messages* buffer"
      :category "Help"
      :priority 70
      :predicate (lambda () (string= (buffer-name) "*Messages*"))
      :action (lambda ()
                (let ((inhibit-read-only t))
                  (erase-buffer))
                (message "Messages cleared")))

     (init-dwim-make-action
      :title "Where is"
      :description "Find the key binding for a command"
      :category "Help"
      :priority 58
      :predicate (lambda () (fboundp 'where-is))
      :action (lambda () (call-interactively #'where-is)))

     (init-dwim-make-action
      :title "Info lookup symbol"
      :description "Open Info documentation for a symbol"
      :category "Help"
      :priority 56
      :predicate (lambda () (fboundp 'info-lookup-symbol))
      :action (lambda () (call-interactively #'info-lookup-symbol)))

     (init-dwim-make-action
      :title "View lossage"
      :description "Show the last 300 keystrokes"
      :category "Help"
      :priority 50
      :predicate (lambda () (fboundp 'view-lossage))
      :action (lambda () (view-lossage))))))

;;; ── Evil (NEW) ────────────────────────────────────────────────────────────

(defun init-dwim-evil-provider ()
  "Return actions specific to Evil-mode when it is active."
  (when (and (boundp 'evil-mode) evil-mode)
    (list
     (init-dwim-make-action
      :title "Normal state"
      :description "Switch to Evil normal state"
      :category "Evil"
      :priority 90
      :predicate (lambda () (fboundp 'evil-normal-state))
      :action (lambda () (evil-normal-state)))

     (init-dwim-make-action
      :title "Visual line state"
      :description "Enter Evil visual-line mode"
      :category "Evil"
      :priority 80
      :predicate (lambda () (fboundp 'evil-visual-line))
      :action (lambda () (evil-visual-line)))

     (init-dwim-make-action
      :title "Record macro"
      :description "Start recording an Evil macro (q)"
      :category "Evil"
      :priority 75
      :predicate (lambda () (fboundp 'evil-record-macro))
      :action (lambda () (call-interactively #'evil-record-macro)))

     (init-dwim-make-action
      :title "Execute macro"
      :description "Execute the last recorded Evil macro"
      :category "Evil"
      :priority 72
      :predicate (lambda () (fboundp 'evil-execute-macro))
      :action (lambda () (call-interactively #'evil-execute-macro)))

     (init-dwim-make-action
      :title "Jump to mark"
      :description "Jump to an Evil mark"
      :category "Evil"
      :priority 68
      :predicate (lambda () (fboundp 'evil-goto-mark))
      :action (lambda () (call-interactively #'evil-goto-mark)))

     (init-dwim-make-action
      :title "Show registers"
      :description "Display Evil / Emacs registers"
      :category "Evil"
      :priority 60
      :action (lambda () (view-register nil)))

     (init-dwim-make-action
      :title "Toggle Evil-mode"
      :description "Enable or disable Evil-mode in this buffer"
      :category "Evil"
      :priority 40
      :action (lambda () (evil-mode 'toggle)))

     (init-dwim-make-action
      :title "Set mark"
      :description "Set an Evil mark at point (prompted for register)"
      :category "Evil"
      :priority 65
      :predicate (lambda () (fboundp 'evil-set-marker))
      :action (lambda () (call-interactively #'evil-set-marker)))

     (init-dwim-make-action
      :title "Enter ex command"
      :description "Open Evil's ex command line"
      :category "Evil"
      :priority 58
      :predicate (lambda () (fboundp 'evil-ex))
      :action (lambda () (call-interactively #'evil-ex)))

     (init-dwim-make-action
      :title "Record macro to register"
      :description "Start recording an Evil macro to a named register"
      :category "Evil"
      :priority 56
      :predicate (lambda () (fboundp 'evil-record-macro))
      :action (lambda ()
                (let ((reg (read-char "Record macro to register: ")))
                  (evil-record-macro reg))))

     (init-dwim-make-action
      :title "Surround word at point"
      :description "Wrap the word at point with a delimiter (evil-surround)"
      :category "Evil"
      :priority 54
      :predicate (lambda ()
                   (and (fboundp 'evil-surround-region)
                        (bound-and-true-p evil-surround-mode)))
      :action (lambda ()
                (let ((char (read-char "Surround with: ")))
                  (mark-word)
                  (evil-surround-region (region-beginning) (region-end)
                                        nil char))))

     (init-dwim-make-action
      :title "Open ex command history"
      :description "Browse and re-run previous ex commands"
      :category "Evil"
      :priority 52
      :predicate (lambda () (fboundp 'evil-ex))
      :action (lambda ()
                (let ((cmd (completing-read "Ex history: "
                                            (ring-elements evil-ex-history))))
                  (evil-ex cmd))))
     
     (init-dwim-make-action
      :title "Join lines"
      :description "Join the current line with the line below (Evil J)"
      :category "Evil"
      :priority 62
      :predicate (lambda () (fboundp 'evil-join))
      :action (lambda () (call-interactively #'evil-join))))))

;;; ── Compilation buffer ────────────────────────────────────────────────────

(defun init-dwim-compile-provider ()
  "Return actions specific to compilation-mode buffers."
  (when (init-dwim--compile-buffer-p)
    (list
     (init-dwim-make-action
      :title "Recompile"
      :description "Re-run the last compilation command"
      :category "Compile"
      :priority 100
      :predicate (lambda () (fboundp 'recompile))
      :action (lambda () (recompile)))

     (init-dwim-make-action
      :title "Next compile error"
      :description "Jump to the next compilation error"
      :category "Compile"
      :priority 95
      :predicate (lambda () (fboundp 'compilation-next-error))
      :action (lambda () (compilation-next-error 1)))

     (init-dwim-make-action
      :title "Previous compile error"
      :description "Jump to the previous compilation error"
      :category "Compile"
      :priority 93
      :predicate (lambda () (fboundp 'compilation-previous-error))
      :action (lambda () (compilation-previous-error 1)))

     (init-dwim-make-action
      :title "Jump to error at point"
      :description "Visit the source location for the error at point"
      :category "Compile"
      :priority 90
      :predicate (lambda () (fboundp 'compile-goto-error))
      :action (lambda () (compile-goto-error)))

     (init-dwim-make-action
      :title "Kill compilation"
      :description "Terminate the running compilation process"
      :category "Compile"
      :priority 85
      :predicate (lambda ()
                   (and (fboundp 'kill-compilation)
                        (get-buffer-process (current-buffer))))
      :action (lambda () (kill-compilation)))

     (init-dwim-make-action
      :title "Copy error at point"
      :description "Copy the error message at point to the kill ring"
      :category "Compile"
      :priority 75
      :action (lambda ()
                (kill-new (buffer-substring-no-properties
                           (line-beginning-position)
                           (line-end-position)))
                (message "Error line copied")))

     (init-dwim-make-action
      :title "Toggle colour output"
      :description "Toggle ANSI colour rendering in the compilation buffer"
      :category "Compile"
      :priority 60
      :predicate (lambda () (fboundp 'ansi-color-apply-on-region))
      :action (lambda ()
                (let ((inhibit-read-only t))
                  (ansi-color-apply-on-region (point-min) (point-max)))))

     (init-dwim-make-action
      :title "Copy compilation output"
      :description "Copy the entire compilation buffer to the kill ring"
      :category "Compile"
      :priority 60
      :action (lambda ()
                (kill-new (buffer-substring-no-properties (point-min) (point-max)))
                (message "Compilation buffer copied")))

     (init-dwim-make-action
      :title "Save compilation buffer"
      :description "Write the compilation output to a file"
      :category "Compile"
      :priority 55
      :action (lambda ()
                (let ((file (read-file-name "Save output to: " nil "compile.log")))
                  (write-region (point-min) (point-max) file)
                  (message "Saved to %s" file)))))))

;;; ── Tab bar (NEW) ─────────────────────────────────────────────────────────

(defun init-dwim-tab-bar-provider ()
  "Return tab-bar actions when `tab-bar-mode' is active."
  (when (and (fboundp 'tab-bar-mode)
             (bound-and-true-p tab-bar-mode))
    (list
     (init-dwim-make-action
      :title "New tab"
      :description "Create a new tab-bar tab"
      :category "Tab"
      :priority 80
      :action (lambda () (tab-bar-new-tab)))

     (init-dwim-make-action
      :title "Switch tab"
      :description "Switch to another tab by name"
      :category "Tab"
      :priority 78
      :predicate (lambda () (fboundp 'tab-bar-switch-to-tab))
      :action (lambda () (call-interactively #'tab-bar-switch-to-tab)))

     (init-dwim-make-action
      :title "Close tab"
      :description "Close the current tab-bar tab"
      :category "Tab"
      :priority 72
      :action (lambda () (tab-bar-close-tab)))

     (init-dwim-make-action
      :title "Rename tab"
      :description "Rename the current tab-bar tab"
      :category "Tab"
      :priority 68
      :predicate (lambda () (fboundp 'tab-bar-rename-tab))
      :action (lambda () (call-interactively #'tab-bar-rename-tab)))

     (init-dwim-make-action
      :title "Duplicate tab"
      :description "Duplicate the current tab-bar tab"
      :category "Tab"
      :priority 60
      :predicate (lambda () (fboundp 'tab-bar-duplicate-tab))
      :action (lambda () (tab-bar-duplicate-tab)))

     (init-dwim-make-action
      :title "Move tab left"
      :description "Move the current tab one position to the left"
      :category "Tab"
      :priority 50
      :predicate (lambda () (fboundp 'tab-bar-move-tab-backward))
      :action (lambda () (tab-bar-move-tab-backward 1)))

     (init-dwim-make-action
      :title "Move tab right"
      :description "Move the current tab one position to the right"
      :category "Tab"
      :priority 48
      :predicate (lambda () (fboundp 'tab-bar-move-tab))
      :action (lambda () (tab-bar-move-tab 1)))
     
     (init-dwim-make-action
      :title "Undo closed tab"
      :description "Re-open the last closed tab"
      :category "Tab"
      :priority 55
      :predicate (lambda () (fboundp 'tab-bar-undo-close-tab))
      :action (lambda () (tab-bar-undo-close-tab))))))

;;; ── Registers (NEW) ───────────────────────────────────────────────────────

(defun init-dwim-register-provider ()
  "Return register / rectangle actions."
  (list
   (init-dwim-make-action
    :title "Save point to register"
    :description "Record the current position in a register"
    :category "Register"
    :priority 75
    :action (lambda ()
              (let ((reg (read-char "Register: ")))
                (point-to-register reg)
                (message "Point saved to register %c" reg))))

   (init-dwim-make-action
    :title "Jump to register"
    :description "Jump to a position saved in a register"
    :category "Register"
    :priority 73
    :action (lambda ()
              (let ((reg (read-char "Jump to register: ")))
                (jump-to-register reg))))

   (init-dwim-make-action
    :title "Copy region to register"
    :description "Save the selected region text into a register"
    :category "Register"
    :priority 70
    :predicate #'use-region-p
    :action (lambda ()
              (let ((reg (read-char "Register: ")))
                (copy-to-register reg (region-beginning) (region-end))
                (message "Region copied to register %c" reg))))

   (init-dwim-make-action
    :title "Insert register"
    :description "Insert the contents of a register at point"
    :category "Register"
    :priority 68
    :action (lambda ()
              (let ((reg (read-char "Insert register: ")))
                (insert-register reg))))

   (init-dwim-make-action
    :title "List registers"
    :description "Show all saved registers"
    :category "Register"
    :priority 60
    :action (lambda () (list-registers)))

   (init-dwim-make-action
    :title "Save window config to register"
    :description "Store the current window layout in a register"
    :category "Register"
    :priority 48
    :action (lambda ()
              (let ((reg (read-char "Register for window config: ")))
                (window-configuration-to-register reg)
                (message "Window config → register %c. 'Jump to register' to restore" reg))))

   (init-dwim-make-action
    :title "Store number in register"
    :description "Save a number in a named register for macro counter use"
    :category "Register"
    :priority 45
    :action (lambda ()
              (let* ((reg (read-char "Register: "))
                     (n (read-number "Value: " 0)))
                (set-register reg n)
                (message "Register %c = %d" reg n))))

   (init-dwim-make-action
    :title "Append region to register"
    :description "Append the selected text to an existing register's contents"
    :category "Register"
    :priority 42
    :predicate #'use-region-p
    :action (lambda ()
              (let ((reg (read-char "Append to register: ")))
                (append-to-register reg (region-beginning) (region-end))
                (message "Region appended to register %c" reg))))

   (init-dwim-make-action
    :title "Frame config to register"
    :description "Save the current frame configuration to a register"
    :category "Register"
    :priority 40
    :action (lambda ()
              (let ((reg (read-char "Register for frame config: ")))
                (frame-configuration-to-register reg)
                (message "Frame config → register %c" reg))))
   
   (init-dwim-make-action
    :title "Copy rectangle to register"
    :description "Save a rectangle (column selection) to a register"
    :category "Register"
    :priority 50
    :predicate #'use-region-p
    :action (lambda ()
              (let ((reg (read-char "Rectangle register: ")))
                (copy-rectangle-to-register
                 reg (region-beginning) (region-end))
                (message "Rectangle saved to register %c" reg))))))

;;; ── Spelling / prose (NEW) ────────────────────────────────────────────────

(defun init-dwim-spelling-provider ()
  "Return spelling and prose-quality actions."
  (when (or (derived-mode-p 'text-mode)
            (derived-mode-p 'org-mode)
            (derived-mode-p 'markdown-mode)
            ;; Also offer in prog-mode for comments / strings
            (derived-mode-p 'prog-mode))
    (list
     (init-dwim-make-action
      :title "Check spelling (Ispell)"
      :description "Run Ispell spell checker on the buffer or region"
      :category "Spell"
      :priority 80
      :predicate (lambda () (fboundp 'ispell))
      :action (lambda ()
                (if (use-region-p)
                    (ispell-region (region-beginning) (region-end))
                  (ispell))))

     (init-dwim-make-action
      :title "Correct word at point"
      :description "Interactively correct the misspelled word at point"
      :category "Spell"
      :priority 90
      :predicate (lambda () (fboundp 'ispell-word))
      :action (lambda () (ispell-word)))

     (init-dwim-make-action
      :title "Toggle flyspell"
      :description "Enable or disable flyspell in this buffer"
      :category "Spell"
      :priority 70
      :predicate (lambda () (fboundp 'flyspell-mode))
      :action (lambda ()
                (flyspell-mode 'toggle)
                (message "Flyspell %s"
                         (if (bound-and-true-p flyspell-mode) "on" "off"))))

     (init-dwim-make-action
      :title "Flyspell buffer"
      :description "Run flyspell over the whole buffer"
      :category "Spell"
      :priority 65
      :predicate (lambda () (fboundp 'flyspell-buffer))
      :action (lambda () (flyspell-buffer)))

     (init-dwim-make-action
      :title "Next spelling error"
      :description "Jump to the next flyspell error"
      :category "Spell"
      :priority 75
      :predicate (lambda ()
                   (and (fboundp 'flyspell-goto-next-error)
                        (bound-and-true-p flyspell-mode)))
      :action (lambda () (flyspell-goto-next-error)))

     (init-dwim-make-action
      :title "Change dictionary"
      :description "Select the Ispell dictionary to use"
      :category "Spell"
      :priority 50
      :predicate (lambda () (fboundp 'ispell-change-dictionary))
      :action (lambda () (call-interactively #'ispell-change-dictionary)))

     (init-dwim-make-action
      :title "Check grammar (langtool)"
      :description "Run LanguageTool grammar check on the buffer"
      :category "Spell"
      :priority 60
      :predicate (lambda () (fboundp 'langtool-check))
      :action (lambda ()
                (if (use-region-p)
                    (langtool-check (region-beginning) (region-end))
                  (langtool-check))))

     (init-dwim-make-action
      :title "Add word to personal dictionary"
      :description "Add the word at point to the personal Ispell dictionary"
      :category "Spell"
      :priority 68
      :predicate (lambda ()
                   (and (fboundp 'ispell-word)
                        (thing-at-point 'word t)))
      :action (lambda ()
                (let ((word (thing-at-point 'word t)))
                  (ispell-word)
                  (message "Word processed: %s" word))))

     (init-dwim-make-action
      :title "Spell-check region"
      :description "Run Ispell on the active region only"
      :category "Spell"
      :priority 85
      :predicate (lambda ()
                   (and (fboundp 'ispell-region)
                        (use-region-p)))
      :action (lambda ()
                (ispell-region (region-beginning) (region-end))))

     (init-dwim-make-action
      :title "Accept word for session"
      :description "Accept the word at point for this session without adding permanently"
      :category "Spell"
      :priority 67
      :predicate (lambda ()
                   (and (fboundp 'ispell-accept-output)
                        (thing-at-point 'word t)))
      :action (lambda ()
                (let ((word (thing-at-point 'word t)))
                  (ispell-send-string (concat "@" word "\n"))
                  (message "Accepted for session: %s" word))))

     (init-dwim-make-action
      :title "Restart Ispell process"
      :description "Kill and restart the Ispell subprocess"
      :category "Spell"
      :priority 42
      :predicate (lambda () (fboundp 'ispell-kill-ispell))
      :action (lambda ()
                (ispell-kill-ispell t)
                (message "Ispell process restarted")))
     
     (init-dwim-make-action
      :title "Auto-detect and set dictionary"
      :description "Detect buffer language and switch Ispell dictionary"
      :category "Spell"
      :priority 48
      :predicate (lambda ()
                   (and (fboundp 'ispell-change-dictionary)
                        (fboundp 'langdetect-detect)))
      :action (lambda ()
                (let* ((text (buffer-substring-no-properties
                              (point-min) (min (point-max) 1000)))
                       (lang (ignore-errors
                               (car (langdetect-detect text)))))
                  (if lang
                      (progn
                        (ispell-change-dictionary lang)
                        (message "Dictionary set to: %s" lang))
                    (call-interactively #'ispell-change-dictionary))))))))

;;; ── Macro / keyboard (NEW) ────────────────────────────────────────────────

(defun init-dwim-macro-provider ()
  "Return keyboard macro and repeat actions."
  (list
   (init-dwim-make-action
    :title "Start keyboard macro"
    :description "Begin recording a keyboard macro"
    :category "Macro"
    :priority 75
    :predicate (lambda () (not defining-kbd-macro))
    :action (lambda () (kmacro-start-macro nil)
              (message "Keyboard macro recording started — press init-dwim → End macro when done")))

   (init-dwim-make-action
    :title "End keyboard macro"
    :description "Stop recording the current keyboard macro"
    :category "Macro"
    :priority 90
    :predicate (lambda () defining-kbd-macro)
    :action (lambda () (kmacro-end-macro nil)))

   (init-dwim-make-action
    :title "Execute last macro"
    :description "Run the last recorded keyboard macro"
    :category "Macro"
    :priority 80
    :predicate (lambda () (and (not defining-kbd-macro)
                               last-kbd-macro))
    :action (lambda () (call-interactively #'kmacro-call-macro)))

   (init-dwim-make-action
    :title "Name last macro"
    :description "Assign a name to the last keyboard macro"
    :category "Macro"
    :priority 60
    :predicate (lambda () (and last-kbd-macro
                               (not defining-kbd-macro)))
    :action (lambda () (call-interactively #'kmacro-name-last-macro)))

   (init-dwim-make-action
    :title "Edit keyboard macro"
    :description "Open the last macro in an editable buffer"
    :category "Macro"
    :priority 55
    :predicate (lambda () (and last-kbd-macro
                               (not defining-kbd-macro)
                               (fboundp 'edit-kbd-macro)))
    :action (lambda () (edit-kbd-macro (kbd "C-x e"))))

   (init-dwim-make-action
    :title "Apply macro to region lines"
    :description "Execute the last macro once per line in the active region"
    :category "Macro"
    :priority 70
    :predicate (lambda ()
                 (and last-kbd-macro
                      (not defining-kbd-macro)
                      (use-region-p)))
    :action (lambda ()
              (apply-macro-to-region-lines (region-beginning) (region-end))))

   (init-dwim-make-action
    :title "Insert macro counter"
    :description "Insert the current keyboard macro counter value at point"
    :category "Macro"
    :priority 50
    :predicate (lambda () (fboundp 'kmacro-insert-counter))
    :action (lambda () (kmacro-insert-counter nil)))

   (init-dwim-make-action
    :title "Bind macro to key"
    :description "Assign the last macro to a key sequence"
    :category "Macro"
    :priority 48
    :predicate (lambda ()
                 (and last-kbd-macro
                      (not defining-kbd-macro)
                      (fboundp 'kmacro-bind-to-key)))
    :action (lambda () (call-interactively #'kmacro-bind-to-key)))
   
   (init-dwim-make-action
    :title "Repeat last command"
    :description "Repeat the most recently executed command"
    :category "Macro"
    :priority 45
    :action (lambda () (call-interactively #'repeat)))))

;;; ── Narrowing / focus (NEW) ───────────────────────────────────────────────

(defun init-dwim-narrow-provider ()
  "Return narrowing and focus actions."
  (list
   (init-dwim-make-action
    :title "Narrow to defun"
    :description "Show only the current function definition"
    :category "Narrow"
    :priority 80
    :predicate (lambda ()
                 (and (derived-mode-p 'prog-mode)
                      (not (buffer-narrowed-p))))
    :action (lambda () (narrow-to-defun)))

   (init-dwim-make-action
    :title "Narrow to page"
    :description "Show only the current page (delimited by ^L)"
    :category "Narrow"
    :priority 70
    :predicate (lambda () (not (buffer-narrowed-p)))
    :action (lambda () (narrow-to-page)))

   (init-dwim-make-action
    :title "Toggle narrowing"
    :description "Toggle between narrowed and widened view"
    :category "Narrow"
    :priority 75
    :action (lambda ()
              (if (buffer-narrowed-p)
                  (widen)
                (cond
                 ((use-region-p)
                  (narrow-to-region (region-beginning) (region-end)))
                 ((derived-mode-p 'prog-mode) (narrow-to-defun))
                 (t (narrow-to-page))))))

   (init-dwim-make-action
    :title "Narrow to matching lines"
    :description "Show only lines matching a regexp (via keep-lines in clone)"
    :category "Narrow"
    :priority 62
    :action (lambda ()
              (let ((re (read-regexp "Keep lines matching: ")))
                (clone-indirect-buffer nil t)
                (keep-lines re (point-min) (point-max))
                (message "Showing lines matching: %s" re))))

   (init-dwim-make-action
    :title "Narrow to next page"
    :description "Move to the next page delimiter and narrow to that page"
    :category "Narrow"
    :priority 58
    :action (lambda ()
              (widen)
              (forward-page 1)
              (narrow-to-page)
              (message "Narrowed to page")))

   (init-dwim-make-action
    :title "Narrow to previous page"
    :description "Move to the previous page delimiter and narrow to that page"
    :category "Narrow"
    :priority 56
    :action (lambda ()
              (widen)
              (backward-page 1)
              (narrow-to-page)
              (message "Narrowed to page")))
   
   (init-dwim-make-action
    :title "Indirect buffer to region"
    :description "Open a new indirect buffer showing only the selected region"
    :category "Narrow"
    :priority 68
    :predicate #'use-region-p
    :action (lambda ()
              (let ((beg (region-beginning))
                    (end (region-end)))
                (clone-indirect-buffer nil t)
                (narrow-to-region beg end)
                (message "Indirect buffer narrowed to region"))))))

;;; ── Shell / terminal (NEW) ────────────────────────────────────────────────

(defun init-dwim-shell-provider ()
  "Return shell/terminal actions."
  (list
   (init-dwim-make-action
    :title "Open eshell"
    :description "Open an eshell buffer"
    :category "Shell"
    :priority 70
    :action (lambda () (eshell)))

   (init-dwim-make-action
    :title "Open vterm"
    :description "Open a vterm terminal buffer"
    :category "Shell"
    :priority 68
    :predicate (lambda () (fboundp 'vterm))
    :action (lambda () (vterm)))

   (init-dwim-make-action
    :title "Run shell command"
    :description "Run a shell command and show output"
    :category "Shell"
    :priority 65
    :action (lambda () (call-interactively #'shell-command)))

   (init-dwim-make-action
    :title "Async shell command"
    :description "Run a shell command asynchronously"
    :category "Shell"
    :priority 58
    :action (lambda () (call-interactively #'async-shell-command)))

   (init-dwim-make-action
    :title "Send line to eshell"
    :description "Send the current line to a running eshell"
    :category "Shell"
    :priority 55
    :predicate (lambda () (get-buffer "*eshell*"))
    :action (lambda ()
              (let ((line (buffer-substring-no-properties
                           (line-beginning-position)
                           (line-end-position))))
                (with-current-buffer "*eshell*"
                  (goto-char (point-max))
                  (insert line)
                  (eshell-send-input))
                (pop-to-buffer "*eshell*"))))

   (init-dwim-make-action
    :title "Insert shell command output"
    :description "Run a command and insert its stdout at point"
    :category "Shell"
    :priority 50
    :action (lambda ()
              (let ((cmd (read-shell-command "Insert output of: ")))
                (insert (shell-command-to-string cmd)))))

   (init-dwim-make-action
    :title "Run make target"
    :description "Choose and run a target from the project Makefile"
    :category "Shell"
    :priority 63
    :predicate (lambda ()
                 (let ((mk (and (init-dwim--project-root)
                                (expand-file-name "Makefile"
                                                  (init-dwim--project-root)))))
                   (and mk (init-dwim-extra--project-has-file-p mk))))
    :action (lambda ()
              (let* ((root (init-dwim--project-root))
                     (mk (expand-file-name "Makefile" root))
                     (targets
                      (with-temp-buffer
                        (call-process "make" nil t nil "-qp" "-f" mk)
                        (let (ts)
                          (goto-char (point-min))
                          (while (re-search-forward "^\\([a-zA-Z0-9_%-]+\\):" nil t)
                            (push (match-string 1) ts))
                          (delete-dups (nreverse ts)))))
                     (target (completing-read "Make target: " targets nil t)))
                (compile (format "make -C %s %s"
                                 (shell-quote-argument root)
                                 (shell-quote-argument target))))))

   (init-dwim-make-action
    :title "Open eat terminal"
    :description "Open an eat terminal emulator buffer"
    :category "Terminal"
    :priority 72
    :predicate (lambda () (fboundp 'eat))
    :action (lambda () (eat)))

   (init-dwim-make-action
    :title "Open ansi-term"
    :description "Open a full ANSI terminal buffer"
    :category "Terminal"
    :priority 62
    :action (lambda ()
              (let ((shell (or (getenv "SHELL") "/bin/bash")))
                (ansi-term shell))))

   (init-dwim-make-action
    :title "Change default directory"
    :description "Set the working directory for this buffer"
    :category "Shell"
    :priority 48
    :predicate (lambda () (not (init-dwim--eshell-buffer-p)))
    :action (lambda ()
              (let ((dir (read-directory-name "Set default-directory: "
                                              default-directory)))
                (setq-local default-directory dir)
                (message "default-directory → %s" dir))))))

;;; ── Eshell buffer ─────────────────────────────────────────────────────────

(defun init-dwim-eshell-buffer-provider ()
  "Return actions specific to an active Eshell buffer."
  (when (init-dwim--eshell-buffer-p)
    (list
     (init-dwim-make-action
      :title "Send input"
      :description "Send the current eshell input line"
      :category "Eshell"
      :priority 100
      :predicate (lambda () (fboundp 'eshell-send-input))
      :action (lambda () (eshell-send-input)))

     (init-dwim-make-action
      :title "Previous command"
      :description "Recall the previous eshell command"
      :category "Eshell"
      :priority 90
      :predicate (lambda () (fboundp 'eshell-previous-input))
      :action (lambda () (eshell-previous-input 1)))

     (init-dwim-make-action
      :title "Next command"
      :description "Recall the next eshell command"
      :category "Eshell"
      :priority 88
      :predicate (lambda () (fboundp 'eshell-next-input))
      :action (lambda () (eshell-next-input 1)))

     (init-dwim-make-action
      :title "Search eshell history"
      :description "Incrementally search eshell input history"
      :category "Eshell"
      :priority 85
      :predicate (lambda () (fboundp 'eshell-isearch-backward))
      :action (lambda () (eshell-isearch-backward)))

     (init-dwim-make-action
      :title "Clear eshell buffer"
      :description "Erase all output and restart the prompt"
      :category "Eshell"
      :priority 80
      :predicate (lambda () (fboundp 'eshell/clear))
      :action (lambda () (eshell/clear t) (eshell-send-input)))

     (init-dwim-make-action
      :title "Change directory"
      :description "cd to a chosen directory in eshell"
      :category "Eshell"
      :priority 75
      :action (lambda ()
                (let ((dir (read-directory-name "cd to: ")))
                  (eshell/cd dir)
                  (eshell-send-input))))

     (init-dwim-make-action
      :title "cd to project root"
      :description "cd to the current project root in this eshell"
      :category "Eshell"
      :priority 72
      :predicate #'init-dwim--project-detected-p
      :action (lambda ()
                (eshell/cd (init-dwim--project-root))
                (eshell-send-input)))

     (init-dwim-make-action
      :title "Copy last eshell output"
      :description "Copy the output of the last command to the kill ring"
      :category "Eshell"
      :priority 68
      :action (lambda ()
                (save-excursion
                  (let* ((end (eshell-beginning-of-input))
                         (beg (save-excursion
                                (goto-char end)
                                (eshell-previous-prompt 1)
                                (eshell-end-of-input)
                                (forward-line 1)
                                (point))))
                    (kill-new (string-trim
                               (buffer-substring-no-properties beg end)))
                    (message "Last output copied")))))

     (init-dwim-make-action
      :title "Kill eshell process"
      :description "Send SIGINT to the foreground process"
      :category "Eshell"
      :priority 65
      :predicate (lambda () (fboundp 'eshell-interrupt-process))
      :action (lambda () (eshell-interrupt-process))))))

;;; ── Emacs meta-actions (NEW) ──────────────────────────────────────────────

(defun init-dwim-emacs-provider ()
  "Return general Emacs meta-actions."
  (list
   (init-dwim-make-action
    :title "Execute command (M-x)"
    :description "Run any Emacs command by name"
    :category "Emacs"
    :priority 50
    :action (lambda () (call-interactively #'execute-extended-command)))

   (init-dwim-make-action
    :title "Describe key"
    :description "Show the command bound to a key sequence"
    :category "Emacs"
    :priority 48
    :action (lambda () (call-interactively #'describe-key)))

   (init-dwim-make-action
    :title "Describe function"
    :description "Show documentation for a function"
    :category "Emacs"
    :priority 46
    :action (lambda () (call-interactively #'describe-function)))

   (init-dwim-make-action
    :title "Describe variable"
    :description "Show documentation for a variable"
    :category "Emacs"
    :priority 44
    :action (lambda () (call-interactively #'describe-variable)))

   (init-dwim-make-action
    :title "Describe mode"
    :description "Show documentation for the current major mode"
    :category "Emacs"
    :priority 60
    :action (lambda () (call-interactively #'describe-mode)))

   (init-dwim-make-action
    :title "Open Emacs manual"
    :description "Jump to the top of the Emacs manual"
    :category "Emacs"
    :priority 55
    :predicate (lambda () (fboundp 'info))
    :action (lambda () (info "(emacs)")))

   (init-dwim-make-action
    :title "Open init file"
    :description "Visit your Emacs init file"
    :category "Emacs"
    :priority 40
    :action (lambda () (find-file user-init-file)))

   (init-dwim-make-action
    :title "Reload init file"
    :description "Re-evaluate your Emacs init file"
    :category "Emacs"
    :priority 35
    :action (lambda ()
              (when (yes-or-no-p "Reload init file? ")
                (load-file user-init-file)
                (message "Init file reloaded"))))

   (init-dwim-make-action
    :title "Open Customize"
    :description "Open the Emacs customization interface"
    :category "Emacs"
    :priority 30
    :action (lambda () (call-interactively #'customize-group)))

   (init-dwim-make-action
    :title "Toggle line numbers"
    :description "Toggle display-line-numbers-mode"
    :category "Emacs"
    :priority 35
    :action (lambda () (display-line-numbers-mode 'toggle)))

   (init-dwim-make-action
    :title "Toggle truncate lines"
    :description "Toggle whether long lines are truncated or wrapped"
    :category "Emacs"
    :priority 33
    :action (lambda () (toggle-truncate-lines)))

   (init-dwim-make-action
    :title "Set font size"
    :description "Interactively change the font size"
    :category "Emacs"
    :priority 28
    :action (lambda ()
              (let ((size (read-number "Font size (pt): "
                                       (/ (face-attribute 'default :height) 10))))
                (set-face-attribute 'default nil :height (* size 10))
                (message "Font size set to %dpt" size))))

   (init-dwim-make-action
    :title "garbage-collect"
    :description "Run a manual garbage collection cycle"
    :category "Emacs"
    :priority 20
    :action (lambda ()
              (message "GC freed %s" (garbage-collect))))

   (init-dwim-make-action
    :title "Toggle theme"
    :description "Load a different color theme interactively"
    :category "Emacs"
    :priority 25
    :action (lambda ()
              (let ((theme (intern
                            (completing-read "Load theme: "
                                             (mapcar #'symbol-name
                                                     (custom-available-themes))))))
                (mapc #'disable-theme custom-enabled-themes)
                (load-theme theme t)
                (message "Loaded theme: %s" theme))))

   (init-dwim-make-action
    :title "Evaluate expression"
    :description "Evaluate an Elisp expression (M-:)"
    :category "Emacs"
    :priority 42
    :action (lambda () (call-interactively #'eval-expression)))

   (init-dwim-make-action
    :title "Toggle debug-on-quit"
    :description "Enter debugger on C-g when debug-on-quit is on"
    :category "Emacs"
    :priority 30
    :action (lambda ()
              (setq debug-on-quit (not debug-on-quit))
              (message "debug-on-quit: %s"
                       (if debug-on-quit "on" "off"))))

   (init-dwim-make-action
    :title "Open *Backtrace* buffer"
    :description "Jump to the most recent Emacs backtrace"
    :category "Emacs"
    :priority 28
    :predicate (lambda () (get-buffer "*Backtrace*"))
    :action (lambda () (pop-to-buffer "*Backtrace*")))

   (init-dwim-make-action
    :title "Start profiler"
    :description "Begin recording CPU/memory profiling data"
    :category "Emacs"
    :priority 42
    :predicate (lambda () (fboundp 'profiler-start))
    :action (lambda ()
              (profiler-start 'cpu+mem)
              (message "Profiler started (cpu+mem)")))

   (init-dwim-make-action
    :title "Stop profiler and report"
    :description "Stop recording and display the profiler report"
    :category "Emacs"
    :priority 40
    :predicate (lambda ()
                 (and (fboundp 'profiler-stop)
                      (fboundp 'profiler-running-p)
                      (profiler-running-p)))
    :action (lambda ()
              (profiler-stop)
              (profiler-report)))

   (init-dwim-make-action
    :title "Toggle pixel scroll precision"
    :description "Enable or disable smooth pixel-level scrolling"
    :category "Emacs"
    :priority 38
    :predicate (lambda () (fboundp 'pixel-scroll-precision-mode))
    :action (lambda () (pixel-scroll-precision-mode 'toggle)))

   (init-dwim-make-action
    :title "Open scratch in current mode"
    :description "Create a scratch buffer using the current major mode"
    :category "Emacs"
    :priority 36
    :action (lambda ()
              (let ((mode major-mode)
                    (buf (generate-new-buffer
                          (format "*scratch[%s]*" major-mode))))
                (with-current-buffer buf
                  (funcall mode))
                (switch-to-buffer buf))))

   (init-dwim-make-action
    :title "Set tab-width"
    :description "Interactively set the tab display width for this buffer"
    :category "Emacs"
    :priority 34
    :action (lambda ()
              (let ((n (read-number "Tab width: " tab-width)))
                (setq-local tab-width n)
                (message "tab-width set to %d" n))))
   
   (init-dwim-make-action
    :title "adjust global text scale"
    :description "adjust text in every buffer"
    :category "Display"
    :priority 45
    :predicate (lambda () (fboundp 'global-text-scale-adjust))
    :action (lambda ()
              (call-interactively #'global-text-scale-adjust)))
   
   ;; time-stamp
   (init-dwim-make-action
    :title "Update time-stamp"
    :description "Update the Time-stamp: <> header in the current file"
    :category "Emacs"
    :priority 32
    :predicate (lambda ()
                 (and (init-dwim--buffer-file-p)
                      (fboundp 'time-stamp)
                      (save-excursion
                        (goto-char (point-min))
                        (re-search-forward "Time-stamp:" (+ (point-min) 8000) t))))
    :action (lambda () (time-stamp)))

   ;; copyright-update
   (init-dwim-make-action
    :title "Update copyright year"
    :description "Update the year in the file's copyright notice"
    :category "Emacs"
    :priority 30
    :predicate (lambda ()
                 (and (init-dwim--buffer-file-p)
                      (fboundp 'copyright-update)
                      (save-excursion
                        (goto-char (point-min))
                        (re-search-forward "[Cc]opyright" (+ (point-min) 8000) t))))
    :action (lambda () (copyright-update)))

   ;; set-input-method
   (init-dwim-make-action
    :title "Set input method"
    :description "Choose a multilingual input method for this buffer"
    :category "Emacs"
    :priority 28
    :action (lambda () (call-interactively #'set-input-method)))

   (init-dwim-make-action
    :title "Toggle input method"
    :description "Enable or disable the current input method"
    :category "Emacs"
    :priority 27
    :predicate (lambda () current-input-method)
    :action (lambda () (toggle-input-method)))
   
   (init-dwim-make-action
    :title "List all keybindings"
    :description "Open a buffer showing all active key bindings"
    :category "Emacs"
    :priority 26
    :action (lambda () (describe-bindings)))))

(defun init-dwim-session-provider ()
  "Always-available session-level DWIM actions."
  (list
   (init-dwim-make-action
    :title "Save buffers and quit Emacs"
    :description "Run `save-buffers-kill-terminal'"
    :category "Session"
    :priority 95
    :action (lambda ()
              (call-interactively #'save-buffers-kill-terminal)))

   (init-dwim-make-action
    :title "Restart Emacs"
    :description "Restart Emacs if `restart-emacs' is available"
    :category "Session"
    :priority 70
    :predicate (lambda () (fboundp 'restart-emacs))
    :action (lambda ()
              (call-interactively #'restart-emacs)))

   (init-dwim-make-action
    :title "Explain DWIM actions"
    :description "Show why DWIM actions are available or filtered out"
    :category "Session"
    :priority 10
    :predicate (lambda () (fboundp 'init-dwim-explain))
    :action (lambda ()
              (call-interactively #'init-dwim-explain)))

   (init-dwim-make-action
    :title "Suspend / iconify frame"
    :description "Iconify the current Emacs frame"
    :category "Session"
    :priority 40
    :action (lambda () (suspend-zframe)))

   (init-dwim-make-action
    :title "Clear recent files list"
    :description "Run recentf-cleanup to purge stale entries"
    :category "Session"
    :priority 35
    :predicate (lambda () (and (fboundp 'recentf-cleanup)
                               (bound-and-true-p recentf-mode)))
    :action (lambda ()
              (recentf-cleanup)
              (message "recentf list cleaned")))

   (init-dwim-make-action
    :title "List all processes"
    :description "Open the process list buffer"
    :category "Session"
    :priority 30
    :action (lambda () (list-processes)))

   (init-dwim-make-action
    :title "Display memory usage"
    :description "Show a summary of Emacs memory allocation"
    :category "Session"
    :priority 28
    :action (lambda ()
              (let ((counts (memory-use-counts)))
                (message "conses: %d  symbols: %d  strings: %d  vectors: %d  floats: %d"
                         (nth 0 counts) (nth 1 counts) (nth 2 counts)
                         (nth 3 counts) (nth 4 counts)))))

   (init-dwim-make-action
    :title "List active timers"
    :description "Show all currently active Emacs timers"
    :category "Session"
    :priority 26
    :predicate (lambda () (fboundp 'list-timers))
    :action (lambda () (list-timers)))
   
   (init-dwim-make-action
    :title "Save desktop session"
    :description "Persist open buffers to the desktop file"
    :category "Session"
    :priority 32
    :predicate (lambda () (fboundp 'desktop-save-in-desktop-dir))
    :action (lambda ()
              (desktop-save-in-desktop-dir)
              (message "Desktop session saved")))))

;;; ── Proced (process editor) ───────────────────────────────────────────────

(defun init-dwim-proced-provider ()
  "Return actions for proced process-editor buffers."
  (when (init-dwim--proced-buffer-p)
    (list
     (init-dwim-make-action
      :title "Refresh process list"
      :description "Update the proced process list"
      :category "Proced"
      :priority 100
      :predicate (lambda () (fboundp 'proced-update))
      :action (lambda () (proced-update t)))

     (init-dwim-make-action
      :title "Send SIGKILL"
      :description "Kill the marked or current process with SIGKILL"
      :category "Proced"
      :priority 90
      :predicate (lambda () (fboundp 'proced-signal))
      :action (lambda () (proced-signal "KILL")))

     (init-dwim-make-action
      :title "Send SIGTERM"
      :description "Terminate the marked or current process gracefully"
      :category "Proced"
      :priority 88
      :predicate (lambda () (fboundp 'proced-signal))
      :action (lambda () (proced-signal "TERM")))

     (init-dwim-make-action
      :title "Send SIGSTOP"
      :description "Pause (stop) the process at point"
      :category "Proced"
      :priority 80
      :predicate (lambda () (fboundp 'proced-signal))
      :action (lambda () (proced-signal "STOP")))

     (init-dwim-make-action
      :title "Send SIGCONT"
      :description "Continue (resume) the process at point"
      :category "Proced"
      :priority 78
      :predicate (lambda () (fboundp 'proced-signal))
      :action (lambda () (proced-signal "CONT")))

     (init-dwim-make-action
      :title "Sort by CPU usage"
      :description "Sort the process list by CPU percentage"
      :category "Proced"
      :priority 72
      :predicate (lambda () (fboundp 'proced-sort-pcpu))
      :action (lambda () (proced-sort-pcpu)))

     (init-dwim-make-action
      :title "Sort by memory usage"
      :description "Sort the process list by RSS memory"
      :category "Proced"
      :priority 70
      :predicate (lambda () (fboundp 'proced-sort-pmem))
      :action (lambda () (proced-sort-pmem)))

     (init-dwim-make-action
      :title "Filter by user"
      :description "Show only processes owned by a specific user"
      :category "Proced"
      :priority 65
      :predicate (lambda () (fboundp 'proced-filter-interactive))
      :action (lambda () (call-interactively #'proced-filter-interactive)))

     (init-dwim-make-action
      :title "Open proced"
      :description "Open the proced process manager"
      :category "Proced"
      :priority 50
      :predicate (lambda () (fboundp 'proced))
      :action (lambda () (proced))))))

;;; ── Git gutter (NEW) ──────────────────────────────────────────────────────

(defun init-dwim-git-gutter-provider ()
  "Return git-gutter hunk actions when git-gutter-mode is active."
  (when (bound-and-true-p git-gutter-mode)
    (list
     (init-dwim-make-action
      :title "Next changed hunk"
      :description "Jump to the next git-gutter hunk"
      :category "GitGutter"
      :priority 90
      :predicate (lambda () (fboundp 'git-gutter:next-hunk))
      :action (lambda () (git-gutter:next-hunk 1)))

     (init-dwim-make-action
      :title "Previous changed hunk"
      :description "Jump to the previous git-gutter hunk"
      :category "GitGutter"
      :priority 88
      :predicate (lambda () (fboundp 'git-gutter:previous-hunk))
      :action (lambda () (git-gutter:previous-hunk 1)))

     (init-dwim-make-action
      :title "Stage hunk"
      :description "Stage the hunk at point via git-gutter"
      :category "GitGutter"
      :priority 85
      :predicate (lambda () (fboundp 'git-gutter:stage-hunk))
      :action (lambda () (git-gutter:stage-hunk)))

     (init-dwim-make-action
      :title "Revert hunk"
      :description "Revert the hunk at point to the HEAD version"
      :category "GitGutter"
      :priority 80
      :predicate (lambda () (fboundp 'git-gutter:revert-hunk))
      :action (lambda () (git-gutter:revert-hunk)))

     (init-dwim-make-action
      :title "Popup diff for hunk"
      :description "Show the diff popup for the hunk at point"
      :category "GitGutter"
      :priority 75
      :predicate (lambda () (fboundp 'git-gutter:popup-hunk))
      :action (lambda () (git-gutter:popup-hunk))))))

;;; ── Comint / process buffers (NEW) ────────────────────────────────────────

(defun init-dwim-comint-provider ()
  "Return actions relevant to comint/process buffers."
  (when (derived-mode-p 'comint-mode)
    (list
     (init-dwim-make-action
      :title "Clear process output"
      :description "Erase all output in the comint buffer"
      :category "Comint"
      :priority 80
      :predicate (lambda () (fboundp 'comint-clear-buffer))
      :action (lambda () (comint-clear-buffer)))

     (init-dwim-make-action
      :title "Send input"
      :description "Send the current input line to the process"
      :category "Comint"
      :priority 95
      :action (lambda () (comint-send-input)))

     (init-dwim-make-action
      :title "Interrupt process"
      :description "Send interrupt (C-c) to the running process"
      :category "Comint"
      :priority 90
      :predicate (lambda () (fboundp 'comint-interrupt-subjob))
      :action (lambda () (comint-interrupt-subjob)))

     (init-dwim-make-action
      :title "Kill process"
      :description "Kill the process running in this buffer"
      :category "Comint"
      :priority 70
      :predicate (lambda () (get-buffer-process (current-buffer)))
      :action (lambda ()
                (kill-process (get-buffer-process (current-buffer)))
                (message "Process killed")))

     (init-dwim-make-action
      :title "Copy last output"
      :description "Copy the most recent process output to the kill ring"
      :category "Comint"
      :priority 60
      :action (lambda ()
                (save-excursion
                  (let* ((end (point-max))
                         (beg (save-excursion
                                (goto-char end)
                                (comint-previous-prompt 1)
                                (forward-line 1)
                                (point))))
                    (kill-new (buffer-substring-no-properties beg end))
                    (message "Last output copied")))))

     (init-dwim-make-action
      :title "Previous input"
      :description "Recall the previous command from comint history"
      :category "Comint"
      :priority 72
      :predicate (lambda () (fboundp 'comint-previous-input))
      :action (lambda () (comint-previous-input 1)))

     (init-dwim-make-action
      :title "Next input"
      :description "Recall the next command from comint history"
      :category "Comint"
      :priority 70
      :predicate (lambda () (fboundp 'comint-next-input))
      :action (lambda () (comint-next-input 1)))

     (init-dwim-make-action
      :title "Kill current input"
      :description "Delete the text on the current input line"
      :category "Comint"
      :priority 65
      :predicate (lambda () (fboundp 'comint-kill-input))
      :action (lambda () (comint-kill-input)))

     (init-dwim-make-action
      :title "Toggle scroll to bottom"
      :description "Toggle whether output always scrolls to the bottom"
      :category "Comint"
      :priority 40
      :action (lambda ()
                (setq-local comint-scroll-to-bottom-on-output
                            (not comint-scroll-to-bottom-on-output))
                (message "comint scroll-to-bottom: %s"
                         (if comint-scroll-to-bottom-on-output "on" "off"))))
     
     (init-dwim-make-action
      :title "Search input history"
      :description "Search comint input history with isearch"
      :category "Comint"
      :priority 55
      :predicate (lambda () (fboundp 'comint-history-isearch-backward))
      :action (lambda () (comint-history-isearch-backward))))))

;;; ── Xref navigation (NEW) ─────────────────────────────────────────────────

(defun init-dwim-xref-provider ()
  "Return xref navigation history actions in programming buffers."
  (when (derived-mode-p 'prog-mode)
    (list
     (init-dwim-make-action
      :title "Xref go back"
      :description "Go back to the previous xref location"
      :category "Xref"
      :priority 85
      :predicate (lambda () (fboundp 'xref-go-back))
      :action (lambda () (xref-go-back)))

     (init-dwim-make-action
      :title "Xref go forward"
      :description "Go forward to the next xref location"
      :category "Xref"
      :priority 83
      :predicate (lambda () (fboundp 'xref-go-forward))
      :action (lambda () (xref-go-forward)))

     (init-dwim-make-action
      :title "Find definitions in project"
      :description "Find all definitions of a symbol across the project"
      :category "Xref"
      :priority 78
      :predicate (lambda () (fboundp 'xref-find-definitions))
      :action (lambda ()
                (let ((sym (read-string "Find definitions of: "
                                        (init-dwim--symbol-string))))
                  (xref-find-definitions sym))))

     (init-dwim-make-action
      :title "Clear xref marker stack"
      :description "Discard all xref navigation history"
      :category "Xref"
      :priority 45
      :predicate (lambda () (fboundp 'xref-clear-marker-stack))
      :action (lambda ()
                (xref-clear-marker-stack)
                (message "Xref marker stack cleared")))

     (init-dwim-make-action
      :title "List xref locations"
      :description "Re-display the last xref result buffer"
      :category "Xref"
      :priority 65
      :predicate (lambda ()
                   (and (fboundp 'xref-revert-buffer)
                        (get-buffer "*xref*")))
      :action (lambda ()
                (pop-to-buffer "*xref*")))
     
     (init-dwim-make-action
      :title "Find apropos"
      :description "Find symbols matching a pattern via xref-find-apropos"
      :category "Xref"
      :priority 70
      :predicate (lambda () (fboundp 'xref-find-apropos))
      :action (lambda () (call-interactively #'xref-find-apropos))))))

(defun init-dwim-xref-buffer-provider ()
  "Actions for xref result buffers."
  (when (derived-mode-p 'xref--xref-buffer-mode)
    (let (actions)
      (push
       (init-dwim-make-action
        :title "Go to xref"
        :description "Jump to the location on this line and close the results"
        :category "Xref"
        :priority 100
        :predicate (lambda () (commandp 'xref-goto-xref))
        :action (lambda () (call-interactively #'xref-goto-xref)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show xref and keep results"
        :description "Display the location in another window"
        :category "Xref"
        :priority 92
        :predicate (lambda () (commandp 'xref-show-location-at-point))
        :action (lambda () (call-interactively #'xref-show-location-at-point)))
       actions)

      (push
       (init-dwim-make-action
        :title "Next xref"
        :description "Move to the next result"
        :category "Xref"
        :priority 80
        :predicate (lambda () (commandp 'xref-next-line))
        :action (lambda () (call-interactively #'xref-next-line)))
       actions)

      (push
       (init-dwim-make-action
        :title "Previous xref"
        :description "Move to the previous result"
        :category "Xref"
        :priority 78
        :predicate (lambda () (commandp 'xref-prev-line))
        :action (lambda () (call-interactively #'xref-prev-line)))
       actions)

      (push
       (init-dwim-make-action
        :title "Query-replace in xref results"
        :description "Replace a regexp in all the files listed here"
        :category "Xref"
        :priority 74
        :predicate (lambda () (commandp 'xref-query-replace-in-results))
        :action (lambda () (call-interactively #'xref-query-replace-in-results)))
       actions)

      (push
       (init-dwim-make-action
        :title "Close xref results"
        :description "Bury the results buffer and close its window"
        :category "Xref"
        :priority 60
        :action (lambda () (quit-window)))
       actions)
      actions)))

;;; ── Diagnostics (NEW) ─────────────────────────────────────────────────────

(defun init-dwim-diagnostics-provider ()
  "Return diagnostic actions when flycheck or flymake is active.
Flymake-specific actions are included here; init-dwim-flymake-provider
is retained for compatibility but returns nil."
  (when (or (and (boundp 'flymake-mode) flymake-mode)
            (and (boundp 'flycheck-mode) flycheck-mode))
    (list
     (init-dwim-make-action
      :title "Next error"
      :description "Jump to the next diagnostic error"
      :category "Diagnostics"
      :priority 88
      :predicate (lambda () (not (derived-mode-p 'compilation-mode)))
      :action (lambda ()
                (cond
                 ((and (boundp 'flycheck-mode) flycheck-mode
                       (fboundp 'flycheck-next-error))
                  (flycheck-next-error))
                 ((and (boundp 'flymake-mode) flymake-mode
                       (fboundp 'flymake-goto-next-error))
                  (flymake-goto-next-error))
                 (t (next-error)))))

     (init-dwim-make-action
      :title "Previous error"
      :description "Jump to the previous diagnostic error"
      :category "Diagnostics"
      :priority 86
      :predicate (lambda () (not (derived-mode-p 'compilation-mode)))
      :action (lambda ()
                (cond
                 ((and (boundp 'flycheck-mode) flycheck-mode
                       (fboundp 'flycheck-previous-error))
                  (flycheck-previous-error))
                 ((and (boundp 'flymake-mode) flymake-mode
                       (fboundp 'flymake-goto-prev-error))
                  (flymake-goto-prev-error))
                 (t (previous-error)))))

     (init-dwim-make-action
      :title "Clear diagnostics"
      :description "Dismiss all current diagnostic overlays"
      :category "Diagnostics"
      :priority 60
      :action (lambda ()
                (cond
                 ((and (boundp 'flycheck-mode) flycheck-mode
                       (fboundp 'flycheck-clear))
                  (flycheck-clear))
                 ((and (boundp 'flymake-mode) flymake-mode
                       (fboundp 'flymake-start))
                  ;; flymake has no clear; restart to reset overlays
                  (flymake-start t))
                 (t (user-error "No clear command available")))))

     (init-dwim-make-action
      :title "Toggle checker"
      :description "Enable or disable the active checker in this buffer"
      :category "Diagnostics"
      :priority 55
      :action (lambda ()
                (cond
                 ((and (boundp 'flycheck-mode) flycheck-mode
                       (fboundp 'flycheck-mode))
                  (flycheck-mode 'toggle))
                 ((fboundp 'flymake-mode)
                  (flymake-mode 'toggle)))))

     (init-dwim-make-action
      :title "Explain error at point"
      :description "Show a detailed explanation of the diagnostic at point"
      :category "Diagnostics"
      :priority 82
      :predicate (lambda ()
                   (and (boundp 'flycheck-mode) flycheck-mode
                        (fboundp 'flycheck-explain-error-at-point)))
      :action (lambda () (flycheck-explain-error-at-point)))

     ;; Flymake-specific (merged from init-dwim-flymake-provider)
     (init-dwim-make-action
      :title "Flymake: show project diagnostics"
      :description "Open Flymake's project-wide diagnostics buffer"
      :category "Diagnostics"
      :priority 73
      :predicate (lambda ()
                   (and (bound-and-true-p flymake-mode)
                        (fboundp 'flymake-show-project-diagnostics)))
      :action #'flymake-show-project-diagnostics)

     (init-dwim-make-action
      :title "Flymake: start check"
      :description "Ask Flymake to re-check the current buffer"
      :category "Diagnostics"
      :priority 64
      :predicate (lambda ()
                   (and (bound-and-true-p flymake-mode)
                        (fboundp 'flymake-start)))
      :action #'flymake-start)

     (init-dwim-make-action
      :title "Flymake: show diagnostic at point"
      :description "Display Flymake diagnostic details at point"
      :category "Diagnostics"
      :priority 63
      :predicate (lambda ()
                   (and (bound-and-true-p flymake-mode)
                        (fboundp 'flymake-show-diagnostic)))
      :action #'flymake-show-diagnostic))))

(defun init-dwim-diagnostic-at-point-provider ()
  "Actions for the Flymake diagnostic at point (or on the current line)."
  (when (and (bound-and-true-p flymake-mode) (fboundp 'flymake-diagnostics))
    (when-let* ((diag (or (car (flymake-diagnostics (point)))
                          (car (flymake-diagnostics (line-beginning-position)
                                                    (line-end-position)))))
                (text (flymake-diagnostic-text diag)))
      (let* ((code  (init-dwim--diagnostic-code diag))
             (first (car (split-string text "\n")))
             (spec  (init-dwim--diagnostic-suppression code))
             (actions nil))
        (when (init-dwim-extra--eglot-managed-p)
          (push
           (init-dwim-make-action
            :title "Quick-fix diagnostic"
            :description "Apply an LSP quick-fix for the problem here"
            :category "Diagnostic"
            :priority 96
            :predicate (lambda () (fboundp 'eglot-code-action-quickfix))
            :action (lambda () (call-interactively #'eglot-code-action-quickfix)))
           actions))

        (push
         (init-dwim-make-action
          :title "Copy diagnostic message"
          :description "Copy the diagnostic text to the kill ring"
          :category "Diagnostic"
          :priority 90
          :action (lambda () (kill-new text) (message "Copied: %s" first)))
         actions)

        (push
         (init-dwim-make-action
          :title "Search diagnostic on the web"
          :description "Search the web for this diagnostic message"
          :category "Diagnostic"
          :priority 72
          :action (lambda ()
                    (browse-url
                     (format init-dwim-web-search-url
                             (url-hexify-string
                              (format "%s %s"
                                      (replace-regexp-in-string
                                       "-mode\\'" "" (symbol-name major-mode))
                                      first))))))
         actions)

        (when spec
          (push
           (init-dwim-make-action
            :title "Suppress diagnostic with comment"
            :description (format "Insert `%s' to silence this diagnostic" (cdr spec))
            :category "Diagnostic"
            :priority 74
            :action (lambda () (init-dwim--insert-suppression spec)))
           actions))

        (when (init-dwim--gptel-available-p)
          (push
           (init-dwim-make-action
            :title "Ask AI to explain diagnostic"
            :description "Ask the AI to explain the cause and the minimal fix"
            :category "Diagnostic"
            :priority 64
            :action (lambda ()
                      (let* ((line (buffer-substring-no-properties
                                    (line-beginning-position)
                                    (line-end-position)))
                             (ctx (or (ignore-errors (init-dwim--gptel-defun-text))
                                      line)))
                        (init-dwim--gptel-request-to-buffer
                         init-dwim-ai-system-prompt
                         (format "[%s] The checker reports%s:\n%s\n\nOn this line:\n%s\n\nContext:\n%s\n\nExplain the cause and the minimal fix."
                                 major-mode
                                 (if code (format " (code %s)" code) "")
                                 text line
                                 (substring ctx 0 (min 3000 (length ctx))))))))
           actions))
        actions))))

;;; ── Org clock (NEW) ───────────────────────────────────────────────────────

(defun init-dwim-org-clock-provider ()
  "Return Org clock actions when a clock is running."
  (when (and (fboundp 'org-clock-is-active)
             (org-clock-is-active))
    (list
     (init-dwim-make-action
      :title "Clock out"
      :description "Stop the running Org clock"
      :category "OrgClock"
      :priority 100
      :predicate (lambda () (fboundp 'org-clock-out))
      :action (lambda () (org-clock-out)))

     (init-dwim-make-action
      :title "Show current clock"
      :description "Display information about the running clock"
      :category "OrgClock"
      :priority 90
      :predicate (lambda () (fboundp 'org-clock-display))
      :action (lambda ()
                (message "Clocked in: %s (since %s)"
                         (org-clock-get-clocked-time)
                         (format-time-string "%H:%M" org-clock-start-time))))

     (init-dwim-make-action
      :title "Cancel clock"
      :description "Cancel the running clock without recording time"
      :category "OrgClock"
      :priority 80
      :predicate (lambda () (fboundp 'org-clock-cancel))
      :action (lambda () (org-clock-cancel)))

     (init-dwim-make-action
      :title "Show clock report"
      :description "Insert an Org clock report table at point"
      :category "OrgClock"
      :priority 70
      :predicate (lambda () (fboundp 'org-clock-report))
      :action (lambda () (org-clock-report)))

     (init-dwim-make-action
      :title "Clock in last"
      :description "Resume clocking on the last clocked task"
      :category "OrgClock"
      :priority 68
      :predicate (lambda () (fboundp 'org-clock-in-last))
      :action (lambda () (org-clock-in-last)))

     (init-dwim-make-action
      :title "Set effort estimate"
      :description "Set the effort estimate for the current or clocked task"
      :category "OrgClock"
      :priority 65
      :predicate (lambda () (fboundp 'org-set-effort))
      :action (lambda () (call-interactively #'org-set-effort)))

     (init-dwim-make-action
      :title "Update clock timestamps"
      :description "Interactively adjust the last clock-in or clock-out time"
      :category "OrgClock"
      :priority 55
      :predicate (lambda () (fboundp 'org-clock-timestamps-up))
      :action (lambda () (call-interactively #'org-clock-timestamps-up)))
     
     (init-dwim-make-action
      :title "Jump to clocked task"
      :description "Visit the heading of the currently clocked task"
      :category "OrgClock"
      :priority 75
      :predicate (lambda () (fboundp 'org-clock-goto))
      :action (lambda () (org-clock-goto))))))

;;; ── Isearch (NEW) ─────────────────────────────────────────────────────────

(defun init-dwim-isearch-provider ()
  "Return actions available while an isearch is active."
  (when (not (string-empty-p isearch-string))
    (list
     (init-dwim-make-action
      :title "Occur from search string"
      :description "Open an occur buffer for the current isearch pattern"
      :category "Isearch"
      :priority 90
      :predicate (lambda () (fboundp 'isearch-occur))
      :action (lambda () (isearch-occur isearch-string)))

     (init-dwim-make-action
      :title "Query-replace from search"
      :description "Switch to query-replace using the current search string"
      :category "Isearch"
      :priority 85
      :predicate (lambda () (fboundp 'isearch-query-replace))
      :action (lambda () (isearch-query-replace)))

     (init-dwim-make-action
      :title "Copy search string"
      :description "Copy the current isearch pattern to the kill ring"
      :category "Isearch"
      :priority 70
      :action (lambda ()
                (kill-new isearch-string)
                (message "Copied search: %s" isearch-string)))

     (init-dwim-make-action
      :title "Toggle case sensitivity"
      :description "Toggle case-fold-search during isearch"
      :category "Isearch"
      :priority 75
      :predicate (lambda () (fboundp 'isearch-toggle-case-fold))
      :action (lambda () (isearch-toggle-case-fold)))

     (init-dwim-make-action
      :title "Toggle regexp mode"
      :description "Switch isearch between literal and regexp search"
      :category "Isearch"
      :priority 72
      :predicate (lambda () (fboundp 'isearch-toggle-regexp))
      :action (lambda () (isearch-toggle-regexp))))))

;;; ── Ediff session (NEW) ───────────────────────────────────────────────────

(defun init-dwim-launch-ediff-provider ()
  "Return actions for starting fresh Ediff sessions."
  (list
   (init-dwim-make-action
    :title "Ediff two buffers"
    :description "Start an Ediff session comparing two open buffers"
    :category "Ediff"
    :priority 75
    :action (lambda () (call-interactively #'ediff-buffers)))

   (init-dwim-make-action
    :title "Ediff two files"
    :description "Start an Ediff session comparing two files on disk"
    :category "Ediff"
    :priority 73
    :action (lambda () (call-interactively #'ediff-files)))

   (init-dwim-make-action
    :title "Ediff regions word-wise"
    :description "Compare two regions from two buffers at the word level"
    :category "Ediff"
    :priority 68
    :predicate (lambda () (fboundp 'ediff-regions-wordwise))
    :action (lambda () (call-interactively #'ediff-regions-wordwise)))

   (init-dwim-make-action
    :title "Ediff buffer with its file"
    :description "Compare the current buffer against the saved file version"
    :category "Ediff"
    :priority 70
    :predicate #'init-dwim--buffer-file-p
    :action (lambda () (ediff-current-file)))))

(defun init-dwim-ediff-provider ()
  "Return actions for an active Ediff session."
  (when (bound-and-true-p ediff-mode)
    (list
     (init-dwim-make-action
      :title "Copy A to B"
      :description "Copy the current diff from buffer A to B"
      :category "Ediff"
      :priority 100
      :predicate (lambda () (fboundp 'ediff-copy-A-to-B))
      :action (lambda () (ediff-copy-A-to-B nil)))

     (init-dwim-make-action
      :title "Copy B to A"
      :description "Copy the current diff from buffer B to A"
      :category "Ediff"
      :priority 98
      :predicate (lambda () (fboundp 'ediff-copy-B-to-A))
      :action (lambda () (ediff-copy-B-to-A nil)))

     (init-dwim-make-action
      :title "Next difference"
      :description "Move to the next ediff difference"
      :category "Ediff"
      :priority 90
      :predicate (lambda () (fboundp 'ediff-next-difference))
      :action (lambda () (ediff-next-difference)))

     (init-dwim-make-action
      :title "Previous difference"
      :description "Move to the previous ediff difference"
      :category "Ediff"
      :priority 88
      :predicate (lambda () (fboundp 'ediff-previous-difference))
      :action (lambda () (ediff-previous-difference)))

     (init-dwim-make-action
      :title "Toggle ignore whitespace"
      :description "Toggle ignoring whitespace differences in Ediff"
      :category "Ediff"
      :priority 75
      :predicate (lambda () (fboundp 'ediff-toggle-ignore-whitespace))
      :action (lambda () (ediff-toggle-ignore-whitespace)))

     (init-dwim-make-action
      :title "Toggle split orientation"
      :description "Switch between horizontal and vertical split in Ediff"
      :category "Ediff"
      :priority 72
      :predicate (lambda () (fboundp 'ediff-toggle-split))
      :action (lambda () (ediff-toggle-split)))

     (init-dwim-make-action
      :title "Save diff to file"
      :description "Write the current Ediff diff output to a file"
      :category "Ediff"
      :priority 55
      :predicate (lambda () (fboundp 'ediff-save-diff))
      :action (lambda ()
                (let ((file (read-file-name "Save diff to: " nil "ediff.diff")))
                  (ediff-save-diff nil nil file))))
     
     (init-dwim-make-action
      :title "Quit ediff"
      :description "Exit the ediff session"
      :category "Ediff"
      :priority 70
      :predicate (lambda () (fboundp 'ediff-quit))
      :action (lambda () (ediff-quit nil))))))

;;; ── History / navigation (NEW) ────────────────────────────────────────────

(defun init-dwim-history-provider ()
  "Return history and navigation convenience actions."
  (list
   (init-dwim-make-action
    :title "Open recent file"
    :description "Visit a recently opened file"
    :category "History"
    :priority 85
    :predicate (lambda () (or (fboundp 'consult-recent-file)
                              (fboundp 'recentf-open-files)))
    :action (lambda ()
              (if (fboundp 'consult-recent-file)
                  (consult-recent-file)
                (recentf-open-files))))

   (init-dwim-make-action
    :title "Browse kill ring"
    :description "Select and yank from kill ring history"
    :category "History"
    :priority 80
    :predicate (lambda () (or (fboundp 'consult-yank-pop)
                              (fboundp 'browse-kill-ring)))
    :action (lambda ()
              (cond
               ((fboundp 'consult-yank-pop)
                (consult-yank-pop))
               ((fboundp 'browse-kill-ring)
                (browse-kill-ring))
               (t (call-interactively #'yank-pop)))))

   (init-dwim-make-action
    :title "Jump to last edit"
    :description "Jump to the position of the last text change"
    :category "History"
    :priority 75
    :predicate (lambda () (fboundp 'goto-last-change))
    :action (lambda () (goto-last-change nil)))

   (init-dwim-make-action
    :title "Resume last search"
    :description "Resume the last consult search session"
    :category "History"
    :priority 65
    :predicate (lambda () (fboundp 'consult-resume))
    :action (lambda () (consult-resume)))

   (init-dwim-make-action
    :title "Search command history"
    :description "Repeat a complex Elisp command from history (M-x, M-:)"
    :category "History"
    :priority 60
    :predicate (lambda () (fboundp 'consult-complex-command))
    :action (lambda () (consult-complex-command)))

   (init-dwim-make-action
    :title "Visual undo tree (vundo)"
    :description "Browse undo history as a navigable tree"
    :category "History"
    :priority 78
    :predicate (lambda () (fboundp 'vundo))
    :action (lambda () (vundo)))

   (init-dwim-make-action
    :title "Show message log"
    :description "Switch to the *Messages* buffer to review recent output"
    :category "History"
    :priority 50
    :action (lambda () (switch-to-buffer "*Messages*")))
   
   (init-dwim-make-action
    :title "Search buffer with last pattern"
    :description "Re-run the previous search pattern with consult-line"
    :category "History"
    :priority 55
    :predicate (lambda ()
                 (and (fboundp 'consult-line)
                      (bound-and-true-p isearch-string)
                      (not (string-empty-p isearch-string))))
    :action (lambda ()
              (consult-line isearch-string)))))

(defun init-dwim-history-extra-provider ()
  "Additional history actions: mark rings, recent directories and regional undo."
  (let ((bounds (init-dwim--region-bounds))
        (actions nil))
    (when bounds
      (push
       (init-dwim-make-action
        :title "Undo changes inside region"
        :description "Undo only the edits made within the selected text"
        :category "History"
        :priority 72
        :action (lambda ()
                  (push-mark (car bounds) t t)
                  (goto-char (cdr bounds))
                  (activate-mark)
                  (call-interactively #'undo)))
       actions))

    (push
     (init-dwim-make-action
      :title "Open recent directory"
      :description "Visit one of the directories of recently opened files in Dired"
      :category "History"
      :priority 68
      :predicate (lambda () (bound-and-true-p recentf-list))
      :action (lambda ()
                (dired (completing-read
                        "Directory: "
                        (or (init-dwim--recent-directories)
                            (user-error "No recent directories"))
                        nil t))))
     actions)

    (push
     (init-dwim-make-action
      :title "Browse mark ring"
      :description "Search the positions saved in this buffer's mark ring"
      :category "History"
      :priority 64
      :predicate (lambda () (commandp 'consult-mark))
      :action (lambda () (call-interactively #'consult-mark)))
     actions)

    (push
     (init-dwim-make-action
      :title "Browse global mark ring"
      :description "Search the positions saved across all buffers"
      :category "History"
      :priority 63
      :predicate (lambda () (commandp 'consult-global-mark))
      :action (lambda () (call-interactively #'consult-global-mark)))
     actions)

    (push
     (init-dwim-make-action
      :title "Jump to previous mark"
      :description "Go back to the previous position in this buffer's mark ring"
      :category "History"
      :priority 62
      :predicate (lambda () (mark t))
      :action (lambda () (call-interactively #'pop-to-mark-command)))
     actions)

    (push
     (init-dwim-make-action
      :title "Jump to previous global mark"
      :description "Go back to the previous position in the global mark ring"
      :category "History"
      :priority 61
      :predicate (lambda () global-mark-ring)
      :action (lambda () (call-interactively #'pop-global-mark)))
     actions)
    actions))

;;; ── Vundo (visual undo) ───────────────────────────────────────────────────

(defun init-dwim-vundo-provider ()
  "Return actions for vundo visual undo tree buffers."
  (when (init-dwim--vundo-buffer-p)
    (list
     (init-dwim-make-action
      :title "Confirm undo state"
      :description "Accept the current undo position and close vundo"
      :category "Vundo"
      :priority 100
      :predicate (lambda () (fboundp 'vundo-confirm))
      :action (lambda () (vundo-confirm)))

     (init-dwim-make-action
      :title "Quit vundo"
      :description "Discard undo traversal and restore the original state"
      :category "Vundo"
      :priority 95
      :predicate (lambda () (fboundp 'vundo-quit))
      :action (lambda () (vundo-quit)))

     (init-dwim-make-action
      :title "Move forward in undo tree"
      :description "Move one step forward (redo direction) in the undo tree"
      :category "Vundo"
      :priority 88
      :predicate (lambda () (fboundp 'vundo-forward))
      :action (lambda () (vundo-forward 1)))

     (init-dwim-make-action
      :title "Move backward in undo tree"
      :description "Move one step backward (undo direction) in the undo tree"
      :category "Vundo"
      :priority 86
      :predicate (lambda () (fboundp 'vundo-backward))
      :action (lambda () (vundo-backward 1)))

     (init-dwim-make-action
      :title "Move to next branch"
      :description "Switch to the next sibling branch in the undo tree"
      :category "Vundo"
      :priority 80
      :predicate (lambda () (fboundp 'vundo-next))
      :action (lambda () (vundo-next 1)))

     (init-dwim-make-action
      :title "Move to previous branch"
      :description "Switch to the previous sibling branch in the undo tree"
      :category "Vundo"
      :priority 78
      :predicate (lambda () (fboundp 'vundo-prev))
      :action (lambda () (vundo-prev 1))))))

;;; ── Number at point ───────────────────────────────────────────────────────

(defun init-dwim-number-provider ()
  "Return actions when point is on or near a number."
  (when-let ((num (init-dwim--number-at-point)))
    (list
     (init-dwim-make-action
      :title "Increment number"
      :description "Increase the number at point by 1"
      :category "Number"
      :priority 90
      :action (lambda () (init-dwim--replace-number-at-point (1+ num))))

     (init-dwim-make-action
      :title "Decrement number"
      :description "Decrease the number at point by 1"
      :category "Number"
      :priority 88
      :action (lambda () (init-dwim--replace-number-at-point (1- num))))

     (init-dwim-make-action
      :title "Increment by N"
      :description "Add a custom amount to the number at point"
      :category "Number"
      :priority 82
      :action (lambda ()
                (let ((delta (read-number "Increment by: " 1)))
                  (init-dwim--replace-number-at-point (+ num delta)))))

     (init-dwim-make-action
      :title "Convert to hex"
      :description "Replace decimal number at point with its hex representation"
      :category "Number"
      :priority 75
      :action (lambda ()
                (when-let ((b (init-dwim--number-bounds-at-point)))
                  (delete-region (car b) (cdr b)))
                (insert (format "0x%x" num))))

     (init-dwim-make-action
      :title "Copy number"
      :description "Copy the number at point to the kill ring"
      :category "Number"
      :priority 60
      :action (lambda ()
                (kill-new (number-to-string num))
                (message "Copied: %s" num))))))

(defun init-dwim-number-extra-provider ()
  "Additional actions for numbers at point: other bases, grouping, sizes and sign."
  (let ((actions nil))
    (when-let ((m (init-dwim--match-at-point
                   "\\b0\\(?:[xX][0-9a-fA-F]+\\|[bB][01]+\\|[oO][0-7]+\\)\\b")))
      (let* ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m))
             (base (pcase (downcase (substring txt 1 2)) ("x" 16) ("b" 2) (_ 8)))
             (value (string-to-number (substring txt 2) base)))
        (push
         (init-dwim-make-action
          :title "Convert literal to decimal"
          :description (format "Rewrite %s as %d" txt value)
          :category "Number"
          :priority 86
          :action (lambda () (init-dwim--replace-span beg end (number-to-string value))))
         actions)))

    (when-let ((m (init-dwim--decimal-at-point)))
      (let* ((beg (nth 0 m)) (end (nth 1 m))
             (value (string-to-number (nth 2 m))))
        (push
         (init-dwim-make-action
          :title "Convert number to binary"
          :description "Rewrite the integer as a 0b binary literal"
          :category "Number"
          :priority 74
          :action (lambda ()
                    (init-dwim--replace-span
                     beg end
                     (concat (if (< value 0) "-" "") "0b"
                             (init-dwim--integer-to-binary (abs value))))))
         actions)

        (push
         (init-dwim-make-action
          :title "Convert number to octal"
          :description "Rewrite the integer as a 0o octal literal"
          :category "Number"
          :priority 73
          :action (lambda ()
                    (init-dwim--replace-span
                     beg end
                     (concat (if (< value 0) "-" "") (format "0o%o" (abs value))))))
         actions)

        (when (>= (abs value) 1000)
          (push
           (init-dwim-make-action
            :title "Add thousands separators"
            :description "Group the digits in threes with commas"
            :category "Number"
            :priority 66
            :action (lambda ()
                      (init-dwim--replace-span
                       beg end
                       (let ((digits (number-to-string (abs value))) (out ""))
                         (while (> (length digits) 3)
                           (setq out (concat "," (substring digits -3) out)
                                 digits (substring digits 0 -3)))
                         (concat (if (< value 0) "-" "") digits out)))))
           actions))

        (when (>= (abs value) 1024)
          (push
           (init-dwim-make-action
            :title "Show number as human-readable size"
            :description "Show the value as KiB, MiB or GiB and copy it"
            :category "Number"
            :priority 62
            :action (lambda ()
                      (let ((size (file-size-human-readable (abs value) 'iec " ")))
                        (kill-new size)
                        (message "%d bytes = %s" value size))))
           actions))))

    (when-let ((m (init-dwim--match-at-point
                   "\\b[0-9]\\{1,3\\}\\(?:,[0-9]\\{3\\}\\)+\\b")))
      (let ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m)))
        (push
         (init-dwim-make-action
          :title "Remove thousands separators"
          :description "Drop the commas from the grouped number"
          :category "Number"
          :priority 65
          :action (lambda ()
                    (init-dwim--replace-span beg end (replace-regexp-in-string "," "" txt))))
         actions)))

    (when-let ((m (init-dwim--decimal-at-point t)))
      (let ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m)))
        (push
         (init-dwim-make-action
          :title "Negate number"
          :description "Flip the sign of the number at point"
          :category "Number"
          :priority 80
          :action (lambda ()
                    (init-dwim--replace-span
                     beg end
                     (if (string-prefix-p "-" txt) (substring txt 1) (concat "-" txt)))))
         actions)))
    actions))

(defun init-dwim-literal-provider ()
  "Actions for dates, UUIDs, versions, colors, booleans, emails, strings, names."
  (let ((actions nil))
    (unless buffer-read-only
      ;; Epoch timestamps
      (when-let ((m (init-dwim--match-at-point
                     "\\b[0-9]\\{10\\}\\(?:[0-9]\\{3\\}\\)?\\b")))
        (let* ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m))
               (secs (if (= (length txt) 13)
                         (/ (string-to-number txt) 1000.0)
                       (string-to-number txt)))
               (human (format-time-string "%Y-%m-%d %H:%M:%S %z" secs)))
          (push
           (init-dwim-make-action
            :title "Epoch → date (show and copy)"
            :description "Show the Unix timestamp as a local date and copy it"
            :category "Literal"
            :priority 95
            :action (lambda () (kill-new human) (message "%s" human)))
           actions)

          (push
           (init-dwim-make-action
            :title "Epoch → UTC ISO 8601 (replace)"
            :description "Replace the Unix timestamp with an ISO 8601 UTC date"
            :category "Literal"
            :priority 93
            :action (lambda ()
                      (init-dwim--replace-span
                       beg end (format-time-string "%Y-%m-%dT%H:%M:%SZ" secs t))))
           actions)))
      ;; ISO dates
      (when-let ((m (init-dwim--match-at-point
                     "\\b[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\(?:[T ][0-9]\\{2\\}:[0-9]\\{2\\}\\(?::[0-9]\\{2\\}\\)?\\(?:Z\\|[+-][0-9]\\{2\\}:?[0-9]\\{2\\}\\)?\\)?")))
        (let ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m)))
          (push
           (init-dwim-make-action
            :title "ISO date → epoch seconds (replace)"
            :description "Replace the date with its Unix timestamp in seconds"
            :category "Literal"
            :priority 94
            :action (lambda ()
                      (init-dwim--replace-span
                       beg end
                       (number-to-string
                        (floor (float-time
                                (condition-case nil (date-to-time txt)
                                  (error (user-error "Cannot parse %s" txt)))))))))
           actions)

          (push
           (init-dwim-make-action
            :title "Show relative time"
            :description "Show how long ago or from now this date is"
            :category "Literal"
            :priority 80
            :action (lambda ()
                      (let* ((then (float-time
                                    (condition-case nil (date-to-time txt)
                                      (error (user-error "Cannot parse %s" txt)))))
                             (days (/ (- (float-time) then) 86400.0)))
                        (message "%s is %.1f days %s" txt (abs days)
                                 (if (>= days 0) "ago" "from now")))))
           actions)))
      ;; UUIDs
      (when-let ((m (init-dwim--match-at-point
                     "\\b[0-9a-fA-F]\\{8\\}-[0-9a-fA-F]\\{4\\}-[0-9a-fA-F]\\{4\\}-[0-9a-fA-F]\\{4\\}-[0-9a-fA-F]\\{12\\}\\b")))
        (let ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m)))
          (push
           (init-dwim-make-action
            :title "Copy UUID"
            :description "Copy the UUID at point to the kill ring"
            :category "Literal"
            :priority 90
            :action (lambda () (kill-new txt) (message "Copied %s" txt)))
           actions)

          (push
           (init-dwim-make-action
            :title "Regenerate UUID"
            :description "Replace the UUID at point with a fresh random one"
            :category "Literal"
            :priority 85
            :action (lambda () (init-dwim--replace-span beg end (init-dwim--uuid4))))
           actions)

          (push
           (init-dwim-make-action
            :title (if (string= txt (downcase txt)) "UUID to upper case" "UUID to lower case")
            :description "Change the case of the UUID at point"
            :category "Literal"
            :priority 70
            :action (lambda ()
                      (init-dwim--replace-span
                       beg end (if (string= txt (downcase txt)) (upcase txt) (downcase txt)))))
           actions)))
      ;; Semantic versions
      (when-let* ((m (init-dwim--match-at-point
                      "\\bv?[0-9]+\\.[0-9]+\\.[0-9]+\\(?:-[0-9A-Za-z.-]+\\)?\\b"))
                  ((not (save-excursion (goto-char (nth 1 m)) (looking-at-p "\\.[0-9]")))))
        (let ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m)))
          (dolist (spec '((major "Bump major version" 91)
                          (minor "Bump minor version" 90)
                          (patch "Bump patch version" 89)))
            (let ((part (nth 0 spec)))
              (push
               (init-dwim-make-action
                :title (nth 1 spec)
                :description (format "Change %s to %s" txt (init-dwim--bump-semver txt part))
                :category "Literal"
                :priority (nth 2 spec)
                :action (lambda ()
                          (init-dwim--replace-span
                           beg end (init-dwim--bump-semver txt part))))
               actions)))))
      ;; Colors
      (when-let ((m (init-dwim--match-at-point
                     "#\\(?:[0-9a-fA-F]\\{3\\}\\)\\{1,2\\}\\b")))
        (let* ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m))
               (rgb (init-dwim--hex-to-rgb txt)))
          (when rgb
            (push
             (init-dwim-make-action
              :title "Color → rgb()"
              :description "Rewrite the hex color as an rgb() expression"
              :category "Literal"
              :priority 88
              :action (lambda ()
                        (init-dwim--replace-span
                         beg end (format "rgb(%d, %d, %d)" (nth 0 rgb) (nth 1 rgb) (nth 2 rgb)))))
             actions)

            (push
             (init-dwim-make-action
              :title "Color → hsl()"
              :description "Rewrite the hex color as an hsl() expression"
              :category "Literal"
              :priority 87
              :action (lambda ()
                        (pcase-let ((`(,h ,s ,l)
                                     (apply #'color-rgb-to-hsl
                                            (mapcar (lambda (x) (/ x 255.0)) rgb))))
                          (init-dwim--replace-span
                           beg end (format "hsl(%d, %d%%, %d%%)"
                                           (round (* 360 h)) (round (* 100 s)) (round (* 100 l)))))))
             actions))))

      (when-let ((m (init-dwim--match-at-point
                     "rgb(\\s-*[0-9]+\\s-*,\\s-*[0-9]+\\s-*,\\s-*[0-9]+\\s-*)")))
        (let ((beg (nth 0 m)) (end (nth 1 m)) (txt (nth 2 m)))
          (push
           (init-dwim-make-action
            :title "rgb() → hex color"
            :description "Rewrite the rgb() expression as a hex color"
            :category "Literal"
            :priority 88
            :action (lambda ()
                      (let ((n (mapcar #'string-to-number
                                       (split-string (replace-regexp-in-string "[^0-9,]" "" txt) ","))))
                        (init-dwim--replace-span
                         beg end (apply #'format "#%02x%02x%02x"
                                        (mapcar (lambda (x) (max 0 (min 255 x))) n))))))
           actions)))
      ;; Booleans
      (when-let ((m (init-dwim--match-at-point
                     "\\b\\(?:true\\|false\\|True\\|False\\|TRUE\\|FALSE\\)\\b")))
        (let ((beg (nth 0 m)) (end (nth 1 m))
              (new (cdr (assoc (nth 2 m) '(("true" . "false") ("false" . "true")
                                           ("True" . "False") ("False" . "True")
                                           ("TRUE" . "FALSE") ("FALSE" . "TRUE"))))))
          (push
           (init-dwim-make-action
            :title (format "Toggle to %s" new)
            :description "Flip the boolean literal at point"
            :category "Literal"
            :priority 92
            :action (lambda () (init-dwim--replace-span beg end new)))
           actions)))
      ;; Quote style
      (when (derived-mode-p 'python-mode 'python-ts-mode 'js-mode 'js-ts-mode 'js2-mode
                            'typescript-mode 'typescript-ts-mode 'tsx-ts-mode
                            'ruby-mode 'ruby-ts-mode)
        (when-let* ((b (init-dwim--string-bounds))
                    ((memq (char-after (car b)) '(?\" ?')))
                    ((not (string-match-p "\\`\\(\"\"\"\\|'''\\)"
                                          (buffer-substring-no-properties (car b) (cdr b))))))
          (push
           (init-dwim-make-action
            :title (if (eq (char-after (car b)) ?\") "Switch to single quotes" "Switch to double quotes")
            :description "Change the string delimiters, re-escaping as needed"
            :category "Literal"
            :priority 75
            :action (lambda () (init-dwim--toggle-quotes (car b) (cdr b))))
           actions)))
      ;; Identifier naming style
      (when-let* ((sym (init-dwim--symbol-string))
                  (bounds (bounds-of-thing-at-point 'symbol))
                  (parts (init-dwim--split-identifier sym))
                  ((> (length parts) 1)))
        (let ((variants
               (list (cons "snake_case"  (string-join parts "_"))
                     (cons "camelCase"   (concat (car parts) (mapconcat #'capitalize (cdr parts) "")))
                     (cons "PascalCase"  (mapconcat #'capitalize parts ""))
                     (cons "kebab-case"  (string-join parts "-"))
                     (cons "SCREAMING_SNAKE" (upcase (string-join parts "_")))))
              (prio 86))
          (dolist (v variants)
            (unless (equal (cdr v) sym)
              (let ((new (cdr v)))
                (push
                 (init-dwim-make-action
                  :title (format "Identifier → %s" (car v))
                  :description (format "Rewrite the identifier at point as %s" new)
                  :category "Literal"
                  :priority prio
                  :action (lambda ()
                            (init-dwim--replace-span (car bounds) (cdr bounds) new)))
                 actions))
              (setq prio (1- prio))))))
      ;; Always-available inserters
      (push
       (init-dwim-make-action
        :title "Insert UUID (v4)"
        :description "Insert a random version 4 UUID at point"
        :category "Literal"
        :priority 44
        :action (lambda () (insert (init-dwim--uuid4))))
       actions)

      (push
       (init-dwim-make-action
        :title "Insert UTC ISO timestamp"
        :description "Insert the current UTC time in ISO 8601 format"
        :category "Literal"
        :priority 43
        :action (lambda () (insert (format-time-string "%Y-%m-%dT%H:%M:%SZ" nil t))))
       actions))
    ;; Emails (works in read-only buffers too)
    (when-let ((m (init-dwim--match-at-point
                   "[[:alnum:]._%+-]+@[[:alnum:].-]+\\.[[:alpha:]]\\{2,\\}")))
      (let ((addr (nth 2 m)))
        (push
         (init-dwim-make-action
          :title "Compose email"
          :description "Start a new message to the address at point"
          :category "Literal"
          :priority 90
          :action (lambda () (compose-mail addr)))
         actions)

        (push
         (init-dwim-make-action
          :title "Copy email address"
          :description "Copy the email address at point to the kill ring"
          :category "Literal"
          :priority 80
          :action (lambda () (kill-new addr) (message "Copied %s" addr)))
         actions)))
    actions))

;;; ── Emacs Lisp development ────────────────────────────────────────────────

(defun init-dwim-elisp-provider ()
  "Return actions specific to Emacs Lisp buffers."
  (when (init-dwim--elisp-mode-p)
    (list
     (init-dwim-make-action
      :title "Evaluate defun"
      :description "Evaluate the top-level form at point"
      :category "Elisp"
      :priority 100
      :action (lambda () (call-interactively #'eval-defun)))

     (init-dwim-make-action
      :title "Evaluate last sexp"
      :description "Evaluate the expression before point"
      :category "Elisp"
      :priority 98
      :action (lambda () (call-interactively #'eval-last-sexp)))

     (init-dwim-make-action
      :title "Evaluate buffer"
      :description "Evaluate all forms in this buffer"
      :category "Elisp"
      :priority 92
      :action (lambda () (eval-buffer) (message "Buffer evaluated")))

     (init-dwim-make-action
      :title "Macroexpand at point"
      :description "Expand the macro form at point and display the result"
      :category "Elisp"
      :priority 85
      :action (lambda () (call-interactively #'pp-macroexpand-expression)))

     (init-dwim-make-action
      :title "Macroexpand-1 at point"
      :description "Expand one step of the macro at point"
      :category "Elisp"
      :priority 84
      :predicate (lambda () (fboundp 'macroexpand-1))
      :action (lambda ()
                (let* ((form (sexp-at-point))
                       (expanded (macroexpand-1 form)))
                  (pp-display-expression expanded "*Macroexpand-1*"))))

     (init-dwim-make-action
      :title "Describe symbol at point"
      :description "Show help for the function or variable at point"
      :category "Elisp"
      :priority 88
      :predicate (lambda () (init-dwim--symbol-string))
      :action (lambda ()
                (let ((sym (intern-soft (init-dwim--symbol-string))))
                  (when sym
                    (cond
                     ((fboundp sym) (describe-function sym))
                     ((boundp sym) (describe-variable sym))
                     (t (user-error "Unknown symbol %s" sym)))))))

     (init-dwim-make-action
      :title "Byte-compile this file"
      :description "Byte-compile the current Emacs Lisp file"
      :category "Elisp"
      :priority 70
      :predicate (lambda ()
                   (and (init-dwim--buffer-file-p)
                        (string-match-p "\\.el\\'" (buffer-file-name))))
      :action (lambda ()
                (byte-compile-file (buffer-file-name))
                (message "Byte-compiled %s" (buffer-file-name))))

     (init-dwim-make-action
      :title "Byte-compile and load"
      :description "Byte-compile and immediately load this file"
      :category "Elisp"
      :priority 68
      :predicate (lambda ()
                   (and (init-dwim--buffer-file-p)
                        (string-match-p "\\.el\\'" (buffer-file-name))))
      :action (lambda ()
                (byte-recompile-file (buffer-file-name) nil 0)
                (load-file (concat (file-name-sans-extension (buffer-file-name)) ".elc"))))

     (init-dwim-make-action
      :title "Check for checkdoc issues"
      :description "Run checkdoc to find documentation style problems"
      :category "Elisp"
      :priority 60
      :predicate (lambda () (fboundp 'checkdoc))
      :action (lambda () (checkdoc)))

     (init-dwim-make-action
      :title "Lint with package-lint"
      :description "Run package-lint on this file"
      :category "Elisp"
      :priority 55
      :predicate (lambda () (fboundp 'package-lint-current-buffer))
      :action (lambda () (package-lint-current-buffer)))

     (init-dwim-make-action
      :title "Disassemble function"
      :description "Show bytecode disassembly for the function at point"
      :category "Elisp"
      :priority 50
      :predicate (lambda () (init-dwim--symbol-string))
      :action (lambda ()
                (when-let ((sym (intern-soft (init-dwim--symbol-string))))
                  (disassemble sym))))

     (init-dwim-make-action
      :title "Edebug defun"
      :description "Instrument the top-level form for Edebug stepping"
      :category "Elisp"
      :priority 65
      :predicate (lambda () (fboundp 'edebug-defun))
      :action (lambda () (call-interactively #'edebug-defun)))

     (init-dwim-make-action
      :title "Find all callers"
      :description "Find all references to the function at point"
      :category "Elisp"
      :priority 58
      :predicate (lambda () (init-dwim--symbol-string))
      :action (lambda ()
                (when-let ((sym (init-dwim--symbol-string)))
                  (xref-find-references sym))))

     (init-dwim-make-action
      :title "Toggle debug-on-error"
      :description "Enable or disable Emacs Lisp error debugging"
      :category "Elisp"
      :priority 56
      :action (lambda ()
                (setq debug-on-error (not debug-on-error))
                (message "debug-on-error: %s"
                         (if debug-on-error "on" "off"))))

     (init-dwim-make-action
      :title "Run ERT tests in buffer"
      :description "Run all ERT tests defined in the current buffer"
      :category "Elisp"
      :priority 78
      :predicate (lambda () (fboundp 'ert))
      :action (lambda ()
                (eval-buffer)
                (ert t)))

     (init-dwim-make-action
      :title "Run ERT test at point"
      :description "Run the ERT test whose definition contains point"
      :category "Elisp"
      :priority 76
      :predicate (lambda ()
                   (and (fboundp 'ert)
                        (thing-at-point 'defun t)))
      :action (lambda ()
                (let ((sym (save-excursion
                             (beginning-of-defun)
                             (forward-sexp 2)
                             (thing-at-point 'symbol t))))
                  (when sym
                    (ert (intern sym))))))

     (init-dwim-make-action
      :title "Profile function (elp)"
      :description "Instrument a function for ELP profiling"
      :category "Elisp"
      :priority 60
      :predicate (lambda () (fboundp 'elp-instrument-function))
      :action (lambda () (call-interactively #'elp-instrument-function)))

     (init-dwim-make-action
      :title "Toggle lexical-binding"
      :description "Add or remove the -*- lexical-binding: t; -*- file header"
      :category "Elisp"
      :priority 50
      :action (lambda ()
                (save-excursion
                  (goto-char (point-min))
                  (if (re-search-forward "lexical-binding:\\s-*t" (line-end-position) t)
                      (progn
                        (beginning-of-line)
                        (kill-line 1)
                        (message "lexical-binding removed"))
                    (goto-char (point-min))
                    (insert ";;; -*- lexical-binding: t; -*-\n")
                    (message "lexical-binding enabled")))))
     
     (init-dwim-make-action
      :title "Benchmark expression"
      :description "Time the expression at point with benchmark-run"
      :category "Elisp"
      :priority 52
      :predicate (lambda () (fboundp 'benchmark-run))
      :action (lambda ()
                (let* ((form (read-from-minibuffer
                              "Benchmark expression: "
                              (when (fboundp 'thing-at-point)
                                (thing-at-point 'sexp t))))
                       (result (benchmark-run 1 (eval (read form)))))
                  (message "Time: %.6fs  GC runs: %d  GC time: %.6fs"
                           (car result) (cadr result) (caddr result))))))))

(defun init-dwim-backtrace-provider ()
  "Actions for Emacs Lisp backtrace and debugger buffers."
  (when (derived-mode-p 'backtrace-mode 'debugger-mode)
    (let ((debugging (derived-mode-p 'debugger-mode))
          (actions nil))
      (when debugging
        (push
         (init-dwim-make-action
          :title "Continue execution"
          :description "Resume the program after this stop"
          :category "Backtrace"
          :priority 100
          :predicate (lambda () (commandp 'debugger-continue))
          :action (lambda () (call-interactively #'debugger-continue)))
         actions)

        (push
         (init-dwim-make-action
          :title "Step through"
          :description "Step into the next function call or form"
          :category "Backtrace"
          :priority 95
          :predicate (lambda () (commandp 'debugger-step-through))
          :action (lambda () (call-interactively #'debugger-step-through)))
         actions)

        (push
         (init-dwim-make-action
          :title "Evaluate expression in frame"
          :description "Evaluate an expression in the context of the current frame"
          :category "Backtrace"
          :priority 88
          :predicate (lambda () (commandp 'debugger-eval-expression))
          :action (lambda () (call-interactively #'debugger-eval-expression)))
         actions)

        (push
         (init-dwim-make-action
          :title "Quit to top level"
          :description "Abort the interrupted command and return to the top level"
          :category "Backtrace"
          :priority 60
          :action (lambda () (top-level)))
         actions))

      (push
       (init-dwim-make-action
        :title "Jump to frame source"
        :description "Visit the source of the function in the frame at point"
        :category "Backtrace"
        :priority 92
        :predicate (lambda () (commandp 'backtrace-goto-source))
        :action (lambda () (call-interactively #'backtrace-goto-source)))
       actions)

      (push
       (init-dwim-make-action
        :title "Toggle local variables"
        :description "Show or hide local variables for the frame at point"
        :category "Backtrace"
        :priority 70
        :predicate (lambda () (commandp 'backtrace-toggle-locals))
        :action (lambda () (call-interactively #'backtrace-toggle-locals)))
       actions)

      (push
       (init-dwim-make-action
        :title "Expand abbreviated forms"
        :description "Show the full text of truncated arguments"
        :category "Backtrace"
        :priority 66
        :predicate (lambda () (commandp 'backtrace-expand-ellipses))
        :action (lambda () (call-interactively #'backtrace-expand-ellipses)))
       actions)

      (push
       (init-dwim-make-action
        :title "Copy backtrace"
        :description "Copy the whole backtrace to the kill ring"
        :category "Backtrace"
        :priority 80
        :action (lambda ()
                  (kill-new (buffer-substring-no-properties (point-min) (point-max)))
                  (message "Backtrace copied")))
       actions)

      (when (init-dwim--gptel-available-p)
        (push
         (init-dwim-make-action
          :title "Ask AI to explain backtrace"
          :description "Ask the AI for the root cause and the most likely fix"
          :category "Backtrace"
          :priority 74
          :action (lambda ()
                    (let ((text (buffer-substring-no-properties (point-min) (point-max))))
                      (init-dwim--gptel-request-to-buffer
                       init-dwim-ai-system-prompt
                       (format "Explain this Emacs Lisp backtrace: the root cause and the most likely fix.\n\n%s"
                               (substring text 0 (min 8000 (length text))))))))
         actions))
      actions)))

;;; ── REST / HTTP client ────────────────────────────────────────────────────

(defun init-dwim-restclient-provider ()
  "Return actions for REST client buffers (restclient, verb, .http files)."
  (when (init-dwim--restclient-mode-p)
    (list
     (init-dwim-make-action
      :title "Send request at point"
      :description "Execute the HTTP request at point"
      :category "HTTP"
      :priority 100
      :action (lambda ()
                (cond
                 ((fboundp 'restclient-http-send-current)
                  (restclient-http-send-current))
                 ((fboundp 'verb-send-request-on-point)
                  (verb-send-request-on-point))
                 (t (user-error "No HTTP send command available")))))

     (init-dwim-make-action
      :title "Send request and focus response"
      :description "Execute the request and jump to the response buffer"
      :category "HTTP"
      :priority 95
      :predicate (lambda () (fboundp 'restclient-http-send-current-stay-in-window))
      :action (lambda () (restclient-http-send-current-stay-in-window)))

     (init-dwim-make-action
      :title "Copy request as curl"
      :description "Copy the current request as a curl command"
      :category "HTTP"
      :priority 80
      :predicate (lambda () (fboundp 'restclient-copy-curl-command))
      :action (lambda () (restclient-copy-curl-command)))

     (init-dwim-make-action
      :title "Jump to next request"
      :description "Move point to the next HTTP request in the file"
      :category "HTTP"
      :priority 70
      :predicate (lambda () (fboundp 'restclient-jump-next))
      :action (lambda () (restclient-jump-next)))

     (init-dwim-make-action
      :title "Jump to previous request"
      :description "Move point to the previous HTTP request in the file"
      :category "HTTP"
      :priority 68
      :predicate (lambda () (fboundp 'restclient-jump-prev))
      :action (lambda () (restclient-jump-prev)))

     (init-dwim-make-action
      :title "Jump to next response"
      :description "Move to the next response separator in the file"
      :category "HTTP"
      :priority 65
      :predicate (lambda () (fboundp 'restclient-jump-next))
      :action (lambda ()
                (re-search-forward "^#+\\s-" nil t)
                (beginning-of-line)))

     (init-dwim-make-action
      :title "Copy response body"
      :description "Copy the response body from the *HTTP Response* buffer"
      :category "HTTP"
      :priority 62
      :predicate (lambda () (get-buffer "*HTTP Response*"))
      :action (lambda ()
                (with-current-buffer "*HTTP Response*"
                  (kill-new (buffer-substring-no-properties
                             (point-min) (point-max)))
                  (message "Response body copied (%d chars)"
                           (- (point-max) (point-min))))))

     (init-dwim-make-action
      :title "Pretty-print response JSON"
      :description "Format the JSON body in the *HTTP Response* buffer"
      :category "HTTP"
      :priority 60
      :predicate (lambda ()
                   (and (get-buffer "*HTTP Response*")
                        (fboundp 'json-pretty-print)))
      :action (lambda ()
                (with-current-buffer "*HTTP Response*"
                  (let ((inhibit-read-only t))
                    (json-pretty-print (point-min) (point-max))))))

     (init-dwim-make-action
      :title "Set restclient variable"
      :description "Define or update a :variable in the current .http buffer"
      :category "HTTP"
      :priority 55
      :action (lambda ()
                (let* ((name (read-string "Variable name (without colon): "))
                       (value (read-string (format "Value for :%s = " name))))
                  (save-excursion
                    (goto-char (point-min))
                    (if (re-search-forward
                         (format "^:%s\\s-*=\\s-*" (regexp-quote name))
                         nil t)
                        (progn
                          (delete-region (point) (line-end-position))
                          (insert value))
                      (goto-char (point-min))
                      (insert (format ":%s = %s\n" name value)))))))
     
     (init-dwim-make-action
      :title "Toggle narrowing to request"
      :description "Narrow buffer to the current HTTP request"
      :category "HTTP"
      :priority 60
      :predicate (lambda () (fboundp 'restclient-narrow-to-current))
      :action (lambda ()
                (if (buffer-narrowed-p)
                    (widen)
                  (when (fboundp 'restclient-narrow-to-current)
                    (restclient-narrow-to-current))))))))

;;; ── eat terminal buffer ───────────────────────────────────────────────────

(defun init-dwim-eat-provider ()
  "Return actions for eat terminal buffers."
  (when (init-dwim--eat-buffer-p)
    (list
     (init-dwim-make-action
      :title "Send region to eat"
      :description "Paste the active region into this eat terminal"
      :category "Terminal"
      :priority 95
      :predicate (lambda ()
                   (and (use-region-p)
                        (fboundp 'eat-send-string)))
      :action (lambda ()
                (when (use-region-p)
                  (eat-send-string
                   (buffer-substring-no-properties
                    (region-beginning) (region-end))))))

     (init-dwim-make-action
      :title "Clear terminal"
      :description "Send a clear command to the eat terminal"
      :category "Terminal"
      :priority 85
      :predicate (lambda () (fboundp 'eat-send-string))
      :action (lambda () (eat-send-string "clear\n")))

     (init-dwim-make-action
      :title "Copy last terminal output"
      :description "Copy the last command output to the kill ring"
      :category "Terminal"
      :priority 80
      :action (lambda ()
                ;; Heuristic: copy from last prompt line to point-max
                (let ((text (buffer-substring-no-properties
                             (save-excursion
                               (goto-char (point-max))
                               (re-search-backward "^[^[:space:]]" nil t)
                               (line-beginning-position))
                             (point-max))))
                  (kill-new text)
                  (message "Copied %d chars from terminal" (length text)))))

     (init-dwim-make-action
      :title "Send buffer to eat"
      :description "Send the entire buffer contents to the eat terminal"
      :category "Terminal"
      :priority 55
      :predicate (lambda ()
                   (and (fboundp 'eat-send-string)
                        (get-buffer "*eat*")))
      :action (lambda ()
                (let ((text (buffer-substring-no-properties
                             (point-min) (point-max))))
                  (with-current-buffer "*eat*"
                    (eat-send-string text)))))

     (init-dwim-make-action
      :title "Split and open terminal"
      :description "Split the window and open an eat terminal below"
      :category "Terminal"
      :priority 52
      :predicate (lambda () (fboundp 'eat))
      :action (lambda ()
                (split-window-below)
                (other-window 1)
                (eat)))
     
     (init-dwim-make-action
      :title "Toggle eat line/char mode"
      :description "Switch between eat line mode and char mode"
      :category "Terminal"
      :priority 65
      :action (lambda ()
                (cond
                 ((fboundp 'eat-emacs-mode) (eat-emacs-mode))
                 (t (message "eat mode toggle not available"))))))))

;;; ── Focus / writing mode ─────────────────────────────────────────────────

(defun init-dwim-focus-provider ()
  "Return writing focus and distraction-free actions."
  (when (or (derived-mode-p 'text-mode 'org-mode 'markdown-mode)
            (init-dwim--focus-mode-active-p))
    (list
     (init-dwim-make-action
      :title "Toggle focus / writeroom mode"
      :description "Enter or exit distraction-free writing mode"
      :category "Focus"
      :priority 90
      :predicate (lambda ()
                   (or (fboundp 'writeroom-mode)
                       (fboundp 'olivetti-mode)
                       (fboundp 'darkroom-mode)))
      :action (lambda ()
                (cond
                 ((fboundp 'writeroom-mode) (writeroom-mode 'toggle))
                 ((fboundp 'olivetti-mode) (olivetti-mode 'toggle))
                 ((fboundp 'darkroom-mode) (darkroom-mode 'toggle))
                 (t (user-error "No focus mode available")))))

     (init-dwim-make-action
      :title "Increase focus width"
      :description "Widen the writing column in focus mode"
      :category "Focus"
      :priority 80
      :predicate (lambda ()
                   (or (and (boundp 'writeroom-mode) writeroom-mode
                            (fboundp 'writeroom-increase-width))
                       (and (boundp 'olivetti-mode) olivetti-mode
                            (fboundp 'olivetti-expand))))
      :action (lambda ()
                (cond
                 ((and (boundp 'writeroom-mode) writeroom-mode
                       (fboundp 'writeroom-increase-width))
                  (writeroom-increase-width))
                 ((and (fboundp 'olivetti-expand))
                  (olivetti-expand)))))

     (init-dwim-make-action
      :title "Decrease focus width"
      :description "Narrow the writing column in focus mode"
      :category "Focus"
      :priority 78
      :predicate (lambda ()
                   (or (and (boundp 'writeroom-mode) writeroom-mode
                            (fboundp 'writeroom-decrease-width))
                       (and (boundp 'olivetti-mode) olivetti-mode
                            (fboundp 'olivetti-shrink))))
      :action (lambda ()
                (cond
                 ((and (boundp 'writeroom-mode) writeroom-mode
                       (fboundp 'writeroom-decrease-width))
                  (writeroom-decrease-width))
                 ((fboundp 'olivetti-shrink)
                  (olivetti-shrink)))))

     (init-dwim-make-action
      :title "Toggle visual line mode"
      :description "Toggle word-wrapped visual lines"
      :category "Focus"
      :priority 68
      :action (lambda () (visual-line-mode 'toggle)))

     (init-dwim-make-action
      :title "Toggle mode line"
      :description "Show or hide the mode line in this buffer"
      :category "Focus"
      :priority 58
      :action (lambda ()
                (if mode-line-format
                    (progn
                      (setq-local init-dwim--saved-mode-line mode-line-format)
                      (setq-local mode-line-format nil))
                  (setq-local mode-line-format
                              (or (bound-and-true-p init-dwim--saved-mode-line)
                                  (default-value 'mode-line-format))))
                (force-mode-line-update)))

     (init-dwim-make-action
      :title "Toggle fringe"
      :description "Show or hide the fringe in all windows"
      :category "Focus"
      :priority 55
      :action (lambda ()
                (if (eq (car (window-fringes)) 0)
                    (set-fringe-style nil)
                  (set-fringe-style 0))
                (message "Fringe %s"
                         (if (eq (car (window-fringes)) 0) "hidden" "shown"))))

     (init-dwim-make-action
      :title "Center buffer vertically"
      :description "Set scroll-margin to half the window height to keep text centred"
      :category "Focus"
      :priority 52
      :action (lambda ()
                (setq-local scroll-margin
                            (if (> scroll-margin 0)
                                0
                              (/ (window-body-height) 2)))
                (message "Vertical centering %s"
                         (if (> scroll-margin 0) "on" "off"))))
     
     (init-dwim-make-action
      :title "Goal line length"
      :description "Set fill-column and activate fill-column-indicator"
      :category "Focus"
      :priority 60
      :action (lambda ()
                (let ((col (read-number "Fill column: " fill-column)))
                  (setq-local fill-column col)
                  (when (fboundp 'display-fill-column-indicator-mode)
                    (display-fill-column-indicator-mode 1))
                  (message "fill-column set to %d" col)))))))

;;; ── Consult augmentation ─────────────────────────────────────────────────

(defun init-dwim-consult-provider ()
  "Return consult-specific search and navigation actions."
  (when (fboundp 'consult-line)
    (list
     (init-dwim-make-action
      :title "Search lines (consult)"
      :description "Incrementally search lines in the buffer with preview"
      :category "Search"
      :priority 88
      :action (lambda () (consult-line)))

     (init-dwim-make-action
      :title "Search all buffers"
      :description "Search across all open buffers with consult-line-multi"
      :category "Search"
      :priority 82
      :predicate (lambda () (fboundp 'consult-line-multi))
      :action (lambda () (consult-line-multi nil)))

     (init-dwim-make-action
      :title "Outline / headings"
      :description "Navigate the buffer outline or Org/Markdown headings"
      :category "Search"
      :priority 85
      :predicate (lambda () (fboundp 'consult-outline))
      :action (lambda () (consult-outline)))

     (init-dwim-make-action
      :title "Find file in directory"
      :description "Find file using consult-find from current directory"
      :category "Search"
      :priority 75
      :predicate (lambda () (fboundp 'consult-find))
      :action (lambda () (consult-find default-directory)))

     (init-dwim-make-action
      :title "Jump to error in buffer"
      :description "Use consult-flymake or consult-flycheck to jump to errors"
      :category "Search"
      :priority 78
      :predicate (lambda ()
                   (or (fboundp 'consult-flymake)
                       (fboundp 'consult-flycheck)))
      :action (lambda ()
                (cond
                 ((fboundp 'consult-flycheck) (consult-flycheck))
                 ((fboundp 'consult-flymake) (consult-flymake)))))

     (init-dwim-make-action
      :title "Search man pages"
      :description "Browse man pages interactively with consult-man"
      :category "Search"
      :priority 60
      :predicate (lambda () (fboundp 'consult-man))
      :action (lambda () (consult-man (init-dwim--symbol-string))))

     (init-dwim-make-action
      :title "Switch to open buffer (other window)"
      :description "Pick an open buffer and display in another window"
      :category "Search"
      :priority 65
      :predicate (lambda () (fboundp 'consult-buffer-other-window))
      :action (lambda () (consult-buffer-other-window)))

     (init-dwim-make-action
      :title "Focus lines matching"
      :description "Hide lines not matching a regexp (consult-focus-lines)"
      :category "Search"
      :priority 68
      :predicate (lambda () (fboundp 'consult-focus-lines))
      :action (lambda () (call-interactively #'consult-focus-lines)))

     (init-dwim-make-action
      :title "Keep lines matching"
      :description "Delete lines not matching a regexp (consult-keep-lines)"
      :category "Search"
      :priority 65
      :predicate (lambda () (fboundp 'consult-keep-lines))
      :action (lambda () (call-interactively #'consult-keep-lines)))

     (init-dwim-make-action
      :title "Search git log"
      :description "Grep commit messages in the git log via consult"
      :category "Search"
      :priority 58
      :predicate (lambda ()
                   (and (fboundp 'consult-git-log-grep)
                        (init-dwim--project-detected-p)))
      :action (lambda () (call-interactively #'consult-git-log-grep)))
     
     (init-dwim-make-action
      :title "Browse themes"
      :description "Preview and switch themes interactively"
      :category "Search"
      :priority 40
      :predicate (lambda () (fboundp 'consult-theme))
      :action (lambda () (call-interactively #'consult-theme))))))

;;; ── Expand-region ─────────────────────────────────────────────────────────

(defun init-dwim-expand-region-provider ()
  "Return expand-region actions when the package is available."
  (when (fboundp 'er/expand-region)
    (list
     (init-dwim-make-action
      :title "Expand region"
      :description "Expand the selection to the next semantic unit"
      :category "Selection"
      :priority 88
      :action (lambda () (er/expand-region 1)))

     (init-dwim-make-action
      :title "Contract region"
      :description "Shrink the selection to the previous semantic unit"
      :category "Selection"
      :priority 85
      :predicate (lambda () (use-region-p))
      :action (lambda () (er/contract-region 1)))

     (init-dwim-make-action
      :title "Expand to word"
      :description "Select the word at point"
      :category "Selection"
      :priority 80
      :predicate (lambda () (fboundp 'er/mark-word))
      :action (lambda () (er/mark-word)))

     (init-dwim-make-action
      :title "Expand to symbol"
      :description "Select the symbol at point"
      :category "Selection"
      :priority 78
      :predicate (lambda () (fboundp 'er/mark-symbol))
      :action (lambda () (er/mark-symbol)))

     (init-dwim-make-action
      :title "Expand to defun"
      :description "Select the current function definition"
      :category "Selection"
      :priority 75
      :predicate (lambda ()
                   (and (derived-mode-p 'prog-mode)
                        (fboundp 'er/mark-defun)))
      :action (lambda () (er/mark-defun)))

     (init-dwim-make-action
      :title "Expand to string contents"
      :description "Select the contents of the string at point"
      :category "Selection"
      :priority 72
      :predicate (lambda () (fboundp 'er/mark-inside-quotes))
      :action (lambda () (er/mark-inside-quotes)))

     (init-dwim-make-action
      :title "Expand to balanced expression"
      :description "Select the innermost balanced pair (parens/brackets/braces)"
      :category "Selection"
      :priority 70
      :predicate (lambda () (fboundp 'er/mark-inside-pairs))
      :action (lambda () (er/mark-inside-pairs))))))

;;; ── Smartparens ───────────────────────────────────────────────────────────

(defun init-dwim-smartparens-provider ()
  "Return smartparens structural editing actions."
  (when (init-dwim--sp-active-p)
    (list
     (init-dwim-make-action
      :title "Slurp forward"
      :description "Extend the current sexp to include the next form"
      :category "Parens"
      :priority 90
      :predicate (lambda () (fboundp 'sp-forward-slurp-sexp))
      :action (lambda () (sp-forward-slurp-sexp)))

     (init-dwim-make-action
      :title "Barf forward"
      :description "Shrink the current sexp by expelling the last form"
      :category "Parens"
      :priority 88
      :predicate (lambda () (fboundp 'sp-forward-barf-sexp))
      :action (lambda () (sp-forward-barf-sexp)))

     (init-dwim-make-action
      :title "Slurp backward"
      :description "Extend the current sexp to include the previous form"
      :category "Parens"
      :priority 86
      :predicate (lambda () (fboundp 'sp-backward-slurp-sexp))
      :action (lambda () (sp-backward-slurp-sexp)))

     (init-dwim-make-action
      :title "Barf backward"
      :description "Shrink the current sexp by expelling the first form"
      :category "Parens"
      :priority 84
      :predicate (lambda () (fboundp 'sp-backward-barf-sexp))
      :action (lambda () (sp-backward-barf-sexp)))

     (init-dwim-make-action
      :title "Splice sexp"
      :description "Remove the surrounding pair, keeping its contents"
      :category "Parens"
      :priority 82
      :predicate (lambda () (fboundp 'sp-splice-sexp))
      :action (lambda () (sp-splice-sexp)))

     (init-dwim-make-action
      :title "Wrap with parens"
      :description "Wrap the expression at point in parentheses"
      :category "Parens"
      :priority 80
      :predicate (lambda () (fboundp 'sp-wrap-round))
      :action (lambda () (sp-wrap-round)))

     (init-dwim-make-action
      :title "Wrap with brackets"
      :description "Wrap the expression at point in square brackets"
      :category "Parens"
      :priority 78
      :predicate (lambda () (fboundp 'sp-wrap-square))
      :action (lambda () (sp-wrap-square)))

     (init-dwim-make-action
      :title "Wrap with braces"
      :description "Wrap the expression at point in curly braces"
      :category "Parens"
      :priority 76
      :predicate (lambda () (fboundp 'sp-wrap-curly))
      :action (lambda () (sp-wrap-curly)))

     (init-dwim-make-action
      :title "Kill sexp"
      :description "Kill the balanced expression at point"
      :category "Parens"
      :priority 74
      :predicate (lambda () (fboundp 'sp-kill-sexp))
      :action (lambda () (sp-kill-sexp)))

     (init-dwim-make-action
      :title "Select containing sexp"
      :description "Select the entire containing balanced expression"
      :category "Parens"
      :priority 72
      :predicate (lambda () (fboundp 'sp-select-next-thing))
      :action (lambda () (sp-select-next-thing))))))

;;; ── JSON / YAML ───────────────────────────────────────────────────────────

(defun init-dwim-json-yaml-provider ()
  "Return actions for JSON and YAML buffers."
  (cond
   ((init-dwim--json-mode-p)
    (list
     (init-dwim-make-action
      :title "Pretty-print buffer"
      :description "Format the entire JSON buffer with indentation"
      :category "JSON"
      :priority 95
      :action (lambda ()
                (json-pretty-print-buffer)
                (message "JSON pretty-printed")))

     (init-dwim-make-action
      :title "Minify buffer"
      :description "Collapse the JSON buffer to a single line"
      :category "JSON"
      :priority 85
      :predicate (lambda () (executable-find "jq"))
      :action (lambda ()
                (shell-command-on-region
                 (point-min) (point-max)
                 "jq -c ." nil t)
                (message "JSON minified")))

     (init-dwim-make-action
      :title "Validate JSON"
      :description "Check whether the buffer contains valid JSON"
      :category "JSON"
      :priority 90
      :action (lambda ()
                (condition-case err
                    (progn
                      (json-read-from-string
                       (buffer-substring-no-properties (point-min) (point-max)))
                      (message "✓ Valid JSON"))
                  (error (message "✗ Invalid JSON: %s" err)))))

     (init-dwim-make-action
      :title "Copy JSON path at point"
      :description "Copy the dot-notation key path for the value at point"
      :category "JSON"
      :priority 80
      :predicate (lambda () (init-dwim--json-path-at-point))
      :action (lambda ()
                (let ((path (init-dwim--json-path-at-point)))
                  (if path
                      (progn (kill-new path) (message "Copied path: %s" path))
                    (user-error "Could not determine JSON path")))))

     (init-dwim-make-action
      :title "jq query on buffer"
      :description "Run a jq expression and show the result"
      :category "JSON"
      :priority 78
      :predicate (lambda () (executable-find "jq"))
      :action (lambda ()
                (let* ((expr (read-string "jq expression: " "."))
                       (result (shell-command-to-string
                                (format "echo %s | jq %s"
                                        (shell-quote-argument
                                         (buffer-substring-no-properties
                                          (point-min) (point-max)))
                                        (shell-quote-argument expr)))))
                  (with-current-buffer (get-buffer-create "*jq output*")
                    (erase-buffer)
                    (insert result)
                    (json-mode))
                  (pop-to-buffer "*jq output*"))))

     (init-dwim-make-action
      :title "Sort JSON keys"
      :description "Sort all object keys alphabetically"
      :category "JSON"
      :priority 70
      :predicate (lambda () (executable-find "jq"))
      :action (lambda ()
                (shell-command-on-region
                 (point-min) (point-max)
                 "jq --sort-keys ." nil t)))))

   ((init-dwim--yaml-mode-p)
    (list
     (init-dwim-make-action
      :title "Validate YAML"
      :description "Check whether the buffer is valid YAML (via python/ruby)"
      :category "YAML"
      :priority 90
      :predicate (lambda () (or (executable-find "python3")
                                (executable-find "ruby")))
      :action (lambda ()
                (let* ((file (or (buffer-file-name)
                                 (let ((tmp (make-temp-file "dwim-yaml" nil ".yaml")))
                                   (write-region (point-min) (point-max) tmp)
                                   tmp)))
                       (cmd (if (executable-find "python3")
                                (format "python3 -c \"import yaml,sys; yaml.safe_load(open('%s'))\" && echo OK"
                                        file)
                              (format "ruby -ryaml -e \"YAML.load_file('%s'); puts 'OK'\"" file)))
                       (result (shell-command-to-string cmd)))
                  (message (if (string-match-p "OK" result)
                               "✓ Valid YAML"
                             (concat "✗ " (string-trim result)))))))

     (init-dwim-make-action
      :title "Convert YAML to JSON"
      :description "Convert this YAML buffer to JSON and display it"
      :category "YAML"
      :priority 80
      :predicate (lambda () (executable-find "python3"))
      :action (lambda ()
                (let* ((yaml-text (buffer-substring-no-properties (point-min) (point-max)))
                       (result (with-temp-buffer
                                 (insert yaml-text)
                                 (shell-command-on-region
                                  (point-min) (point-max)
                                  "python3 -c 'import sys,yaml,json; print(json.dumps(yaml.safe_load(sys.stdin), indent=2))'"
                                  nil t)
                                 (buffer-string))))
                  (with-current-buffer (get-buffer-create "*yaml→json*")
                    (erase-buffer)
                    (insert result)
                    (when (fboundp 'json-mode) (json-mode)))
                  (pop-to-buffer "*yaml→json*"))))

     (init-dwim-make-action
      :title "Indent YAML region"
      :description "Re-indent the YAML region or buffer"
      :category "YAML"
      :priority 75
      :action (lambda ()
                (if (use-region-p)
                    (indent-region (region-beginning) (region-end))
                  (indent-region (point-min) (point-max)))))))))

;;; ── CSV ──────────────────────────────────────────────────────────────────

(defun init-dwim-csv-provider ()
  "Return actions for CSV buffers."
  (when (init-dwim--csv-mode-p)
    (list
     (init-dwim-make-action
      :title "Align CSV columns"
      :description "Visually align all columns in the CSV buffer"
      :category "CSV"
      :priority 95
      :predicate (lambda () (fboundp 'csv-align-fields))
      :action (lambda () (csv-align-fields nil (point-min) (point-max))))

     (init-dwim-make-action
      :title "Unalign CSV columns"
      :description "Remove visual alignment padding from the CSV buffer"
      :category "CSV"
      :priority 88
      :predicate (lambda () (fboundp 'csv-unalign-fields))
      :action (lambda () (csv-unalign-fields nil (point-min) (point-max))))

     (init-dwim-make-action
      :title "Sort by current column"
      :description "Sort CSV rows by the column at point"
      :category "CSV"
      :priority 85
      :predicate (lambda () (fboundp 'csv-sort-fields))
      :action (lambda () (call-interactively #'csv-sort-fields)))

     (init-dwim-make-action
      :title "Reverse sort by column"
      :description "Sort CSV rows by the column at point (descending)"
      :category "CSV"
      :priority 83
      :predicate (lambda () (fboundp 'csv-sort-fields))
      :action (lambda () (call-interactively #'csv-reverse-sort-fields)))

     (init-dwim-make-action
      :title "Kill current column"
      :description "Delete the CSV column at point from all rows"
      :category "CSV"
      :priority 75
      :predicate (lambda () (fboundp 'csv-kill-fields))
      :action (lambda () (call-interactively #'csv-kill-fields)))

     (init-dwim-make-action
      :title "Transpose CSV"
      :description "Swap rows and columns in the CSV buffer"
      :category "CSV"
      :priority 68
      :predicate (lambda () (fboundp 'csv-transpose))
      :action (lambda () (csv-transpose (point-min) (point-max))))

     (init-dwim-make-action
      :title "Convert CSV to Org table"
      :description "Parse the CSV buffer as an Org table"
      :category "CSV"
      :priority 65
      :predicate (lambda () (fboundp 'org-table-convert-region))
      :action (lambda ()
                (org-mode)
                (org-table-convert-region (point-min) (point-max) ?\,)
                (message "Converted to Org table")))

     (init-dwim-make-action
      :title "Show CSV header fields"
      :description "Display column names from the first row in the minibuffer"
      :category "CSV"
      :priority 60
      :action (lambda ()
                (save-excursion
                  (goto-char (point-min))
                  (let ((header (buffer-substring-no-properties
                                 (line-beginning-position)
                                 (line-end-position))))
                    (message "Headers: %s" header))))))))

;;; ── Python ────────────────────────────────────────────────────────────────

(defun init-dwim-python-provider ()
  "Return actions specific to Python buffers."
  (when (init-dwim--python-mode-p)
    (list
     (init-dwim-make-action
      :title "Run file with Python"
      :description "Execute the current file with python3"
      :category "Python"
      :priority 95
      :predicate (lambda () (and (init-dwim--buffer-file-p) (executable-find "python3")))
      :action (lambda ()
                (compile (format "python3 %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Run pytest on file"
      :description "Run pytest for the current test file"
      :category "Python"
      :priority 92
      :predicate (lambda ()
                   (or (fboundp 'pytest-one)
                       (fboundp 'pytest-module)
                       (executable-find "pytest")))
      :action (lambda ()
                (cond
                 ((fboundp 'pytest-module) (pytest-module))
                 ((executable-find "pytest")
                  (compile (format "pytest %s -v"
                                   (shell-quote-argument (buffer-file-name)))))
                 (t (user-error "pytest not available")))))

     (init-dwim-make-action
      :title "Run nearest pytest"
      :description "Run the test function nearest to point"
      :category "Python"
      :priority 90
      :predicate (lambda () (fboundp 'pytest-one))
      :action (lambda () (call-interactively #'pytest-one)))

     (init-dwim-make-action
      :title "Start Python shell"
      :description "Open a Python interactive shell for this buffer"
      :category "Python"
      :priority 88
      :predicate (lambda () (fboundp 'run-python))
      :action (lambda () (run-python nil nil t)))

     (init-dwim-make-action
      :title "Send defun to Python shell"
      :description "Evaluate the function at point in the Python shell"
      :category "Python"
      :priority 85
      :predicate (lambda () (fboundp 'python-shell-send-defun))
      :action (lambda () (python-shell-send-defun nil)))

     (init-dwim-make-action
      :title "Send buffer to Python shell"
      :description "Evaluate the entire buffer in the Python shell"
      :category "Python"
      :priority 82
      :predicate (lambda () (fboundp 'python-shell-send-buffer))
      :action (lambda () (python-shell-send-buffer)))

     (init-dwim-make-action
      :title "Check with flake8"
      :description "Run flake8 on the current file"
      :category "Python"
      :priority 78
      :predicate (lambda () (and (init-dwim--buffer-file-p) (executable-find "flake8")))
      :action (lambda ()
                (compile (format "flake8 %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Type-check with mypy"
      :description "Run mypy type checker on the current file"
      :category "Python"
      :priority 76
      :predicate (lambda () (and (init-dwim--buffer-file-p) (executable-find "mypy")))
      :action (lambda ()
                (compile (format "mypy %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Format with black"
      :description "Format the buffer with the black formatter"
      :category "Python"
      :priority 80
      :predicate (lambda () (and (init-dwim--buffer-file-p) (executable-find "black")))
      :action (lambda ()
                (shell-command
                 (format "black %s" (shell-quote-argument (buffer-file-name))))
                (revert-buffer nil t t)))

     (init-dwim-make-action
      :title "Sort imports with isort"
      :description "Sort and organise imports using isort"
      :category "Python"
      :priority 75
      :predicate (lambda () (and (init-dwim--buffer-file-p) (executable-find "isort")))
      :action (lambda ()
                (shell-command
                 (format "isort %s" (shell-quote-argument (buffer-file-name))))
                (revert-buffer nil t t)))

     (init-dwim-make-action
      :title "Create virtualenv"
      :description "Create a new Python virtualenv in the project root"
      :category "Python"
      :priority 68
      :predicate (lambda () (executable-find "python3"))
      :action (lambda ()
                (let* ((dir (read-directory-name "Virtualenv directory: "
                                                 (init-dwim--project-root)
                                                 nil nil ".venv")))
                  (compile (format "python3 -m venv %s"
                                   (shell-quote-argument dir))))))

     (init-dwim-make-action
      :title "Activate virtualenv"
      :description "Set VIRTUAL_ENV and update PATH for a chosen venv"
      :category "Python"
      :priority 66
      :predicate (lambda () (fboundp 'pyvenv-activate))
      :action (lambda () (call-interactively #'pyvenv-activate)))

     (init-dwim-make-action
      :title "pip install requirements"
      :description "Install packages from requirements.txt"
      :category "Python"
      :priority 64
      :predicate (lambda ()
                   (and (executable-find "pip")
                        (init-dwim-extra--project-has-file-p "requirements.txt")))
      :action (lambda ()
                (init-dwim--run-in-project "pip install -r requirements.txt")))

     (init-dwim-make-action
      :title "Run pytest with coverage"
      :description "Run pytest with coverage report"
      :category "Python"
      :priority 62
      :predicate (lambda ()
                   (or (executable-find "pytest")
                       (executable-find "python3")))
      :action (lambda ()
                (init-dwim--run-in-project "pytest --cov --cov-report=term-missing")))

     (init-dwim-make-action
      :title "Open IPython shell"
      :description "Start an enhanced interactive Python shell"
      :category "Python"
      :priority 60
      :predicate (lambda () (executable-find "ipython"))
      :action (lambda ()
                (let ((buf (get-buffer-create "*IPython*")))
                  (make-comint-in-buffer "IPython" buf "ipython")
                  (pop-to-buffer buf))))
     
     (init-dwim-make-action
      :title "Insert breakpoint"
      :description "Insert a breakpoint() call at point"
      :category "Python"
      :priority 70
      :action (lambda ()
                (back-to-indentation)
                (open-line 1)
                (insert "breakpoint()  # noqa")
                (python-indent-line))))))

;;; ── Package management ────────────────────────────────────────────────────

(defun init-dwim-package-provider ()
  "Return package and straight.el management actions."
  (list
   (init-dwim-make-action
    :title "List installed packages"
    :description "Open the package list buffer"
    :category "Package"
    :priority 70
    :action (lambda () (list-packages)))

   (init-dwim-make-action
    :title "Install package"
    :description "Install a package with straight or package.el"
    :category "Package"
    :priority 68
    :action (lambda ()
              (if (fboundp 'straight-use-package)
                  (call-interactively #'straight-use-package)
                (call-interactively #'package-install))))

   (init-dwim-make-action
    :title "straight: pull all"
    :description "Update all straight.el recipes from their remotes"
    :category "Package"
    :priority 65
    :predicate (lambda () (fboundp 'straight-pull-all))
    :action (lambda () (straight-pull-all)))

   (init-dwim-make-action
    :title "straight: rebuild all"
    :description "Rebuild all straight.el packages"
    :category "Package"
    :priority 62
    :predicate (lambda () (fboundp 'straight-rebuild-all))
    :action (lambda () (straight-rebuild-all)))

   (init-dwim-make-action
    :title "straight: check for updates"
    :description "Fetch and check for updates without applying them"
    :category "Package"
    :priority 60
    :predicate (lambda () (fboundp 'straight-fetch-all))
    :action (lambda () (straight-fetch-all)))

   (init-dwim-make-action
    :title "straight: freeze lockfile"
    :description "Write the current package versions to a lockfile"
    :category "Package"
    :priority 55
    :predicate (lambda () (fboundp 'straight-freeze-versions))
    :action (lambda () (straight-freeze-versions)))

   (init-dwim-make-action
    :title "straight: thaw lockfile"
    :description "Restore package versions from the lockfile"
    :category "Package"
    :priority 53
    :predicate (lambda () (fboundp 'straight-thaw-versions))
    :action (lambda () (straight-thaw-versions)))

   (init-dwim-make-action
    :title "straight: fetch all"
    :description "Fetch all straight.el remotes without merging"
    :category "Package"
    :priority 58
    :predicate (lambda () (fboundp 'straight-fetch-all))
    :action (lambda () (straight-fetch-all)))

   (init-dwim-make-action
    :title "straight: visit repo"
    :description "Open the local git repo for a straight.el package"
    :category "Package"
    :priority 52
    :predicate (lambda () (fboundp 'straight-visit-package))
    :action (lambda () (call-interactively #'straight-visit-package)))

   (init-dwim-make-action
    :title "Upgrade package"
    :description "Upgrade a specific installed package"
    :category "Package"
    :priority 66
    :predicate (lambda () (fboundp 'package-upgrade))
    :action (lambda () (call-interactively #'package-upgrade)))

   (init-dwim-make-action
    :title "Remove package"
    :description "Delete an installed package"
    :category "Package"
    :priority 50
    :predicate (lambda () (fboundp 'package-delete))
    :action (lambda () (call-interactively #'package-delete)))
   
   (init-dwim-make-action
    :title "Describe package at point"
    :description "Show information about the package named at point"
    :category "Package"
    :priority 72
    :predicate (lambda ()
                 (and (init-dwim--symbol-string)
                      (intern-soft (init-dwim--symbol-string))
                      (or (fboundp 'describe-package)
                          (fboundp 'straight--get-package))))
    :action (lambda ()
              (let ((sym (intern-soft (init-dwim--symbol-string))))
                (when sym
                  (describe-package sym)))))))

(defun init-dwim-package-menu-provider ()
  "Actions for the `list-packages' buffer."
  (when (derived-mode-p 'package-menu-mode)
    (let (actions)
      (push
       (init-dwim-make-action
        :title "Execute marked package actions"
        :description "Install, upgrade or delete the packages that are marked"
        :category "PackageMenu"
        :priority 96
        :predicate (lambda () (commandp 'package-menu-execute))
        :action (lambda () (call-interactively #'package-menu-execute)))
       actions)

      (push
       (init-dwim-make-action
        :title "Mark upgradable packages"
        :description "Mark every package that has a newer version available"
        :category "PackageMenu"
        :priority 95
        :predicate (lambda () (commandp 'package-menu-mark-upgrades))
        :action (lambda () (call-interactively #'package-menu-mark-upgrades)))
       actions)

      (push
       (init-dwim-make-action
        :title "Describe package"
        :description "Show the description of the package at point"
        :category "PackageMenu"
        :priority 85
        :predicate (lambda () (commandp 'package-menu-describe-package))
        :action (lambda () (call-interactively #'package-menu-describe-package)))
       actions)

      (push
       (init-dwim-make-action
        :title "Mark package for installation"
        :description "Mark the package at point to be installed"
        :category "PackageMenu"
        :priority 80
        :predicate (lambda () (commandp 'package-menu-mark-install))
        :action (lambda () (call-interactively #'package-menu-mark-install)))
       actions)

      (push
       (init-dwim-make-action
        :title "Mark package for deletion"
        :description "Mark the package at point to be deleted"
        :category "PackageMenu"
        :priority 78
        :predicate (lambda () (commandp 'package-menu-mark-delete))
        :action (lambda () (call-interactively #'package-menu-mark-delete)))
       actions)

      (push
       (init-dwim-make-action
        :title "Unmark package"
        :description "Remove the mark from the package at point"
        :category "PackageMenu"
        :priority 70
        :predicate (lambda () (commandp 'package-menu-mark-unmark))
        :action (lambda () (call-interactively #'package-menu-mark-unmark)))
       actions)

      (push
       (init-dwim-make-action
        :title "Refresh package list"
        :description "Fetch the package archives again and redraw the list"
        :category "PackageMenu"
        :priority 72
        :predicate (lambda () (commandp 'package-menu-refresh))
        :action (lambda () (call-interactively #'package-menu-refresh)))
       actions)

      (push
       (init-dwim-make-action
        :title "Filter packages by status"
        :description "Show only installed, available, upgradable or other packages"
        :category "PackageMenu"
        :priority 68
        :predicate (lambda () (commandp 'package-menu-filter-by-status))
        :action (lambda () (call-interactively #'package-menu-filter-by-status)))
       actions)

      (push
       (init-dwim-make-action
        :title "Filter packages by name"
        :description "Show only packages whose name matches a regexp"
        :category "PackageMenu"
        :priority 67
        :predicate (lambda () (commandp 'package-menu-filter-by-name))
        :action (lambda () (call-interactively #'package-menu-filter-by-name)))
       actions)

      (push
       (init-dwim-make-action
        :title "Filter packages by keyword"
        :description "Show only packages that have a given keyword"
        :category "PackageMenu"
        :priority 66
        :predicate (lambda () (commandp 'package-menu-filter-by-keyword))
        :action (lambda () (call-interactively #'package-menu-filter-by-keyword)))
       actions)

      (push
       (init-dwim-make-action
        :title "Clear package filter"
        :description "Show all packages again"
        :category "PackageMenu"
        :priority 65
        :predicate (lambda () (commandp 'package-menu-clear-filter))
        :action (lambda () (call-interactively #'package-menu-clear-filter)))
       actions)
      actions)))

;;; ── VC directory ────────────────────────────────────────────────────────────

(defun init-dwim-vc-dir-provider ()
  "Actions for `vc-dir' buffers."
  (when (derived-mode-p 'vc-dir-mode)
    (let (actions)
      (push
       (init-dwim-make-action
        :title "Commit marked files"
        :description "Check in the marked files, or the file at point"
        :category "VCDir"
        :priority 95
        :predicate (lambda () (commandp 'vc-next-action))
        :action (lambda () (call-interactively #'vc-next-action)))
       actions)

      (push
       (init-dwim-make-action
        :title "Open file at point"
        :description "Visit the file on this line"
        :category "VCDir"
        :priority 92
        :predicate (lambda () (commandp 'vc-dir-find-file))
        :action (lambda () (call-interactively #'vc-dir-find-file)))
       actions)

      (push
       (init-dwim-make-action
        :title "Mark file"
        :description "Mark the file at point for the next operation"
        :category "VCDir"
        :priority 90
        :predicate (lambda () (commandp 'vc-dir-mark))
        :action (lambda () (call-interactively #'vc-dir-mark)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show diff of file"
        :description "Show uncommitted changes of the file at point"
        :category "VCDir"
        :priority 88
        :predicate (lambda () (commandp 'vc-diff))
        :action (lambda () (call-interactively #'vc-diff)))
       actions)

      (push
       (init-dwim-make-action
        :title "Mark all files"
        :description "Mark every file in the listing"
        :category "VCDir"
        :priority 82
        :predicate (lambda () (commandp 'vc-dir-mark-all-files))
        :action (lambda () (call-interactively #'vc-dir-mark-all-files)))
       actions)

      (push
       (init-dwim-make-action
        :title "Unmark all files"
        :description "Remove all marks"
        :category "VCDir"
        :priority 80
        :predicate (lambda () (commandp 'vc-dir-unmark-all-files))
        :action (lambda () (call-interactively #'vc-dir-unmark-all-files)))
       actions)

      (push
       (init-dwim-make-action
        :title "Refresh status"
        :description "Recompute the version control state of the files"
        :category "VCDir"
        :priority 75
        :predicate (lambda () (commandp 'vc-dir-refresh))
        :action (lambda () (call-interactively #'vc-dir-refresh)))
       actions)

      (push
       (init-dwim-make-action
        :title "Revert file changes"
        :description "Discard uncommitted changes of the file at point"
        :category "VCDir"
        :priority 70
        :predicate (lambda () (commandp 'vc-revert))
        :action (lambda () (call-interactively #'vc-revert)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show log of file"
        :description "Show the revision history of the file at point"
        :category "VCDir"
        :priority 66
        :predicate (lambda () (commandp 'vc-print-log))
        :action (lambda () (call-interactively #'vc-print-log)))
       actions)

      (push
       (init-dwim-make-action
        :title "Hide up-to-date files"
        :description "Remove unchanged files from the listing"
        :category "VCDir"
        :priority 65
        :predicate (lambda () (commandp 'vc-dir-hide-up-to-date))
        :action (lambda () (call-interactively #'vc-dir-hide-up-to-date)))
       actions)

      (push
       (init-dwim-make-action
        :title "Ignore file"
        :description "Add the file at point to the ignore list"
        :category "VCDir"
        :priority 55
        :predicate (lambda () (commandp 'vc-dir-ignore))
        :action (lambda () (call-interactively #'vc-dir-ignore)))
       actions)
      actions)))

;;; Embark DWIM provider

(defun init-dwim-embark-provider ()
  "Return Embark actions for the thing at point."
  (when (featurep 'embark)
    (list
     (init-dwim-make-action
      :title "Embark act"
      :description "Open Embark actions for the target at point"
      :category "Embark"
      :priority 98
      :predicate (lambda () (fboundp 'embark-act))
      :action #'embark-act)

     (init-dwim-make-action
      :title "Embark DWIM"
      :description "Run Embark's default action for the target at point"
      :category "Embark"
      :priority 100
      :predicate (lambda () (fboundp 'embark-dwim))
      :action #'embark-dwim)

     (init-dwim-make-action
      :title "Embark collect"
      :description "Collect candidates related to the current target"
      :category "Embark"
      :priority 70
      :predicate (lambda () (fboundp 'embark-collect))
      :action #'embark-collect)

     (init-dwim-make-action
      :title "Embark become"
      :description "Switch to a different action category for the current target"
      :category "Embark"
      :priority 65
      :predicate (lambda () (fboundp 'embark-become))
      :action #'embark-become)

     (init-dwim-make-action
      :title "Embark act on all"
      :description "Apply an Embark action to all candidates"
      :category "Embark"
      :priority 63
      :predicate (lambda () (fboundp 'embark-act-all))
      :action #'embark-act-all)
     
     (init-dwim-make-action
      :title "Embark export"
      :description "Export current minibuffer or target candidates"
      :category "Embark"
      :priority 68
      :predicate (lambda () (fboundp 'embark-export))
      :action #'embark-export))))

;;; Project task / build DWIM provider

(defun init-dwim-project-task-provider ()
  "Return project task actions inferred from common project files."
  (let ((actions nil))

    ;; package.json
    (when (init-dwim-extra--project-has-file-p "package.json")
      (let ((manager (init-dwim-extra--js-package-manager)))
        (push
         (init-dwim-make-action
          :title (format "%s install" manager)
          :description "Install JavaScript dependencies"
          :category "Project"
          :priority 67
          :predicate (lambda () (executable-find manager))
          :action (lambda ()
                    (init-dwim--run-in-project (format "%s install" manager))))
         actions))

      (dolist (script (init-dwim-extra--package-json-scripts))
        (push (init-dwim-extra--package-script-action
               script
               (cond
                ((member script '("test" "check")) 92)
                ((member script '("build" "compile")) 88)
                ((member script '("lint" "format")) 82)
                ((member script '("dev" "start")) 78)
                (t 70)))
              actions)))

    ;; Justfile
    (when (init-dwim-extra--project-has-any-file-p "Justfile" "justfile")
      (push
       (init-dwim-make-action
        :title "just"
        :description "Run default just recipe"
        :category "Project"
        :priority 86
        :predicate (lambda () (executable-find "just"))
        :action (lambda ()
                  (init-dwim--run-in-project "just")))
       actions)

      (push
       (init-dwim-make-action
        :title "choose just recipe"
        :description "Choose and run a just recipe"
        :category "Project"
        :priority 80
        :predicate (lambda () (executable-find "just"))
        :action
        (lambda ()
          (let* ((default-directory (init-dwim--project-root))
                 (recipes
                  (split-string
                   (shell-command-to-string "just --summary")
                   "[ \n]+" t))
                 (recipe (completing-read "Just recipe: " recipes nil t)))
            (init-dwim--run-in-project
             (format "just %s" recipe)))))
       actions))

    ;; Cargo
    (when (init-dwim-extra--project-has-file-p "Cargo.toml")
      (dolist (pair '(("cargo test" . 92)
                      ("cargo check" . 88)
                      ("cargo build" . 84)
                      ("cargo fmt" . 80)
                      ("cargo clippy" . 78)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda () (executable-find "cargo"))
          :action (lambda ()
                    (init-dwim--run-in-project (car pair))))
         actions)))

    ;; Go
    (when (init-dwim-extra--project-has-file-p "go.mod")
      (dolist (pair '(("go test ./..." . 92)
                      ("go test ./... -race" . 86)
                      ("go vet ./..." . 82)
                      ("go mod tidy" . 78)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda () (executable-find "go"))
          :action (lambda ()
                    (init-dwim--run-in-project (car pair))))
         actions)))

    ;; Python
    (when (init-dwim-extra--project-has-any-file-p "uv.lock"
                                                   "pyproject.toml"
                                                   "setup.py"
                                                   "pytest.ini")
      (dolist (pair '(("pytest" . 92)
                      ("python -m pytest" . 90)
                      ("ruff check ." . 84)
                      ("ruff format ." . 80)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda ()
                       (executable-find
                        (car (split-string (car pair)))))
          :action (lambda ()
                    (init-dwim--run-in-project (car pair))))
         actions)))

    ;; Ruby / Bundler / RSpec
    (when (init-dwim-extra--project-has-any-file-p "Gemfile" "Gemfile.lock")
      (dolist (pair '(("bundle install" . 80)
                      ("bundle exec rspec" . 92)
                      ("bundle exec rake" . 82)
                      ("bundle exec rubocop" . 78)
                      ("bundle exec rubocop -a" . 76)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda () (executable-find "bundle"))
          :action (let ((cmd (car pair)))
                    (lambda ()
                      (init-dwim--run-in-project cmd))))
         actions)))

    ;; Java / Maven
    (when (init-dwim-extra--project-has-file-p "pom.xml")
      (dolist (pair '(("mvn test" . 92)
                      ("mvn package" . 86)
                      ("mvn compile" . 82)
                      ("mvn clean" . 78)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda () (executable-find "mvn"))
          :action (let ((cmd (car pair)))
                    (lambda ()
                      (init-dwim--run-in-project cmd))))
         actions)))

    ;; Java / Gradle
    (when (init-dwim-extra--project-has-any-file-p "build.gradle" "build.gradle.kts")
      (dolist (pair '(("gradle test" . 92)
                      ("gradle build" . 86)
                      ("gradle clean" . 78)
                      ("gradle check" . 84)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda ()
                       (or (executable-find "gradle")
                           (file-executable-p
                            (expand-file-name "gradlew"
                                              (init-dwim--project-root)))))
          :action (let ((cmd (car pair)))
                    (lambda ()
                      (init-dwim--run-in-project
                       (if (file-executable-p
                            (expand-file-name "gradlew"
                                              (init-dwim--project-root)))
                           (concat "./gradlew " (cadr (split-string cmd)))
                         cmd)))))
         actions)))

    ;; Elixir / Mix
    (when (init-dwim-extra--project-has-file-p "mix.exs")
      (dolist (pair '(("mix test" . 92)
                      ("mix compile" . 86)
                      ("mix format" . 82)
                      ("mix deps.get" . 78)
                      ("mix credo" . 76)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Project"
          :priority (cdr pair)
          :predicate (lambda () (executable-find "mix"))
          :action (let ((cmd (car pair)))
                    (lambda ()
                      (init-dwim--run-in-project cmd))))
         actions)))

    actions))

(defun init-dwim-project-task-extra-provider ()
  "Return project task actions inferred from additional build files."
  (let ((actions nil)
        (root (init-dwim--project-root)))

    ;; Makefile
    (when-let ((makefile (cl-find-if #'init-dwim-extra--project-has-file-p
                                     '("Makefile" "makefile" "GNUmakefile"))))
      (dolist (target (init-dwim-extra--cached-file-parse
                       (init-dwim-extra--project-file makefile)
                       #'init-dwim-extra--parse-make-targets))
        (push (init-dwim-extra--project-command-action
               "make"
               target
               (init-dwim-extra--task-priority target))
              actions)))

    ;; Taskfile
    (when-let ((taskfile (cl-find-if #'init-dwim-extra--project-has-file-p
                                     '("Taskfile.yml" "Taskfile.yaml" "taskfile.yml"))))
      (dolist (task (init-dwim-extra--cached-file-parse
                     (init-dwim-extra--project-file taskfile)
                     #'init-dwim-extra--parse-taskfile))
        (push (init-dwim-extra--project-command-action
               "task"
               task
               (init-dwim-extra--task-priority task))
              actions)))

    ;; uv
    (when (init-dwim-extra--project-has-file-p "uv.lock")
      (push
       (init-dwim-make-action
        :title "uv sync"
        :description "Install the locked dependencies into the uv environment"
        :category "Project"
        :priority 74
        :predicate (lambda () (executable-find "uv"))
        :action (lambda ()
                  (init-dwim--run-in-project "uv sync")))
       actions)

      (push
       (init-dwim-make-action
        :title "uv lock"
        :description "Update the uv lock file"
        :category "Project"
        :priority 60
        :predicate (lambda () (executable-find "uv"))
        :action (lambda ()
                  (init-dwim--run-in-project "uv lock")))
       actions)

      (push
       (init-dwim-make-action
        :title "uv run…"
        :description "Run a command you enter in the uv environment"
        :category "Project"
        :priority 66
        :predicate (lambda () (executable-find "uv"))
        :action (lambda ()
                  (init-dwim--run-in-project
                   (concat "uv run " (read-shell-command "uv run " "pytest")))))
       actions))

    ;; Poetry
    (when (init-dwim-extra--project-has-file-p "poetry.lock")
      (push
       (init-dwim-make-action
        :title "poetry install"
        :description "Install the locked dependencies with Poetry"
        :category "Project"
        :priority 74
        :predicate (lambda () (executable-find "poetry"))
        :action (lambda ()
                  (init-dwim--run-in-project "poetry install")))
       actions)

      (push
       (init-dwim-make-action
        :title "poetry run pytest"
        :description "Run the test suite inside the Poetry environment"
        :category "Project"
        :priority 88
        :predicate (lambda () (executable-find "poetry"))
        :action (lambda ()
                  (init-dwim--run-in-project "poetry run pytest")))
       actions))

    ;; Deno
    (when-let ((tasks (alist-get 'tasks (init-dwim-extra--json-file-read "deno.json"))))
      (dolist (cell tasks)
        (let ((name (symbol-name (car cell))))
          (push (init-dwim-extra--project-command-action
                 "deno task"
                 name
                 (init-dwim-extra--task-priority name))
                actions))))

    ;; Composer
    (when (init-dwim-extra--project-has-file-p "composer.json")
      (push
       (init-dwim-make-action
        :title "composer install"
        :description "Install PHP dependencies"
        :category "Project"
        :priority 67
        :predicate (lambda () (executable-find "composer"))
        :action (lambda ()
                  (init-dwim--run-in-project "composer install")))
       actions)

      (dolist (cell (alist-get 'scripts (init-dwim-extra--json-file-read "composer.json")))
        (let ((name (symbol-name (car cell))))
          (unless (string-match-p "\\`\\(?:pre\\|post\\)-" name)
            (push (init-dwim-extra--project-command-action
                   "composer run-script"
                   name
                   (init-dwim-extra--task-priority name))
                  actions)))))

    ;; Terraform
    (when (ignore-errors (directory-files root nil "\\.tf\\'"))
      (dolist (spec '(("terraform validate" 84 "Check the configuration for errors")
                      ("terraform plan" 78 "Preview the changes Terraform would make")
                      ("terraform fmt -recursive" 80 "Format all Terraform files")
                      ("terraform init" 70 "Initialize providers and modules")))
        (let ((command (nth 0 spec)))
          (push
           (init-dwim-make-action
            :title command
            :description (nth 2 spec)
            :category "Project"
            :priority (nth 1 spec)
            :predicate (lambda () (executable-find "terraform"))
            :action (lambda ()
                      (init-dwim--run-in-project command)))
           actions))))

    ;; Nix flake
    (when (init-dwim-extra--project-has-file-p "flake.nix")
      (dolist (spec '(("nix flake check" 84 "Evaluate and test the flake")
                      ("nix build" 80 "Build the default flake output")
                      ("nix flake update" 60 "Update the flake lock file")))
        (let ((command (nth 0 spec)))
          (push
           (init-dwim-make-action
            :title command
            :description (nth 2 spec)
            :category "Project"
            :priority (nth 1 spec)
            :predicate (lambda () (executable-find "nix"))
            :action (lambda ()
                      (init-dwim--run-in-project command)))
           actions))))

    actions))

;;; ── Docker ────────────────────────────────────────────────────────────────

(defun init-dwim-docker-provider ()
  "Return Docker and Docker Compose actions."
  (let ((actions nil))

    (when (init-dwim-extra--project-has-file-p "Dockerfile")
      (push
       (init-dwim-make-action
        :title "docker build project"
        :description "Build Docker image from project Dockerfile"
        :category "Docker"
        :priority 84
        :predicate (lambda () (executable-find "docker"))
        :action
        (lambda ()
          (let* ((root (directory-file-name
                        (file-name-nondirectory
                         (directory-file-name
                          (init-dwim--project-root)))))
                 (tag (read-string "Docker tag: " root)))
            (init-dwim--run-in-project
             (format "docker build -t %s ." tag)))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker run image"
        :description "Run a Docker image by name"
        :category "Docker"
        :priority 70
        :predicate (lambda () (executable-find "docker"))
        :action
        (lambda ()
          (let ((image (read-string "Image: ")))
            (init-dwim--run-in-project (format "docker run --rm -it %s" image) t))))
       actions))

    (when (init-dwim-extra--docker-compose-file-p)
      (dolist (pair '(("docker compose up" . 88)
                      ("docker compose up --build" . 86)
                      ("docker compose down" . 78)
                      ("docker compose ps" . 72)
                      ("docker compose logs -f" . 70)))
        (push
         (init-dwim-make-action
          :title (car pair)
          :description (format "Run `%s' in the project" (car pair))
          :category "Docker"
          :priority (cdr pair)
          :predicate (lambda () (executable-find "docker"))
          :action
          (let ((cmd (car pair)))
            (lambda ()
              (init-dwim--run-in-project cmd))))
         actions)))

    ;; Always-available Docker commands (don't require a project file)
    (when (executable-find "docker")
      (push
       (init-dwim-make-action
        :title "docker ps"
        :description "List currently running containers"
        :category "Docker"
        :priority 75
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (compile "docker ps")))
       actions)

      (push
       (init-dwim-make-action
        :title "docker stop container"
        :description "Stop a running container by name"
        :category "Docker"
        :priority 68
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (let ((name (read-string "Container name: ")))
                    (compile (format "docker stop %s"
                                     (shell-quote-argument name))))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker rm container"
        :description "Remove a stopped container by name"
        :category "Docker"
        :priority 66
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (let ((name (read-string "Container name: ")))
                    (compile (format "docker rm %s"
                                     (shell-quote-argument name))))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker exec shell"
        :description "Open a shell inside a running container"
        :category "Docker"
        :priority 74
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (let ((name (read-string "Container name: ")))
                    (async-shell-command
                     (format "docker exec -it %s sh"
                             (shell-quote-argument name))))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker compose exec"
        :description "Exec a command in a running compose service"
        :category "Docker"
        :priority 72
        :predicate (lambda ()
                     (and (executable-find "docker")
                          (init-dwim-extra--docker-compose-file-p)))
        :action (lambda ()
                  (let* ((svc (read-string "Service: "))
                         (cmd (read-string "Command: " "sh")))
                    (async-shell-command
                     (format "docker compose exec %s %s"
                             (shell-quote-argument svc)
                             cmd)))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker image ls"
        :description "List locally available Docker images"
        :category "Docker"
        :priority 64
        :predicate (lambda () (executable-find "docker"))
        :action (lambda () (compile "docker image ls")))
       actions)

      (push
       (init-dwim-make-action
        :title "docker pull image"
        :description "Pull an image from a registry"
        :category "Docker"
        :priority 69
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (let ((image (read-string "Image to pull: ")))
                    (compile (format "docker pull %s"
                                     (shell-quote-argument image))))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker logs (follow)"
        :description "Follow log output of a running container"
        :category "Docker"
        :priority 71
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (let ((name (read-string "Container name: ")))
                    (async-shell-command
                     (format "docker logs -f %s"
                             (shell-quote-argument name))))))
       actions)

      (push
       (init-dwim-make-action
        :title "docker volume ls"
        :description "List all Docker volumes"
        :category "Docker"
        :priority 60
        :predicate (lambda () (executable-find "docker"))
        :action (lambda () (compile "docker volume ls")))
       actions)

      (push
       (init-dwim-make-action
        :title "docker network ls"
        :description "List all Docker networks"
        :category "Docker"
        :priority 58
        :predicate (lambda () (executable-find "docker"))
        :action (lambda () (compile "docker network ls")))
       actions)

      (push
       (init-dwim-make-action
        :title "docker compose restart"
        :description "Restart all Compose services"
        :category "Docker"
        :priority 77
        :predicate (lambda ()
                     (and (executable-find "docker")
                          (init-dwim-extra--docker-compose-file-p)))
        :action (lambda ()
                  (init-dwim--run-in-project
                   "docker compose restart")))
       actions)
      
      (push
       (init-dwim-make-action
        :title "docker system prune"
        :description "Reclaim disk space by removing unused Docker data"
        :category "Docker"
        :priority 55
        :predicate (lambda () (executable-find "docker"))
        :action (lambda ()
                  (when (yes-or-no-p
                         "Run docker system prune? This removes unused data: ")
                    (compile "docker system prune -f"))))
       actions))

    actions))

(defun init-dwim-docker-extra-provider ()
  "Additional Docker actions for Dockerfile buffers and Compose services."
  (let ((actions nil)
        (root (init-dwim--project-root)))
    (when (init-dwim--dockerfile-buffer-p)
      (let ((file buffer-file-name))
        (push
         (init-dwim-make-action
          :title "docker build this Dockerfile"
          :description "Build an image from the Dockerfile in this buffer"
          :category "Docker"
          :priority 86
          :predicate (lambda () (executable-find "docker"))
          :action (lambda ()
                    (let ((tag (read-string "Docker tag: "
                                            (file-name-nondirectory
                                             (directory-file-name root)))))
                      (init-dwim--run-in-project
                       (format "docker build -f %s -t %s ."
                               (shell-quote-argument (file-relative-name file root))
                               (shell-quote-argument tag))))))
         actions)

        (push
         (init-dwim-make-action
          :title "hadolint this Dockerfile"
          :description "Lint the Dockerfile in this buffer with hadolint"
          :category "Docker"
          :priority 80
          :predicate (lambda () (executable-find "hadolint"))
          :action (lambda ()
                    (init-dwim--run-in-project
                     (format "hadolint %s"
                             (shell-quote-argument (file-relative-name file root))))))
         actions)))

    (when-let ((compose (cl-find-if #'init-dwim-extra--project-has-file-p
                                    '("compose.yaml" "compose.yml"
                                      "docker-compose.yaml" "docker-compose.yml"))))
      (dolist (service (init-dwim-extra--cached-file-parse
                        (init-dwim-extra--project-file compose)
                        #'init-dwim-extra--parse-compose-services))
        (let ((name (shell-quote-argument service)))
          (push
           (init-dwim-make-action
            :title (format "docker compose logs -f %s" service)
            :description (format "Follow the logs of the %s service" service)
            :category "Docker"
            :priority 69
            :predicate (lambda () (executable-find "docker"))
            :action (lambda ()
                      (init-dwim--run-in-project
                       (format "docker compose logs -f %s" name) t)))
           actions)

          (push
           (init-dwim-make-action
            :title (format "docker compose exec %s sh" service)
            :description (format "Open a shell inside the %s service" service)
            :category "Docker"
            :priority 67
            :predicate (lambda () (executable-find "docker"))
            :action (lambda ()
                      (init-dwim--run-in-project
                       (format "docker compose exec %s sh" name) t)))
           actions)

          (push
           (init-dwim-make-action
            :title (format "docker compose restart %s" service)
            :description (format "Restart the %s service" service)
            :category "Docker"
            :priority 66
            :predicate (lambda () (executable-find "docker"))
            :action (lambda ()
                      (init-dwim--run-in-project
                       (format "docker compose restart %s" name))))
           actions))))
    actions))

;;; Quick notes DWIM provider

(defun init-dwim-quick-note-provider ()
  "Return quick note and capture actions."
  (list
   (init-dwim-make-action
    :title "Quick note"
    :description "Append a quick note to the DWIM inbox file"
    :category "Notes"
    :priority 77
    :action
    (lambda ()
      (let ((note (read-string "Note: ")))
        (init-dwim-extra--append-org-note note nil)
        (message "Saved note"))))

   (init-dwim-make-action
    :title "Capture region as note"
    :description "Append selected text to the DWIM inbox file"
    :category "Notes"
    :priority 93
    :predicate #'use-region-p
    :action
    (lambda ()
      (let ((heading (read-string "Heading: "))
            (body (buffer-substring-no-properties
                   (region-beginning)
                   (region-end))))
        (init-dwim-extra--append-org-note heading body)
        (message "Captured region"))))

   (init-dwim-make-action
    :title "Open DWIM inbox"
    :description "Open the quick note inbox file"
    :category "Notes"
    :priority 65
    :action
    (lambda ()
      (find-file init-dwim-extra-inbox-file)))

   (init-dwim-make-action
    :title "Timestamped journal entry"
    :description "Append a dated entry to the journal file"
    :category "Notes"
    :priority 75
    :action
    (lambda ()
      (let* ((journal (or (and (boundp 'init-dwim-journal-file)
                               init-dwim-journal-file)
                          (expand-file-name "journal.org"
                                            (or (bound-and-true-p org-directory)
                                                user-emacs-directory))))
             (note (read-string "Journal entry: ")))
        (with-current-buffer (find-file-noselect journal)
          (goto-char (point-max))
          (unless (bolp) (insert "\n"))
          (insert (format-time-string "\n* %Y-%m-%d %A\n"))
          (insert note "\n")
          (save-buffer))
        (message "Journal entry saved"))))

   (init-dwim-make-action
    :title "Capture URL at point as note"
    :description "Fetch the page title and save as an Org link note"
    :category "Notes"
    :priority 70
    :predicate (lambda ()
                 (and (init-dwim--url-at-point)
                      (fboundp 'url-retrieve-synchronously)))
    :action
    (lambda ()
      (when-let ((url (init-dwim--url-at-point)))
        (let* ((buf (url-retrieve-synchronously url t t 5))
               (title (if buf
                          (with-current-buffer buf
                            (goto-char (point-min))
                            (if (re-search-forward
                                 "<title>\\([^<]+\\)</title>" nil t)
                                (decode-coding-string
                                 (match-string-no-properties 1)
                                 'utf-8)
                              url))
                        url))
               (link (format "[[%s][%s]]" url (string-trim title))))
          (when buf (kill-buffer buf))
          (init-dwim-extra--append-org-note title link)
          (message "Captured: %s" title)))))

   (init-dwim-make-action
    :title "List recent notes"
    :description "Browse headings in the quick-note inbox"
    :category "Notes"
    :priority 60
    :predicate (lambda ()
                 (and (fboundp 'consult-org-heading)
                      (file-exists-p init-dwim-extra-inbox-file)))
    :action
    (lambda ()
      (with-current-buffer
          (find-file-noselect init-dwim-extra-inbox-file)
        (consult-org-heading))))

   (init-dwim-make-action
    :title "Capture to daily note"
    :description "Append a timestamped entry to today's daily Org file"
    :category "Notes"
    :priority 72
    :action (lambda ()
              (let* ((date (format-time-string "%Y-%m-%d"))
                     (file (expand-file-name
                            (format "%s.org" date)
                            (or (bound-and-true-p org-directory)
                                user-emacs-directory)))
                     (note (read-string "Note: ")))
                (make-directory (file-name-directory file) t)
                (with-current-buffer (find-file-noselect file)
                  (goto-char (point-max))
                  (unless (bolp) (insert "\n"))
                  (insert (format "* %s\n  %s\n  %s\n"
                                  note
                                  (format-time-string "[%Y-%m-%d %a %H:%M]")
                                  ""))
                  (save-buffer))
                (message "Captured to %s" (file-name-nondirectory file)))))

   (init-dwim-make-action
    :title "Search all notes"
    :description "Ripgrep across the entire org-directory"
    :category "Notes"
    :priority 68
    :predicate (lambda ()
                 (and (bound-and-true-p org-directory)
                      (or (fboundp 'consult-ripgrep)
                          (executable-find "rg"))))
    :action (lambda ()
              (let ((dir (or (bound-and-true-p org-directory)
                             user-emacs-directory)))
                (if (fboundp 'consult-ripgrep)
                    (consult-ripgrep dir)
                  (rgrep (read-string "Search notes for: ") "*.org" dir)))))
   
   (init-dwim-make-action
    :title "Insert current date"
    :description "Insert today's date at point"
    :category "Notes"
    :priority 55
    :action
    (lambda ()
      (insert (format-time-string "%Y-%m-%d"))))))


;;; ── VC / built-in version control ─────────────────────────────────────────

(defun init-dwim-vc-provider ()
  "Return actions for Emacs' built-in VC system."
  (when (and (init-dwim--buffer-file-p)
             (fboundp 'vc-backend)
             (vc-backend (buffer-file-name)))
    (let ((file (buffer-file-name)))
      (list
       (init-dwim-make-action
        :title "VC diff current file"
        :description "Show a VC diff for the current file"
        :category "VC"
        :priority 72
        :predicate (lambda () (fboundp 'vc-diff))
        :action (lambda () (vc-diff nil)))

       (init-dwim-make-action
        :title "VC log current file"
        :description "Show VC history for the current file"
        :category "VC"
        :priority 70
        :predicate (lambda () (fboundp 'vc-print-log))
        :action (lambda () (vc-print-log)))

       (init-dwim-make-action
        :title "VC blame current file"
        :description "Annotate the current file with VC blame information"
        :category "VC"
        :priority 68
        :predicate (lambda () (fboundp 'vc-annotate))
        :action (lambda () (call-interactively #'vc-annotate)))

       (init-dwim-make-action
        :title "VC revert current file"
        :description "Revert the current file from version control"
        :category "VC"
        :priority 45
        :predicate (lambda () (fboundp 'vc-revert))
        :action (lambda () (vc-revert)))

       (init-dwim-make-action
        :title "VC register current file"
        :description "Register the current file with VC"
        :category "VC"
        :priority 35
        :predicate (lambda () (fboundp 'vc-register))
        :action (lambda () (vc-register)))

       (init-dwim-make-action
        :title "VC push (built-in)"
        :description "Push commits to the upstream remote"
        :category "VC"
        :priority 62
        :predicate (lambda () (fboundp 'vc-push))
        :action (lambda () (call-interactively #'vc-push)))

       (init-dwim-make-action
        :title "VC pull (built-in)"
        :description "Pull changes from the upstream remote"
        :category "VC"
        :priority 60
        :predicate (lambda () (fboundp 'vc-pull))
        :action (lambda () (call-interactively #'vc-pull)))

       (init-dwim-make-action
        :title "VC merge"
        :description "Merge a branch into the current working tree"
        :category "VC"
        :priority 55
        :predicate (lambda () (fboundp 'vc-merge))
        :action (lambda () (call-interactively #'vc-merge)))
       
       (init-dwim-make-action
        :title "VC next action"
        :description "Run VC's context-sensitive next action"
        :category "VC"
        :priority 65
        :predicate (lambda () (fboundp 'vc-next-action))
        :action (lambda () (vc-next-action nil)))))))

;;; ── Treesit ───────────────────────────────────────────────────────────────

(defun init-dwim-treesit-provider ()
  "Return actions for Emacs tree-sitter integration."
  (when (and (fboundp 'treesit-available-p)
             (treesit-available-p))
    (list
     (init-dwim-make-action
      :title "Treesit inspect node at point"
      :description "Inspect the tree-sitter node at point"
      :category "Treesit"
      :priority 64
      :predicate (lambda () (fboundp 'treesit-inspect-node-at-point))
      :action #'treesit-inspect-node-at-point)

     (init-dwim-make-action
      :title "Treesit copy node type"
      :description "Copy the type of the tree-sitter node at point"
      :category "Treesit"
      :priority 60
      :predicate (lambda () (fboundp 'treesit-node-at))
      :action (lambda ()
                (let ((node (treesit-node-at (point))))
                  (unless node (user-error "No tree-sitter node at point"))
                  (kill-new (treesit-node-type node))
                  (message "Copied node type: %s" (treesit-node-type node)))))

     (init-dwim-make-action
      :title "Treesit mark node at point"
      :description "Select the tree-sitter node at point"
      :category "Treesit"
      :priority 58
      :predicate (lambda () (fboundp 'treesit-node-at))
      :action (lambda ()
                (let ((node (treesit-node-at (point))))
                  (unless node (user-error "No tree-sitter node at point"))
                  (goto-char (treesit-node-start node))
                  (push-mark (treesit-node-end node) nil t))))

     (init-dwim-make-action
      :title "Treesit mark parent node"
      :description "Select the parent of the tree-sitter node at point"
      :category "Treesit"
      :priority 57
      :predicate (lambda () (fboundp 'treesit-node-parent))
      :action (lambda ()
                (let* ((node (treesit-node-at (point)))
                       (parent (and node (treesit-node-parent node))))
                  (unless parent (user-error "No parent tree-sitter node"))
                  (goto-char (treesit-node-start parent))
                  (push-mark (treesit-node-end parent) nil t))))

     (init-dwim-make-action
      :title "Treesit next sibling node"
      :description "Move point to the start of the next sibling node"
      :category "Treesit"
      :priority 52
      :predicate (lambda ()
                   (and (fboundp 'treesit-node-next-sibling)
                        (fboundp 'treesit-node-at)))
      :action (lambda ()
                (when-let* ((node (treesit-node-at (point)))
                            (sib (treesit-node-next-sibling node)))
                  (goto-char (treesit-node-start sib)))))

     (init-dwim-make-action
      :title "Treesit print syntax tree"
      :description "Display the full tree-sitter parse tree in the minibuffer"
      :category "Treesit"
      :priority 50
      :predicate (lambda ()
                   (and (fboundp 'treesit-parser-list)
                        (treesit-parser-list)))
      :action (lambda ()
                (let* ((parser (car (treesit-parser-list)))
                       (root (treesit-parser-root-node parser)))
                  (with-current-buffer
                      (get-buffer-create "*treesit-tree*")
                    (let ((inhibit-read-only t))
                      (erase-buffer)
                      (insert (treesit-node-string root))
                      (special-mode))
                    (pop-to-buffer (current-buffer))))))
     
     (init-dwim-make-action
      :title "Treesit list parsers"
      :description "Show active tree-sitter parsers for this buffer"
      :category "Treesit"
      :priority 54
      :predicate (lambda () (fboundp 'treesit-parser-list))
      :action (lambda ()
                (message "%s" (mapconcat #'prin1-to-string
                                         (treesit-parser-list)
                                         ", ")))))))

(defun init-dwim-treesit-extra-provider ()
  "Additional structural actions for buffers that have a tree-sitter parser."
  (when (and (fboundp 'treesit-available-p)
             (treesit-available-p)
             (treesit-parser-list))
    (list
     (init-dwim-make-action
      :title "Treesit copy node text"
      :description "Copy the source text of the named node at point"
      :category "Treesit"
      :priority 59
      :action (lambda ()
                (let ((node (or (init-dwim--treesit-named-node-at-point)
                                (user-error "No tree-sitter node at point"))))
                  (kill-new (treesit-node-text node t))
                  (message "Copied %s node" (treesit-node-type node)))))

     (init-dwim-make-action
      :title "Treesit kill node at point"
      :description "Cut the named node at point, as one syntactic unit"
      :category "Treesit"
      :priority 56
      :action (lambda ()
                (let ((node (or (init-dwim--treesit-named-node-at-point)
                                (user-error "No tree-sitter node at point"))))
                  (kill-region (treesit-node-start node) (treesit-node-end node)))))

     (init-dwim-make-action
      :title "Treesit go to enclosing node start"
      :description "Move to the start of the nearest enclosing syntactic construct"
      :category "Treesit"
      :priority 55
      :action (lambda ()
                (let ((node (init-dwim--treesit-named-node-at-point))
                      (target nil))
                  (while (and node (not target))
                    (setq node (treesit-node-parent node))
                    (when (and node (< (treesit-node-start node) (point)))
                      (setq target node)))
                  (if target
                      (goto-char (treesit-node-start target))
                    (user-error "No enclosing node")))))

     (init-dwim-make-action
      :title "Treesit go to enclosing function start"
      :description "Move to the beginning of the function around point"
      :category "Treesit"
      :priority 53
      :action (lambda () (beginning-of-defun)))

     (init-dwim-make-action
      :title "Treesit transpose with next sibling"
      :description "Swap the node at point with the sibling that follows it"
      :category "Treesit"
      :priority 51
      :action (lambda ()
                (let* ((node (or (init-dwim--treesit-named-node-at-point)
                                 (user-error "No tree-sitter node at point")))
                       (next (or (treesit-node-next-sibling node t)
                                 (user-error "No next sibling"))))
                  (init-dwim--swap-spans (treesit-node-start node) (treesit-node-end node)
                                         (treesit-node-start next) (treesit-node-end next))))))))

;;; ── Transient ────────────────────────────────────────────────────────────

(defun init-dwim-transient-provider ()
  "Return actions for Transient sessions."
  (when (featurep 'transient)
    (list
     (init-dwim-make-action
      :title "Transient resume"
      :description "Resume the most recent transient, when available"
      :category "Transient"
      :priority 42
      :predicate (lambda () (fboundp 'transient-resume))
      :action #'transient-resume)
     (init-dwim-make-action
      :title "Transient quit one"
      :description "Quit the active transient popup"
      :category "Transient"
      :priority 41
      :predicate (lambda () (fboundp 'transient-quit-one))
      :action #'transient-quit-one)
     (init-dwim-make-action
      :title "Transient history next"
      :description "Cycle to the next transient history element"
      :category "Transient"
      :priority 40
      :predicate (lambda () (fboundp 'transient-history-next))
      :action #'transient-history-next)
     (init-dwim-make-action
      :title "Transient history previous"
      :description "Cycle to the previous transient history element"
      :category "Transient"
      :priority 40
      :predicate (lambda () (fboundp 'transient-history-prev))
      :action #'transient-history-prev))))

;;; ── File templates ───────────────────────────────────────────────────────

(defun init-dwim-file-template-provider ()
  "Return small file/template insertion actions."
  (list
   (init-dwim-make-action
    :title "Insert shebang"
    :description "Insert a shebang line chosen from common interpreters"
    :category "Template"
    :priority 48
    :action (lambda ()
              (goto-char (point-min))
              (insert (completing-read "Shebang: "
                                       '("#!/usr/bin/env bash"
                                         "#!/usr/bin/env python3"
                                         "#!/usr/bin/env node"
                                         "#!/usr/bin/env ruby")
                                       nil t)
                      "\n")))

   (init-dwim-make-action
    :title "Insert license header"
    :description "Insert a compact SPDX license header"
    :category "Template"
    :priority 44
    :action (lambda ()
              (insert (format "%s SPDX-License-Identifier: %s\n"
                              (or comment-start "#")
                              (completing-read "License: "
                                               '("MIT" "Apache-2.0" "GPL-3.0-or-later" "BSD-3-Clause")
                                               nil t "MIT")))))

   (init-dwim-make-action
    :title "Insert Emacs Lisp file header"
    :description "Insert a conventional Emacs Lisp file header"
    :category "Template"
    :priority 46
    :predicate (lambda () (derived-mode-p 'emacs-lisp-mode 'lisp-interaction-mode))
    :action (lambda ()
              (let ((name (or (file-name-nondirectory (or (buffer-file-name) ""))
                              "file.el")))
                (goto-char (point-min))
                (insert (format ";;; %s --- Summary -*- lexical-binding: t; -*-\n\n;;; Commentary:\n\n;;; Code:\n\n" name)))))

   (init-dwim-make-action
    :title "Insert Python script template"
    :description "Insert a small Python main-function template"
    :category "Template"
    :priority 46
    :predicate #'init-dwim--python-mode-p
    :action (lambda ()
              (insert "#!/usr/bin/env python3\n\n\ndef main() -> None:\n    pass\n\n\nif __name__ == \"__main__\":\n    main()\n")))

   (init-dwim-make-action
    :title "Insert README skeleton"
    :description "Insert a concise README.md structure"
    :category "Template"
    :priority 43
    :action (lambda ()
              (insert "# Project name\n\n## Overview\n\n## Installation\n\n## Usage\n\n## Development\n\n## License\n")))

   (init-dwim-make-action
    :title "Insert Rust module template"
    :description "Insert a skeleton Rust module file header"
    :category "Template"
    :priority 55
    :predicate (lambda () (init-dwim--rust-mode-p))
    :action (lambda ()
              (goto-char (point-min))
              (insert "// Module: \n\nuse std::fmt;\n\n")))

   (init-dwim-make-action
    :title "Insert Go package template"
    :description "Insert a Go package declaration with import block"
    :category "Template"
    :priority 55
    :predicate (lambda () (init-dwim--go-mode-p))
    :action (lambda ()
              (goto-char (point-min))
              (insert "package main\n\nimport (\n\t\"fmt\"\n)\n\nfunc main() {\n\tfmt.Println(\"hello\")\n}\n")))

   (init-dwim-make-action
    :title "Insert TypeScript interface template"
    :description "Insert an empty TypeScript interface at point"
    :category "Template"
    :priority 55
    :predicate (lambda () (init-dwim--typescript-mode-p))
    :action (lambda ()
              (let ((name (read-string "Interface name: " "MyInterface")))
                (insert (format "interface %s {\n  \n}\n" name)))))

   (init-dwim-make-action
    :title "Insert shell script template"
    :description "Insert a minimal bash script header"
    :category "Template"
    :priority 55
    :predicate (lambda () (init-dwim--sh-mode-p))
    :action (lambda ()
              (goto-char (point-min))
              (insert "#!/usr/bin/env bash\nset -euo pipefail\n\nmain() {\n  \n}\n\nmain \"$@\"\n")))

   (init-dwim-make-action
    :title "Insert Dockerfile template"
    :description "Insert a minimal multi-stage Dockerfile skeleton"
    :category "Template"
    :priority 55
    :predicate (lambda ()
                 (or (derived-mode-p 'dockerfile-mode)
                     (and (buffer-file-name)
                          (string-match-p "Dockerfile" (buffer-file-name)))))
    :action (lambda ()
              (goto-char (point-min))
              (insert "FROM debian:stable-slim AS build\nWORKDIR /app\nCOPY . .\n\nFROM debian:stable-slim\nWORKDIR /app\nCOPY --from=build /app/out ./\nCMD [\"./out\"]\n")))
   
   (init-dwim-make-action
    :title "Insert .gitignore template"
    :description "Insert a small language-aware .gitignore template"
    :category "Template"
    :priority 42
    :action (lambda ()
              (insert (pcase major-mode
                        ((or 'python-mode 'python-ts-mode)
                         "__pycache__/\n*.py[cod]\n.venv/\n.env\n.pytest_cache/\n.mypy_cache/\n")
                        ((or 'js-mode 'js-ts-mode 'typescript-mode 'typescript-ts-mode)
                         "node_modules/\ndist/\nbuild/\n.env\n*.log\n")
                        (_
                         ".DS_Store\n.env\n*.log\n/tmp/\n")))))))

;;; ── Security and file safety ─────────────────────────────────────────────

(defun init-dwim-security-provider ()
  "Return small security-oriented buffer and file actions."
  (let ((file (buffer-file-name)))
    (list
     (init-dwim-make-action
      :title "Show current file permissions"
      :description "Display the current file's permission bits"
      :category "Security"
      :priority 38
      :predicate (lambda () file)
      :action (lambda ()
                (let ((modes (file-modes file 'symbolic)))
                  (message "%s: %s" (file-name-nondirectory file) modes))))

     (init-dwim-make-action
      :title "Make current file read-only"
      :description "Remove write bits from the current file"
      :category "Security"
      :priority 36
      :predicate (lambda () file)
      :action (lambda ()
                (set-file-modes file #o444)
                (revert-buffer t t)
                (message "Made read-only: %s" file)))

     (init-dwim-make-action
      :title "Encrypt current file with epa"
      :description "Encrypt the current file using EasyPG"
      :category "Security"
      :priority 34
      :predicate (lambda () (and file (fboundp 'epa-encrypt-file)))
      :action (lambda ()
                (call-interactively #'epa-encrypt-file)))

     (init-dwim-make-action
      :title "Decrypt current file with epa"
      :description "Decrypt the current file using EasyPG"
      :category "Security"
      :priority 34
      :predicate (lambda () (and file (fboundp 'epa-decrypt-file)))
      :action (lambda ()
                (call-interactively #'epa-decrypt-file)))

     (init-dwim-make-action
      :title "Generate random password"
      :description "Generate a random 20-character password and copy to kill ring"
      :category "Security"
      :priority 42
      :action (lambda ()
                (let* ((chars "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()")
                       (len (length chars))
                       (pw (apply #'string
                                  (cl-loop repeat 20
                                           collect (aref chars (random len))))))
                  (kill-new pw)
                  (message "Password copied (not shown)"))))

     (init-dwim-make-action
      :title "Verify file checksum"
      :description "Compare the current file's SHA-256 against an expected value"
      :category "Security"
      :priority 40
      :predicate (lambda () (buffer-file-name))
      :action (lambda ()
                (let* ((file (buffer-file-name))
                       (expected (read-string "Expected SHA-256: "))
                       (actual (with-temp-buffer
                                 (insert-file-contents-literally file)
                                 (secure-hash 'sha256 (current-buffer)))))
                  (if (string= (downcase expected) (downcase actual))
                      (message "✓ Checksum matches")
                    (user-error "✗ Checksum mismatch! Got: %s" actual)))))

     (init-dwim-make-action
      :title "Lookup in auth-source"
      :description "Query ~/.authinfo for credentials for a given host"
      :category "Security"
      :priority 38
      :predicate (lambda () (fboundp 'auth-source-search))
      :action (lambda ()
                (let* ((host (read-string "Host: "))
                       (results (auth-source-search :host host :max 1))
                       (entry (car results)))
                  (if entry
                      (let ((user (plist-get entry :user))
                            (secret (let ((s (plist-get entry :secret)))
                                      (if (functionp s) (funcall s) s))))
                        (kill-new secret)
                        (message "Auth-source: user=%s, password copied" user))
                    (message "No auth-source entry for %s" host)))))
     
     (init-dwim-make-action
      :title "Scan buffer for secret-looking strings"
      :description "Search for common token, key, and password patterns"
      :category "Security"
      :priority 40
      :action (lambda ()
                (occur "\\b\\(api[_-]?key\\|secret\\|token\\|password\\|passwd\\|private[_-]?key\\)\\b"))))))

;;; ── TRAMP remote files ────────────────────────────────────────────────────

(defun init-dwim-tramp-provider ()
  "Return actions for buffers visiting remote files via TRAMP."
  (when (init-dwim--tramp-buffer-p)
    (list
     (init-dwim-make-action
      :title "Open remote shell"
      :description "Open a shell on the remote host of the current buffer"
      :category "Remote"
      :priority 95
      :predicate (lambda () (fboundp 'shell))
      :action (lambda ()
                (let ((default-directory (file-remote-p default-directory)))
                  (shell (generate-new-buffer-name "*remote-shell*")))))

     (init-dwim-make-action
      :title "Copy remote path"
      :description "Copy the full TRAMP path of the current buffer to the kill ring"
      :category "Remote"
      :priority 88
      :action (lambda ()
                (let ((path (or (buffer-file-name) default-directory)))
                  (kill-new path)
                  (message "Copied: %s" path))))

     (init-dwim-make-action
      :title "Open remote directory in Dired"
      :description "Browse the remote directory of the current file"
      :category "Remote"
      :priority 85
      :action (lambda ()
                (dired (file-name-directory
                        (or (buffer-file-name) default-directory)))))

     (init-dwim-make-action
      :title "Disconnect TRAMP"
      :description "Clean up all TRAMP connections"
      :category "Remote"
      :priority 70
      :predicate (lambda () (fboundp 'tramp-cleanup-all-connections))
      :action (lambda ()
                (tramp-cleanup-all-connections)
                (message "TRAMP connections cleaned up")))

     (init-dwim-make-action
      :title "Download file locally"
      :description "Copy the remote file to a local path"
      :category "Remote"
      :priority 65
      :predicate (lambda () (buffer-file-name))
      :action (lambda ()
                (let* ((remote (buffer-file-name))
                       (local (read-file-name "Save local copy to: "
                                              "~/" nil nil
                                              (file-name-nondirectory remote))))
                  (copy-file remote local t)
                  (message "Downloaded to %s" local))))

     (init-dwim-make-action
      :title "View TRAMP connection log"
      :description "Open the TRAMP debug buffer"
      :category "Remote"
      :priority 55
      :predicate (lambda () (get-buffer "*debug tramp/scp*"))
      :action (lambda ()
                (switch-to-buffer-other-window
                 (or (get-buffer "*debug tramp/scp*")
                     (get-buffer "*debug tramp/ssh*")
                     (user-error "No TRAMP debug buffer found")))))

     (init-dwim-make-action
      :title "Open another file on same host"
      :description "Find a file on the same remote host"
      :category "Remote"
      :priority 50
      :predicate (lambda () (fboundp 'find-file))
      :action (lambda ()
                (let* ((remote (file-remote-p default-directory))
                       (path (read-file-name "Remote file: " remote)))
                  (find-file path)))))))

;;; ── Clojure / CIDER ──────────────────────────────────────────────────────

(defun init-dwim-clojure-provider ()
  "Return actions for Clojure buffers via CIDER."
  (when (init-dwim--clojure-mode-p)
    (list
     (init-dwim-make-action
      :title "CIDER jack-in"
      :description "Start a Clojure REPL connected to this project"
      :category "Clojure"
      :priority 100
      :predicate (lambda () (fboundp 'cider-jack-in))
      :action (lambda () (cider-jack-in nil)))

     (init-dwim-make-action
      :title "CIDER jack-in ClojureScript"
      :description "Start a ClojureScript REPL"
      :category "Clojure"
      :priority 98
      :predicate (lambda () (fboundp 'cider-jack-in-cljs))
      :action (lambda () (cider-jack-in-cljs nil)))

     (init-dwim-make-action
      :title "Eval buffer"
      :description "Evaluate the entire Clojure buffer"
      :category "Clojure"
      :priority 85
      :predicate (lambda () (fboundp 'cider-eval-buffer))
      :action (lambda () (cider-eval-buffer)))

     (init-dwim-make-action
      :title "Eval defun at point"
      :description "Evaluate the top-level form at point"
      :category "Clojure"
      :priority 90
      :predicate (lambda () (fboundp 'cider-eval-defun-at-point))
      :action (lambda () (cider-eval-defun-at-point nil)))

     (init-dwim-make-action
      :title "Eval last sexp"
      :description "Evaluate the expression before point"
      :category "Clojure"
      :priority 88
      :predicate (lambda () (fboundp 'cider-eval-last-sexp))
      :action (lambda () (cider-eval-last-sexp nil)))

     (init-dwim-make-action
      :title "Load namespace"
      :description "Load the current namespace into the REPL"
      :category "Clojure"
      :priority 82
      :predicate (lambda () (fboundp 'cider-load-buffer))
      :action (lambda () (cider-load-buffer)))

     (init-dwim-make-action
      :title "Run tests in namespace"
      :description "Run all tests in the current namespace"
      :category "Clojure"
      :priority 80
      :predicate (lambda () (fboundp 'cider-test-run-ns-tests))
      :action (lambda () (cider-test-run-ns-tests nil)))

     (init-dwim-make-action
      :title "Run all project tests"
      :description "Run the full project test suite via CIDER"
      :category "Clojure"
      :priority 78
      :predicate (lambda () (fboundp 'cider-test-run-project-tests))
      :action (lambda () (cider-test-run-project-tests nil)))

     (init-dwim-make-action
      :title "Inspect last result"
      :description "Open the CIDER inspector on the last REPL result"
      :category "Clojure"
      :priority 70
      :predicate (lambda () (fboundp 'cider-inspect-last-result))
      :action (lambda () (cider-inspect-last-result)))

     (init-dwim-make-action
      :title "CIDER connect"
      :description "Connect to an already-running nREPL server"
      :category "Clojure"
      :priority 96
      :predicate (lambda () (fboundp 'cider-connect-clj))
      :action (lambda () (call-interactively #'cider-connect-clj)))

     (init-dwim-make-action
      :title "Eval region"
      :description "Evaluate the active region in the CIDER REPL"
      :category "Clojure"
      :priority 87
      :predicate (lambda ()
                   (and (fboundp 'cider-eval-region)
                        (use-region-p)))
      :action (lambda ()
                (cider-eval-region (region-beginning) (region-end))))

     (init-dwim-make-action
      :title "Jump to test namespace"
      :description "Switch to the test file for the current namespace"
      :category "Clojure"
      :priority 76
      :predicate (lambda () (fboundp 'cider-test-jump))
      :action (lambda () (cider-test-jump)))

     (init-dwim-make-action
      :title "Format buffer (cljfmt)"
      :description "Format the current Clojure buffer via CIDER or cljfmt"
      :category "Clojure"
      :priority 74
      :predicate (lambda ()
                   (or (fboundp 'cider-format-buffer)
                       (fboundp 'apheleia-format-buffer)))
      :action (lambda ()
                (cond
                 ((fboundp 'cider-format-buffer) (cider-format-buffer))
                 ((fboundp 'apheleia-format-buffer) (apheleia-format-buffer)))))
     
     (init-dwim-make-action
      :title "Interrupt evaluation"
      :description "Interrupt the currently running Clojure evaluation"
      :category "Clojure"
      :priority 60
      :predicate (lambda () (fboundp 'cider-interrupt))
      :action (lambda () (cider-interrupt))))))

;;; ── Common Lisp / SLY ────────────────────────────────────────────────────
;;
;; Layout of this section:
;;
;;   1. Customization
;;   2. Helpers (contexts, connection, eval, projects/ASDF, tests, editing)
;;   3. Action builders, one per theme (`init-dwim-cl--*-actions')
;;   4. `init-dwim-common-lisp-provider', which stitches the builders together
;;      depending on the kind of buffer (Lisp source, SLY REPL, SLY debugger,
;;      inspector, xref buffer, trace dialog).
;;
;; Almost every SLY-backed action is declared through `init-dwim-cl--cmd',
;; which hides it when the command is not defined or when its requirements
;; (live connection, active region, symbol at point...) are not met.

;;;; 1. Customization

(defgroup init-dwim-cl nil
  "Common Lisp actions for `init-dwim'."
  :group 'lisp)

(defcustom init-dwim-cl-lisp-candidates
  '("sbcl" "ccl" "ccl64" "ecl" "abcl" "clasp" "cmucl" "clisp" "mkcl" "alisp")
  "Lisp executables offered when choosing an implementation."
  :type '(repeat string))

(defcustom init-dwim-cl-output-buffer "*CL Output*"
  "Buffer used to display multi-line evaluation results."
  :type 'string)

(defcustom init-dwim-cl-optimize-presets
  '(("balanced" . "(declaim (optimize (speed 1) (safety 1) (debug 1)))")
    ("fast"     . "(declaim (optimize (speed 3) (safety 1) (debug 0)))")
    ("safe"     . "(declaim (optimize (speed 1) (safety 3) (debug 2)))")
    ("debug"    . "(declaim (optimize (speed 0) (safety 3) (debug 3)))"))
  "Presets offered by the \"Insert declaim optimize\" action."
  :type '(alist :key-type string :value-type string))

(defcustom init-dwim-cl-templates
  '(("defun"             . "(defun @@ ()\n  \"Document me.\"\n  nil)")
    ("defmacro"          . "(defmacro @@ (&body body)\n  \"Document me.\"\n  `(progn ,@body))")
    ("defgeneric"        . "(defgeneric @@ (object)\n  (:documentation \"Document me.\"))")
    ("defmethod"         . "(defmethod @@ ((object t))\n  nil)")
    ("defclass"          . "(defclass @@ ()\n  ((slot :initarg :slot\n         :accessor slot\n         :initform nil\n         :documentation \"\"))\n  (:documentation \"Document me.\"))")
    ("defstruct"         . "(defstruct (@@ (:copier nil))\n  (slot nil :type t))")
    ("define-condition"  . "(define-condition @@ (error)\n  ((message :initarg :message :reader message))\n  (:report (lambda (c s) (format s \"~A\" (message c)))))")
    ("print-object"      . "(defmethod print-object ((object @@) stream)\n  (print-unreadable-object (object stream :type t)\n    (format stream \"~S\" nil)))")
    ("defvar"            . "(defvar *@@* nil\n  \"Document me.\")")
    ("defparameter"      . "(defparameter *@@* nil\n  \"Document me.\")")
    ("defconstant"       . "(defconstant +@@+ nil\n  \"Document me.\")")
    ("deftype"           . "(deftype @@ ()\n  \"Document me.\"\n  't)")
    ("declaim inline"    . "(declaim (inline @@))")
    ("declaim ftype"     . "(declaim (ftype (function (t) t) @@))")
    ("eval-when"         . "(eval-when (:compile-toplevel :load-toplevel :execute)\n  @@)")
    ("handler-case"      . "(handler-case @@\n  (error (e)\n    (declare (ignorable e))\n    nil))")
    ("restart-case"      . "(restart-case @@\n  (use-value (v)\n    v))")
    ("with-open-file"    . "(with-open-file (stream @@ :direction :input)\n  (read-line stream nil))")
    ("loop"              . "(loop for @@ in list\n      collect nil)")
    ("destructuring-bind" . "(destructuring-bind (a b) @@\n  (list a b))")
    ("multiple-value-bind" . "(multiple-value-bind (a b) @@\n    (values)\n  (list a b))")
    ("labels"            . "(labels ((@@ ()\n           nil))\n  nil)")
    ("unwind-protect"    . "(unwind-protect\n     @@\n  (progn))")
    ("reader conditional" . "#+sbcl @@\n#-sbcl nil"))
  "Alist of (NAME . TEMPLATE) offered by \"Insert Lisp template\".
The first `@@' in TEMPLATE marks where point ends up."
  :type '(alist :key-type string :value-type string))

(defconst init-dwim-cl--wrappers
  '(("progn"          "(progn "          ")")
    ("let"            "(let () "         ")")
    ("let*"           "(let* () "        ")")
    ("when"           "(when t "         ")")
    ("unless"         "(unless nil "     ")")
    ("ignore-errors"  "(ignore-errors "  ")")
    ("time"           "(time "           ")")
    ("prog1"          "(prog1 "          ")")
    ("lambda"         "(lambda () "      ")")
    ("handler-case"   "(handler-case "   "\n  (error (e) (declare (ignorable e)) nil))")
    ("unwind-protect" "(unwind-protect " "\n  (progn))"))
  "Wrappers offered by \"Wrap form in...\": (NAME PREFIX SUFFIX).")

(defconst init-dwim-cl--test-framework-regexps
  '((fiveam     . "fiveam\\|\\b5am\\b")
    (parachute  . "parachute")
    (rove       . "\\brove\\b")
    (fiasco     . "fiasco")
    (lisp-unit2 . "lisp-unit2"))
  "Alist mapping test framework symbols to regexps that reveal their use.")

(defconst init-dwim-cl--test-def-regexp
  "^(\\(?:[[:alnum:]_.-]+:+\\)?\\(?:def-?test\\*?\\|test\\|define-test\\)[ \t\n]+(?\\([^ \t\n()]+\\)"
  "Match the start of a test definition; group 1 is the test name.")

(defconst init-dwim-cl--tests-system-templates
  '(("fiveam"    . "(asdf:defsystem #:@NAME@/tests\n  :description \"Tests for @NAME@\"\n  :depends-on (#:@NAME@ #:fiveam)\n  :pathname \"t/\"\n  :serial t\n  :components ((:file \"package\")\n               (:file \"tests\"))\n  :perform (asdf:test-op (op c)\n             (uiop:symbol-call :fiveam '#:run!\n                               (uiop:find-symbol* '#:@NAME@-suite :@NAME@/tests))))\n")
    ("rove"      . "(asdf:defsystem #:@NAME@/tests\n  :description \"Tests for @NAME@\"\n  :depends-on (#:@NAME@ #:rove)\n  :pathname \"t/\"\n  :serial t\n  :components ((:file \"package\")\n               (:file \"tests\"))\n  :perform (asdf:test-op (op c)\n             (uiop:symbol-call :rove '#:run c)))\n")
    ("parachute" . "(asdf:defsystem #:@NAME@/tests\n  :description \"Tests for @NAME@\"\n  :depends-on (#:@NAME@ #:parachute)\n  :pathname \"t/\"\n  :serial t\n  :components ((:file \"package\")\n               (:file \"tests\"))\n  :perform (asdf:test-op (op c)\n             (uiop:symbol-call :parachute '#:test :@NAME@/tests)))\n"))
  "Scaffolds for a test system, keyed by framework.  @NAME@ is substituted.")

(defconst init-dwim-cl--load-quicklisp-form
  "(unless (find-package :ql) (let ((s (merge-pathnames \"quicklisp/setup.lisp\" (user-homedir-pathname)))) (when (probe-file s) (load s))))"
  "Lisp form that loads Quicklisp's setup file when it is not loaded yet.")

;;;; 2. Helpers

;; Declared special so `let' binds them dynamically even before SLY is loaded.
(defvar inferior-lisp-program)
(defvar sly-default-lisp)

;;;;; Contexts

(defun init-dwim-cl--lisp-p ()
  "Return non-nil in a Lisp source buffer."
  (derived-mode-p 'lisp-mode))

(defun init-dwim-cl--repl-p ()
  "Return non-nil in a SLY REPL buffer."
  (derived-mode-p 'sly-mrepl-mode))

(defun init-dwim-cl--debugger-p ()
  "Return non-nil in a SLY debugger buffer."
  (derived-mode-p 'sly-db-mode))

(defun init-dwim-cl--inspector-p ()
  "Return non-nil in a SLY inspector buffer."
  (derived-mode-p 'sly-inspector-mode))

(defun init-dwim-cl--xref-p ()
  "Return non-nil in a SLY xref buffer."
  (derived-mode-p 'sly-xref-mode))

(defun init-dwim-cl--trace-p ()
  "Return non-nil in a SLY trace dialog buffer."
  (derived-mode-p 'sly-trace-dialog-mode))

(defun init-dwim-cl--any-context-p ()
  "Return non-nil in any buffer the Common Lisp provider cares about."
  (or (init-dwim--common-lisp-mode-p)
      (init-dwim-cl--lisp-p)
      (init-dwim-cl--repl-p)
      (init-dwim-cl--debugger-p)
      (init-dwim-cl--inspector-p)
      (init-dwim-cl--xref-p)
      (init-dwim-cl--trace-p)))

(defun init-dwim-cl--asd-buffer-p ()
  "Return non-nil when visiting an ASDF system definition file."
  (and (buffer-file-name)
       (string-match-p "\\.asd\\'" (buffer-file-name))))

;;;;; Connection

(defun init-dwim-cl--connected-p ()
  "Return non-nil when SLY has a live connection."
  (and (fboundp 'sly-connected-p)
       (ignore-errors (sly-connected-p))))

(defun init-dwim-cl--multiple-connections-p ()
  "Return non-nil when more than one SLY connection is open."
  (and (boundp 'sly-net-processes)
       (cdr sly-net-processes)))

(defun init-dwim-cl--require-connection ()
  "Signal a `user-error' unless SLY is connected."
  (unless (init-dwim-cl--connected-p)
    (user-error "No Lisp connection: use the \"Start SLY\" action first")))

;;;;; Action constructors

(defun init-dwim-cl--first-bound (commands)
  "Return the first fbound symbol among COMMANDS (a symbol or a list)."
  (cl-find-if #'fboundp (ensure-list commands)))

(defun init-dwim-cl--needs-p (needs)
  "Return non-nil when every requirement in NEEDS holds.
Known requirements: `connection', `disconnected', `multi-connection',
`region', `symbol', `file', `project'."
  (cl-every
   (lambda (need)
     (pcase need
       ('connection (init-dwim-cl--connected-p))
       ('disconnected (not (init-dwim-cl--connected-p)))
       ('multi-connection (init-dwim-cl--multiple-connections-p))
       ('region (use-region-p))
       ('symbol (init-dwim--symbol-string))
       ('file (buffer-file-name))
       ('project (init-dwim-cl--project-systems))
       (_ t)))
   (ensure-list needs)))

(cl-defun init-dwim-cl--make (title description priority fn
                                    &key (needs 'connection) predicate available
                                    (category "CommonLisp") (confidence 'high))
  "Build an action running the thunk FN.
NEEDS lists requirements (see `init-dwim-cl--needs-p'); AVAILABLE is a thunk
telling whether the backing feature exists; PREDICATE is an extra check."
  (init-dwim-make-action
   :title title
   :description description
   :category category
   :priority priority
   :confidence confidence
   :predicate (lambda ()
                (and (or (null available) (funcall available))
                     (init-dwim-cl--needs-p needs)
                     (or (null predicate) (funcall predicate))))
   :action (lambda ()
             (when (memq 'connection (ensure-list needs))
               (init-dwim-cl--require-connection))
             (funcall fn))))

(defun init-dwim-cl--cmd (command title description priority &rest keys)
  "Build an action that calls COMMAND interactively.
COMMAND is a symbol or a list of alternative symbols (the first fbound one is
used).  KEYS are passed to `init-dwim-cl--make'."
  (apply #'init-dwim-cl--make title description priority
         (lambda ()
           (let ((cmd (init-dwim-cl--first-bound command)))
             (unless cmd
               (user-error "%s is unavailable (is the SLY contrib loaded?)" title))
             (call-interactively cmd)))
         :available (lambda () (init-dwim-cl--first-bound command))
         keys))

;;;;; Buffer text

(defun init-dwim-cl--bounds (kind)
  "Return (BEG . END) for KIND: `region', `defun', `last', `sexp' or `dwim'."
  (pcase kind
    ('region (when (use-region-p)
               (cons (region-beginning) (region-end))))
    ('defun (save-excursion
              (end-of-defun)
              (let ((end (point)))
                (beginning-of-defun)
                (cons (point) end))))
    ('last (save-excursion
             (let ((end (point)))
               (backward-sexp)
               (cons (point) end))))
    ('sexp (bounds-of-thing-at-point 'sexp))
    ('dwim (or (init-dwim-cl--bounds 'region)
               (and (not (bobp))
                    (memq (char-syntax (char-before)) '(?\) ?\" ?w ?_))
                    (ignore-errors (init-dwim-cl--bounds 'last)))
               (init-dwim-cl--bounds 'sexp)
               (init-dwim-cl--bounds 'defun)))))

(defun init-dwim-cl--form (kind)
  "Return (STRING BEG END) for the form of KIND, or signal a `user-error'."
  (let ((b (init-dwim-cl--bounds kind)))
    (unless b (user-error "No %s at point" kind))
    (list (buffer-substring-no-properties (car b) (cdr b)) (car b) (cdr b))))

(defun init-dwim-cl--lisp-string (string)
  "Return STRING as a Lisp string literal."
  (let ((print-escape-newlines nil)
        (print-escape-nonascii nil)
        (print-escape-control-characters nil)
        (print-length nil)
        (print-level nil))
    (prin1-to-string (substring-no-properties string))))

(defun init-dwim-cl--unquote (string)
  "If STRING is a printed Lisp string, return its contents; else STRING."
  (if (string-prefix-p "\"" string)
      (condition-case nil
          (car (read-from-string string))
        (error string))
    string))

(defun init-dwim-cl--comment-lines (value)
  "Format VALUE as a result comment."
  (concat ";; => " (replace-regexp-in-string "\n" "\n;;    " value)))

(defun init-dwim-cl--buffer-package ()
  "Return the Lisp package governing point, or nil."
  (or (and (fboundp 'sly-current-package)
           (ignore-errors (sly-current-package)))
      (save-excursion
        (save-restriction
          (widen)
          (end-of-line)
          (when (re-search-backward
                 "^[ \t]*(in-package[ \t\n]+\\(?:#?:\\|'\\|\"\\)?\\([^ \t\n()\"]+\\)"
                 nil t)
            (match-string-no-properties 1))))))

(defun init-dwim-cl--buffer-defpackage ()
  "Return the name of the first package defined in the buffer, or nil."
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-min))
      (let ((case-fold-search t))
        (when (re-search-forward
               "(\\(?:defpackage\\|uiop:define-package\\|define-package\\)[ \t\n]+\\(?:#?:\\|\"\\)?\\([^ \t\n()\"]+\\)"
               nil t)
          (match-string-no-properties 1))))))

(defun init-dwim-cl--defun-name ()
  "Return the name of the definition around point, or nil."
  (save-excursion
    (end-of-line)
    (beginning-of-defun)
    (when (looking-at
           "(\\(?:[[:alnum:]_.-]+:+\\)?def[^ \t\n]*[ \t\n]+(?\\(?:setf[ \t\n]+\\)?\\([^ \t\n()]+\\)")
      (match-string-no-properties 1))))

(defun init-dwim-cl--insert-template (template)
  "Insert TEMPLATE at point, indent it and leave point at its first `@@'.
The marker is swapped for a placeholder symbol while indenting so that the
indentation matches what the finished code will look like."
  (let* ((placeholder "init-dwim-cl-point")
         (idx (string-match "@@" template))
         (text (if idx
                   (concat (substring template 0 idx) placeholder
                           (substring template (+ idx 2)))
                 template))
         (start (point-marker))
         (end (copy-marker (point) t)))
    (insert text)
    (indent-region start end)
    (goto-char start)
    (if (and idx (search-forward placeholder end t))
        (delete-region (match-beginning 0) (match-end 0))
      (goto-char end))
    (set-marker start nil)
    (set-marker end nil)))

;;;;; Evaluation in the Lisp image

(defun init-dwim-cl--eval-then (string callback &optional package)
  "Evaluate STRING in Lisp asynchronously and call CALLBACK with (OUTPUT VALUE).
Both arguments are strings.  PACKAGE defaults to the buffer's package."
  (init-dwim-cl--require-connection)
  (sly-eval-async `(slynk:eval-and-grab-output ,string)
                  (lambda (result)
                    (funcall callback
                             (or (nth 0 result) "")
                             (or (nth 1 result) "")))
                  package))

(defun init-dwim-cl--eval-sync (string)
  "Evaluate STRING in Lisp synchronously and return (OUTPUT VALUE)."
  (init-dwim-cl--require-connection)
  (sly-eval `(slynk:eval-and-grab-output ,string)))

(defun init-dwim-cl--eval-list (string)
  "Evaluate STRING, which must yield a list of strings, and return that list."
  (let* ((value (cadr (init-dwim-cl--eval-sync string)))
         (object (condition-case nil
                     (car (read-from-string value))
                   (error nil))))
    (and (listp object) object)))

(defun init-dwim-cl--repl-eval (string)
  "Evaluate STRING in Lisp with output streaming to the REPL."
  (init-dwim-cl--require-connection)
  (sly-interactive-eval string))

(defun init-dwim-cl--show-result (title output value)
  "Show OUTPUT and VALUE of evaluating TITLE, in the echo area or a buffer."
  (if (and (string-empty-p output)
           (not (string-match-p "\n" value))
           (< (length value) 160))
      (message "%s => %s" title (if (string-empty-p value) "(no values)" value))
    (let ((buf (get-buffer-create init-dwim-cl-output-buffer)))
      (with-current-buffer buf
        (unless (derived-mode-p 'special-mode) (special-mode))
        (let ((inhibit-read-only t))
          (erase-buffer)
          (insert ";; " title "\n")
          (unless (string-empty-p output)
            (insert output (if (string-suffix-p "\n" output) "" "\n")))
          (insert (if (string-empty-p value)
                      ";; => (no values)"
                    (init-dwim-cl--comment-lines value))
                  "\n")
          (goto-char (point-min))))
      (display-buffer buf))))

(cl-defun init-dwim-cl--eval-display (title string &key (capture t) callback)
  "Evaluate STRING in Lisp and display the result under TITLE.
When CAPTURE is non-nil, trace and error output are captured too.  When
CALLBACK is given it receives (OUTPUT VALUE) instead of displaying them."
  (init-dwim-cl--eval-then
   (if capture
       (format "(let ((*trace-output* *standard-output*) (*error-output* *standard-output*)) (progn %s))" string)
     (format "(progn %s)" string))
   (lambda (output value)
     (if callback
         (funcall callback output value)
       (init-dwim-cl--show-result title output value)))))

(defun init-dwim-cl--ensure-asdf ()
  "Make sure ASDF is loaded in the Lisp image."
  (init-dwim-cl--eval-sync "(or (find-package :asdf) (require :asdf))"))

(defun init-dwim-cl--ensure-quicklisp ()
  "Make sure Quicklisp is loaded in the Lisp image, or signal an error."
  (init-dwim-cl--ensure-asdf)
  (init-dwim-cl--eval-sync init-dwim-cl--load-quicklisp-form)
  (unless (equal (cadr (init-dwim-cl--eval-sync "(and (find-package :ql) t)")) "T")
    (user-error "Quicklisp is not available in this Lisp image")))

;;;;; Process, REPL and debugger buffers

(defun init-dwim-cl--find-buffer (regexp)
  "Return the most recent buffer whose name matches REGEXP."
  (cl-find-if (lambda (b) (string-match-p regexp (buffer-name b)))
              (buffer-list)))

(defun init-dwim-cl--repl-buffer ()
  "Return a SLY REPL buffer, or nil."
  (or (and (fboundp 'sly-mrepl--find-buffer)
           (ignore-errors (sly-mrepl--find-buffer)))
      (cl-find-if (lambda (b)
                    (with-current-buffer b (derived-mode-p 'sly-mrepl-mode)))
                  (buffer-list))))

(defun init-dwim-cl--debugger-buffers ()
  "Return the live SLY debugger buffers."
  (cl-remove-if-not
   (lambda (b) (with-current-buffer b (derived-mode-p 'sly-db-mode)))
   (buffer-list)))

(defun init-dwim-cl--last-lisp-buffer ()
  "Return the most recent Lisp source buffer other than the current one."
  (cl-find-if (lambda (b)
                (and (not (eq b (current-buffer)))
                     (with-current-buffer b (derived-mode-p 'lisp-mode))))
              (buffer-list)))

(defun init-dwim-cl--send-to-repl (text &optional submit)
  "Insert TEXT at the SLY REPL prompt; evaluate it when SUBMIT is non-nil."
  (init-dwim-cl--require-connection)
  (let ((buf (or (init-dwim-cl--repl-buffer)
                 (progn (call-interactively #'sly-mrepl)
                        (init-dwim-cl--repl-buffer)))))
    (unless buf (user-error "No SLY REPL buffer"))
    (pop-to-buffer buf)
    (goto-char (point-max))
    (insert text)
    (when (and submit (fboundp 'sly-mrepl-return))
      (sly-mrepl-return))))

;;;;; Choosing a Lisp implementation

(defun init-dwim-cl--available-lisps ()
  "Return the Lisp implementations that can be started."
  (delete-dups
   (append
    (when (and (boundp 'sly-lisp-implementations) sly-lisp-implementations)
      (mapcar (lambda (impl) (symbol-name (car impl))) sly-lisp-implementations))
    (cl-remove-if-not #'executable-find init-dwim-cl-lisp-candidates))))

(defun init-dwim-cl--start-lisp (choice)
  "Start SLY with CHOICE, a named implementation or an executable."
  (let ((named (and (boundp 'sly-lisp-implementations)
                    (assq (intern choice) sly-lisp-implementations))))
    (if named
        (let ((sly-default-lisp (car named)))
          (call-interactively #'sly))
      (let ((inferior-lisp-program choice))
        (call-interactively #'sly)))))

;;;;; Projects, ASDF and Quicklisp

(defun init-dwim-cl--skip-directory-p (dir)
  "Return non-nil when DIR should not be searched recursively."
  (string-match-p "/\\(?:\\.git\\|\\.hg\\|node_modules\\|\\.cache\\|_build\\)\\'" dir))

(defun init-dwim-cl--project-files (regexp)
  "Return project files whose name matches REGEXP."
  (directory-files-recursively
   (init-dwim--project-root) regexp nil
   (lambda (dir) (not (init-dwim-cl--skip-directory-p dir)))))

(defun init-dwim-cl--asd-root ()
  "Return the directory with the nearest .asd file above the buffer, or nil."
  (locate-dominating-file
   default-directory
   (lambda (dir)
     (and (file-directory-p dir)
          (directory-files dir nil "\\`[^.#].*\\.asd\\'")))))

(defun init-dwim-cl--system-dir ()
  "Return the directory to use as the ASDF root of the current project."
  (or (init-dwim-cl--asd-root) (init-dwim--project-root)))

(defun init-dwim-cl--asd-files ()
  "Return the .asd files of the current project."
  (let ((root (init-dwim--project-root))
        (dom (init-dwim-cl--asd-root)))
    (delete-dups
     (mapcar #'expand-file-name
             (append (when dom (directory-files dom t "\\`[^.#].*\\.asd\\'"))
                     (file-expand-wildcards (expand-file-name "*.asd" root))
                     (file-expand-wildcards (expand-file-name "*/*.asd" root)))))))

(defun init-dwim-cl--asd-systems (file)
  "Return the names of the systems defined in the .asd FILE."
  (with-temp-buffer
    (insert-file-contents file)
    (goto-char (point-min))
    (let ((case-fold-search t)
          names)
      (while (re-search-forward
              "^[ \t]*(\\(?:asdf\\(?:/defsystem\\)?:\\)?defsystem[ \t\n]+\\(?:#?:\\|\"\\)?\\([^ \t\n\"()]+\\)"
              nil t)
        (push (downcase (match-string-no-properties 1)) names))
      (or (nreverse names) (list (file-name-base file))))))

(defvar init-dwim-cl--systems-cache nil
  "Cache of (ROOT TIME SYSTEMS) for `init-dwim-cl--project-systems'.")

(defun init-dwim-cl--project-systems ()
  "Return the ASDF system names defined in the current project (cached)."
  (let ((root (init-dwim--project-root)))
    (if (and init-dwim-cl--systems-cache
             (equal (car init-dwim-cl--systems-cache) root)
             (< (float-time (time-since (cadr init-dwim-cl--systems-cache))) 5))
        (nth 2 init-dwim-cl--systems-cache)
      (let ((systems (delete-dups
                      (apply #'append
                             (mapcar #'init-dwim-cl--asd-systems
                                     (init-dwim-cl--asd-files))))))
        (setq init-dwim-cl--systems-cache (list root (current-time) systems))
        systems))))

(defun init-dwim-cl--default-system ()
  "Return the most likely primary system of the current project."
  (let ((systems (init-dwim-cl--project-systems))
        (dirname (downcase (file-name-nondirectory
                            (directory-file-name (init-dwim--project-root))))))
    (or (car (member dirname systems))
        (cl-find-if-not (lambda (s) (string-match-p "/" s)) systems)
        (car systems))))

(defun init-dwim-cl--read-system (&optional prompt)
  "Read one of the project's systems; ask only when there is a choice."
  (let ((systems (init-dwim-cl--project-systems)))
    (cond
     ((null systems) (read-string (or prompt "System: ")))
     ((null (cdr systems)) (car systems))
     (t (completing-read (or prompt "System: ") systems nil nil nil nil
                         (init-dwim-cl--default-system))))))

(defun init-dwim-cl--read-any-system (&optional prompt)
  "Read any known system name, using the Lisp image when connected."
  (let ((candidates
         (delete-dups
          (append (init-dwim-cl--project-systems)
                  (when (init-dwim-cl--connected-p)
                    (ignore-errors
                      (init-dwim-cl--eval-list
                       "(if (find-package :ql) (funcall (intern \"LIST-LOCAL-SYSTEMS\" :ql)) nil)")))))))
    (completing-read (or prompt "System: ") candidates nil nil nil nil
                     (init-dwim-cl--default-system))))

(defun init-dwim-cl--test-systems-for (system)
  "Return the project systems that look like test systems of SYSTEM."
  (cl-remove-if-not
   (lambda (s) (and (string-prefix-p system s) (string-match-p "test" s)))
   (init-dwim-cl--project-systems)))

(defun init-dwim-cl--asdf-repl (format-string &optional system)
  "Evaluate FORMAT-STRING, with SYSTEM as its string argument, in the REPL."
  (init-dwim-cl--ensure-asdf)
  (init-dwim-cl--repl-eval
   (format format-string (init-dwim-cl--lisp-string
                          (or system (init-dwim-cl--read-system))))))

(defun init-dwim-cl--quicklisp-p ()
  "Return non-nil when a Quicklisp installation is found in the home directory."
  (file-exists-p (expand-file-name "~/quicklisp/setup.lisp")))

(defun init-dwim-cl--lisp-program ()
  "Return the Lisp executable used for batch runs, or nil."
  (let* ((cmd (or (and (boundp 'inferior-lisp-program) inferior-lisp-program) "sbcl"))
         (prog (car (split-string-and-unquote cmd))))
    (or (and prog (executable-find prog))
        (executable-find "sbcl"))))

(cl-defun init-dwim-cl--batch-command (forms &key quicklisp registry)
  "Return a shell command evaluating FORMS (strings) in a fresh Lisp image.
When QUICKLISP is non-nil Quicklisp is loaded first; REGISTRY is a directory
registered as an ASDF source tree."
  (let* ((cmd (or (and (boundp 'inferior-lisp-program) inferior-lisp-program) "sbcl"))
         (words (split-string-and-unquote cmd))
         (program (or (init-dwim-cl--lisp-program) (user-error "No Lisp executable found")))
         (name (file-name-nondirectory program))
         (extra (mapconcat #'shell-quote-argument (cdr words) " "))
         (all (append
               (list "(require :asdf)")
               (when registry
                 (list (format "(asdf:initialize-source-registry (list :source-registry (list :tree (pathname %s)) :inherit-configuration))"
                               (init-dwim-cl--lisp-string (file-name-as-directory registry)))))
               (when quicklisp (list init-dwim-cl--load-quicklisp-form))
               forms))
         (evals (mapconcat (lambda (f) (concat "--eval " (shell-quote-argument f)))
                           all " ")))
    (cond
     ((string-match-p "\\`ccl" name)
      (format "%s %s --batch %s" (shell-quote-argument program) extra evals))
     ((string-match-p "\\`ecl" name)
      (format "%s %s --norc %s --eval '(ext:quit)'" (shell-quote-argument program) extra evals))
     ((string-match-p "\\`abcl" name)
      (format "%s %s --noinform --batch %s" (shell-quote-argument program) extra evals))
     (t
      (format "%s --noinform %s --non-interactive %s"
              (shell-quote-argument program) extra evals)))))

(cl-defun init-dwim-cl--run-batch (forms title &key quicklisp)
  "Run FORMS in a fresh Lisp image from the project's ASDF root; show output."
  (let* ((default-directory (init-dwim-cl--system-dir))
         (command (init-dwim-cl--batch-command
                   forms :quicklisp quicklisp
                   :registry (init-dwim--project-root)))
         (compilation-buffer-name-function
          (lambda (_mode) (format "*CL %s*" title))))
    (compile command)))

;;;;; Tests

(defun init-dwim-cl--framework-in-buffer ()
  "Return the test framework mentioned in the current buffer, or nil."
  (let ((case-fold-search t))
    (save-excursion
      (save-restriction
        (widen)
        (cl-loop for (framework . regexp) in init-dwim-cl--test-framework-regexps
                 when (progn (goto-char (point-min))
                             (re-search-forward regexp nil t))
                 return framework)))))

(defun init-dwim-cl--test-framework ()
  "Return the test framework in use (buffer first, then the .asd files)."
  (or (init-dwim-cl--framework-in-buffer)
      (cl-some (lambda (file)
                 (with-temp-buffer
                   (insert-file-contents file)
                   (init-dwim-cl--framework-in-buffer)))
               (init-dwim-cl--asd-files))))

(defun init-dwim-cl--test-at-point ()
  "Return the name of the test definition around point, or nil."
  (save-excursion
    (end-of-line)
    (beginning-of-defun)
    (when (looking-at init-dwim-cl--test-def-regexp)
      (match-string-no-properties 1))))

(defun init-dwim-cl--buffer-tests ()
  "Return the names of all tests defined in the buffer."
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-min))
      (let (names)
        (while (re-search-forward init-dwim-cl--test-def-regexp nil t)
          (push (match-string-no-properties 1) names))
        (nreverse names)))))

(defun init-dwim-cl--buffer-suites ()
  "Return the names of the FiveAM suites defined in the buffer."
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-min))
      (let (names)
        (while (re-search-forward
                "^(\\(?:[[:alnum:]_.-]+:+\\)?def-suite\\*?[ \t\n]+\\([^ \t\n()]+\\)" nil t)
          (push (match-string-no-properties 1) names))
        (nreverse names)))))

(defun init-dwim-cl--current-suite ()
  "Return the suite selected by the governing `in-suite' form, or nil."
  (save-excursion
    (save-restriction
      (widen)
      (let ((rx "^(\\(?:[[:alnum:]_.-]+:+\\)?in-suite\\*?[ \t\n]+\\([^ \t\n()]+\\)"))
        (end-of-line)
        (or (and (re-search-backward rx nil t) (match-string-no-properties 1))
            (progn (goto-char (point-min))
                   (and (re-search-forward rx nil t)
                        (match-string-no-properties 1))))))))

(defun init-dwim-cl--qualify (name)
  "Qualify NAME with the buffer's package unless it already has a prefix."
  (let ((pkg (init-dwim-cl--buffer-package)))
    (if (or (null pkg) (string-match-p ":" name))
        name
      (format "%s::%s" pkg name))))

(defun init-dwim-cl--test-form (framework name)
  "Return the Lisp form running the test NAME with FRAMEWORK."
  (pcase framework
    ('parachute  (format "(parachute:test '%s)" name))
    ('rove       (format "(rove:run-test '%s)" name))
    ('fiasco     (format "(fiasco:run-tests '%s)" name))
    ('lisp-unit2 (format "(lisp-unit2:run-tests :tests '(%s))" name))
    (_           (format "(fiveam:run! '%s)" name))))

(defun init-dwim-cl--test-skeleton (framework name)
  "Return a test skeleton named NAME for FRAMEWORK."
  (pcase framework
    ('parachute  (format "(define-test %s\n  (is equal nil nil))\n" name))
    ('rove       (format "(deftest %s\n  (ok (equal nil nil)))\n" name))
    ('fiasco     (format "(deftest %s ()\n  (is (equal nil nil)))\n" name))
    ('lisp-unit2 (format "(define-test %s (:tags '(:unit))\n  (assert-equal nil nil))\n" name))
    (_           (format "(test %s\n  (is (equal nil nil)))\n" name))))

(defvar init-dwim-cl--last-test nil
  "The Lisp form of the last test run through init-dwim.")

(defun init-dwim-cl--run-test-form (form)
  "Remember FORM as the last test and evaluate it in the REPL."
  (setq init-dwim-cl--last-test form)
  (init-dwim-cl--repl-eval form))

(defun init-dwim-cl--counterpart-files ()
  "Return the test (or implementation) files matching the current file."
  (let* ((file (buffer-file-name))
         (base (file-name-base file))
         (marker "\\(?:\\`test-\\|[-._]tests?\\'\\)")
         (testp (string-match-p marker base))
         (stem (replace-regexp-in-string marker "" base))
         (regexp (if testp
                     (format "\\`%s\\.\\(?:lisp\\|cl\\)\\'" (regexp-quote stem))
                   (format "\\`\\(?:test-%s\\|%s[-._]tests?\\)\\.\\(?:lisp\\|cl\\)\\'"
                           (regexp-quote base) (regexp-quote base)))))
    (cl-remove file (init-dwim-cl--project-files regexp) :test #'equal)))

;;;;; Lisp-aware editing

(defun init-dwim-cl--rename-symbol ()
  "Rename the symbol at point everywhere in the buffer (or in the region)."
  (let* ((old (or (init-dwim--symbol-string) (user-error "No symbol at point")))
         (new (read-string (format "Rename `%s' to: " old) old))
         (regexp (concat "\\_<" (regexp-quote old) "\\_>"))
         (case-fold-search t)
         (count 0))
    (when (string-empty-p new) (user-error "Empty name"))
    (save-excursion
      (save-restriction
        (when (use-region-p)
          (narrow-to-region (region-beginning) (region-end)))
        (goto-char (point-min))
        (while (re-search-forward regexp nil t)
          (replace-match new t t)
          (cl-incf count))))
    (message "Renamed %d occurrence(s): %s -> %s" count old new)))

(defun init-dwim-cl--toggle-reader-skip (kind)
  "Toggle a `#+(or)' reader conditional in front of the form of KIND."
  (let ((b (or (init-dwim-cl--bounds kind) (user-error "No form at point"))))
    (save-excursion
      (goto-char (car b))
      (if (eq kind 'defun)
          ;; Keep the opening paren in column 0 so `beginning-of-defun' works.
          (if (and (= 0 (save-excursion (forward-line -1)))
                   (save-excursion (forward-line -1)
                                   (looking-at "#\\+(or)[ \t]*$")))
              (progn (forward-line -1)
                     (delete-region (point) (progn (forward-line 1) (point))))
            (insert "#+(or)\n"))
        (if (looking-at "#\\+(or)[ \t\n]*")
            (replace-match "")
          (insert "#+(or) "))))))

(defun init-dwim-cl--wrap-form (name)
  "Wrap the region or sexp at point with the wrapper called NAME."
  (let* ((spec (cdr (assoc name init-dwim-cl--wrappers)))
         (b (or (init-dwim-cl--bounds 'region)
                (init-dwim-cl--bounds 'sexp)
                (user-error "No form to wrap")))
         (start (copy-marker (car b)))
         (end (copy-marker (cdr b) t)))
    (save-excursion
      (goto-char end)
      (insert (cadr spec))
      (goto-char start)
      (insert (car spec))
      (indent-region start end))
    (goto-char start)
    (set-marker start nil)
    (set-marker end nil)))

(defun init-dwim-cl--defpackage-template (name)
  "Return a defpackage plus in-package skeleton for NAME."
  (format "(defpackage #:%s\n  (:use #:cl)\n  (:export @@))\n\n(in-package #:%s)\n" name name))

(defun init-dwim-cl--defsystem-template (name)
  "Return a defsystem skeleton for NAME."
  (format "(asdf:defsystem #:%s\n  :description \"Describe %s here\"\n  :author \"%s\"\n  :license \"MIT\"\n  :version \"0.0.1\"\n  :serial t\n  :depends-on ()\n  :pathname \"src/\"\n  :components ((:file \"package\")\n               (:file \"%s\"))\n  :in-order-to ((asdf:test-op (asdf:test-op #:%s/tests))))\n"
          name name (user-full-name) name name))

(defun init-dwim-cl--open-first (files what)
  "Visit one of FILES (asking when there are several); WHAT names them."
  (cond ((null files) (user-error "No %s found" what))
        ((null (cdr files)) (find-file (car files)))
        (t (find-file (completing-read (format "%s: " what) files nil t)))))

;;;; 3. Action builders

;;;;; Lifecycle: starting, connecting, switching, process buffers

(defun init-dwim-cl--lifecycle-actions ()
  "Actions to start, stop and switch SLY connections."
  (list
   (init-dwim-cl--make
    "Start SLY" "Start an inferior Lisp and connect SLY" 100
    (lambda () (call-interactively #'sly))
    :needs 'disconnected :available (lambda () (fboundp 'sly)))

   (init-dwim-cl--make
    "Start SLY with another Lisp" "Choose the Lisp implementation to start" 97
    (lambda ()
      (let ((choice (completing-read
                     "Lisp implementation: "
                     (or (init-dwim-cl--available-lisps)
                         (user-error "No Lisp implementation found"))
                     nil nil nil nil
                     (car (init-dwim-cl--available-lisps)))))
        (init-dwim-cl--start-lisp choice)))
    :needs nil :available (lambda () (fboundp 'sly)))

   (init-dwim-cl--make
    "Set default Lisp program" "Choose the implementation `M-x sly' starts from now on" 45
    (lambda ()
      (let ((choice (completing-read "Default Lisp: "
                                     (init-dwim-cl--available-lisps) nil nil)))
        (setq inferior-lisp-program choice)
        (message "inferior-lisp-program is now %s" choice)))
    :needs nil :available (lambda () (init-dwim-cl--available-lisps)))

   (init-dwim-cl--cmd 'sly-connect "Connect to Slynk server"
                      "Attach to an already running Slynk (host and port)" 70
                      :needs nil)

   (init-dwim-cl--cmd 'sly-restart-inferior-lisp "Restart Lisp"
                      "Kill and restart the inferior Lisp process" 66)

   (init-dwim-cl--cmd 'sly-quit-lisp "Quit SLY"
                      "Disconnect SLY and quit the Lisp image" 40)

   (init-dwim-cl--cmd 'sly-disconnect "Disconnect SLY"
                      "Close the current connection, leaving the Lisp running" 38)

   (init-dwim-cl--cmd 'sly-disconnect-all "Disconnect all SLY connections"
                      "Close every SLY connection" 30 :confidence 'low)

   (init-dwim-cl--cmd 'sly-list-connections "List SLY connections"
                      "Show all connections and their state" 44)

   (init-dwim-cl--cmd 'sly-next-connection "Next SLY connection"
                      "Make the next connection the default" 52
                      :needs 'multi-connection)

   (init-dwim-cl--cmd 'sly-prev-connection "Previous SLY connection"
                      "Make the previous connection the default" 51
                      :needs 'multi-connection)

   (init-dwim-cl--make
    "Go to REPL" "Switch to the SLY REPL" 95
    (lambda () (call-interactively #'sly-mrepl))
    :available (lambda () (fboundp 'sly-mrepl))
    :predicate (lambda () (not (init-dwim-cl--repl-p))))

   (init-dwim-cl--cmd 'sly-mrepl-new "New REPL"
                      "Open an additional REPL on the current connection" 55)

   (init-dwim-cl--cmd 'sly-interrupt "Interrupt Lisp"
                      "Interrupt the Lisp evaluation that is running" 64)

   (init-dwim-cl--cmd 'sly-scratch "Open Lisp scratch buffer"
                      "Pop to a *sly-scratch* buffer for quick experiments" 42)

   (init-dwim-cl--make
    "Show Lisp implementation" "Echo the implementation, version and platform" 33
    (lambda ()
      (let ((info (cadr (init-dwim-cl--eval-sync
                         "(format nil \"~A ~A on ~A (~A)\" (lisp-implementation-type) (lisp-implementation-version) (machine-type) (software-type))"))))
        (message "%s" (init-dwim-cl--unquote info)))))

   (init-dwim-cl--make
    "Show Lisp process buffer" "Pop to the buffer holding the Lisp process output" 36
    (lambda () (pop-to-buffer (init-dwim-cl--find-buffer "\\*\\(?:sly-\\)?inferior-lisp")))
    :needs nil
    :predicate (lambda () (init-dwim-cl--find-buffer "\\*\\(?:sly-\\)?inferior-lisp")))

   (init-dwim-cl--make
    "Show SLY events buffer" "Pop to the protocol log, useful when debugging SLY itself" 28
    (lambda () (pop-to-buffer (init-dwim-cl--find-buffer "\\*sly-events")))
    :needs nil :confidence 'low
    :predicate (lambda () (init-dwim-cl--find-buffer "\\*sly-events")))

   (init-dwim-cl--make
    "Enable SLY mode in buffer" "Turn on `sly-mode' for this Lisp buffer" 80
    (lambda () (sly-mode 1))
    :needs nil
    :available (lambda () (fboundp 'sly-mode))
    :predicate (lambda () (and (init-dwim-cl--lisp-p)
                               (not (bound-and-true-p sly-mode)))))

   (init-dwim-cl--cmd 'sly-autodoc-mode "Toggle autodoc"
                      "Show argument lists in the echo area while typing" 37
                      :needs nil)

   (init-dwim-cl--make
    "Start inferior Lisp (no SLY)" "Fall back to `run-lisp' when SLY is not installed" 60
    (lambda () (call-interactively #'run-lisp))
    :needs nil
    :available (lambda () (and (not (fboundp 'sly)) (fboundp 'run-lisp))))

   (init-dwim-cl--make
    "Jump to debugger" "Pop to the SLY debugger buffer that is waiting" 96
    (lambda () (pop-to-buffer (car (init-dwim-cl--debugger-buffers))))
    :needs nil
    :predicate (lambda () (and (not (init-dwim-cl--debugger-p))
                               (init-dwim-cl--debugger-buffers)))
    :category "CL Debugger")))

;;;;; Evaluation

(defun init-dwim-cl--eval-actions ()
  "Actions that evaluate code in the Lisp image."
  (list
   (init-dwim-cl--cmd 'sly-eval-defun "Eval defun"
                      "Evaluate the top-level form at point" 92)

   (init-dwim-cl--cmd 'sly-eval-last-expression "Eval last expression"
                      "Evaluate the expression before point" 90)

   (init-dwim-cl--cmd 'sly-eval-region "Eval region"
                      "Evaluate the active region in the Lisp image" 87
                      :needs '(connection region))

   (init-dwim-cl--make
    "Eval buffer" "Evaluate the whole buffer in the Lisp image" 84
    (lambda ()
      (if (fboundp 'sly-eval-buffer)
          (sly-eval-buffer)
        (sly-eval-region (point-min) (point-max))))
    :available (lambda () (fboundp 'sly-eval-region)))

   (init-dwim-cl--make
    "Eval form to output buffer"
    "Evaluate the region, previous sexp or defun; show output and values in a buffer" 80
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (init-dwim-cl--eval-display "Eval" str)))
    :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--cmd 'sly-interactive-eval "Eval expression..."
                      "Read a Lisp expression from the minibuffer and evaluate it" 74)

   (init-dwim-cl--cmd 'sly-eval-print-last-expression "Eval and insert result"
                      "Evaluate the previous sexp and print the value into the buffer" 72)

   (init-dwim-cl--cmd 'sly-pprint-eval-last-expression "Eval and pretty-print"
                      "Evaluate the previous sexp and pretty-print the value" 71)

   (init-dwim-cl--make
    "Eval and insert result as comment"
    "Evaluate the form and append \";; => value\" below it" 73
    (lambda ()
      (cl-destructuring-bind (str _beg end) (init-dwim-cl--form 'dwim)
        (let ((buf (current-buffer))
              (pos (copy-marker end)))
          (init-dwim-cl--eval-display
           "Eval" str
           :callback
           (lambda (_output value)
             (when (buffer-live-p buf)
               (with-current-buffer buf
                 (save-excursion
                   (goto-char pos)
                   (end-of-line)
                   (insert "\n" (init-dwim-cl--comment-lines value)))))
             (set-marker pos nil))))))
    :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Eval and replace with result"
    "Replace the form with the printed value of evaluating it" 58
    (lambda ()
      (cl-destructuring-bind (str beg end) (init-dwim-cl--form 'dwim)
        (let ((buf (current-buffer))
              (b (copy-marker beg))
              (e (copy-marker end)))
          (init-dwim-cl--eval-display
           "Eval" str
           :capture nil
           :callback
           (lambda (_output value)
             (when (buffer-live-p buf)
               (with-current-buffer buf
                 (save-excursion
                   (delete-region b e)
                   (goto-char b)
                   (insert value))))
             (set-marker b nil)
             (set-marker e nil))))))
    :confidence 'medium
    :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Eval and copy result" "Evaluate the form and put its printed value on the kill ring" 70
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (init-dwim-cl--eval-display
         "Eval" str :capture nil
         :callback (lambda (_output value)
                     (kill-new value)
                     (message "Copied: %s" value)))))
    :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Time form" "Evaluate the form under `time' and show the report" 78
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (init-dwim-cl--eval-display "Time" (format "(time %s)" str))))
    :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Time form N times" "Benchmark the form by running it N times under `time'" 60
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (let ((n (read-number "Repetitions: " 1000)))
          (init-dwim-cl--eval-display
           (format "Time x%d" n)
           (format "(time (dotimes (#:i %d) %s))" (truncate n) str)))))
    :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Profile form (SBCL)" "Run the form under sb-sprof and show a flat report" 55
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (unless (string-match-p
                 "SBCL" (cadr (init-dwim-cl--eval-sync "(lisp-implementation-type)")))
          (user-error "Statistical profiling here needs SBCL"))
        (init-dwim-cl--eval-sync "(or (find-package :sb-sprof) (require :sb-sprof))")
        (init-dwim-cl--eval-display
         "Profile"
         (format "(sb-sprof:with-profiling (:max-samples 40000 :report :flat :mode :cpu) %s)" str))))
    :available (lambda () (fboundp 'sly-eval-async))
    :confidence 'medium)

   (init-dwim-cl--make
    "Send form to REPL" "Copy the form to the REPL prompt so you can edit it before running" 66
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (init-dwim-cl--send-to-repl str)))
    :category "CL REPL")

   (init-dwim-cl--make
    "Send form to REPL and run" "Copy the form to the REPL prompt and evaluate it there" 67
    (lambda ()
      (cl-destructuring-bind (str _beg _end) (init-dwim-cl--form 'dwim)
        (init-dwim-cl--send-to-repl str t)))
    :category "CL REPL")))

;;;;; Compilation

(defun init-dwim-cl--compile-actions ()
  "Actions that compile and load code, and handle compiler notes."
  (list
   (init-dwim-cl--cmd 'sly-compile-defun "Compile defun"
                      "Compile the top-level form at point" 88)

   (init-dwim-cl--cmd 'sly-compile-region "Compile region"
                      "Compile the active region" 86 :needs '(connection region))

   (init-dwim-cl--cmd 'sly-compile-file "Compile file"
                      "Compile the file of this buffer without loading it" 83
                      :needs '(connection file))

   (init-dwim-cl--cmd 'sly-compile-and-load-file "Compile and load file"
                      "Compile the file of this buffer and load the result" 86
                      :needs '(connection file))

   (init-dwim-cl--make
    "Save, compile and load file" "Save the buffer, then compile and load it" 85
    (lambda ()
      (save-buffer)
      (call-interactively #'sly-compile-and-load-file))
    :needs '(connection file)
    :available (lambda () (fboundp 'sly-compile-and-load-file)))

   (init-dwim-cl--make
    "Load file" "Load the source file of this buffer into the Lisp image" 82
    (lambda () (sly-load-file (buffer-file-name)))
    :needs '(connection file)
    :available (lambda () (fboundp 'sly-load-file)))

   (init-dwim-cl--make
    "Toggle compile and load on save"
    "Compile and load this file automatically every time it is saved" 40
    (lambda ()
      (if (memq #'init-dwim-cl--compile-on-save after-save-hook)
          (progn (remove-hook 'after-save-hook #'init-dwim-cl--compile-on-save t)
                 (message "Compile on save disabled"))
        (add-hook 'after-save-hook #'init-dwim-cl--compile-on-save nil t)
        (message "Compile on save enabled")))
    :needs 'file)

   (init-dwim-cl--cmd 'sly-list-compiler-notes "List compiler notes"
                      "Show every compiler note of the last compilation" 59)

   (init-dwim-cl--cmd 'sly-next-note "Next compiler note"
                      "Jump to the next compiler note in the buffer" 58 :needs nil)

   (init-dwim-cl--cmd 'sly-previous-note "Previous compiler note"
                      "Jump to the previous compiler note in the buffer" 57 :needs nil)

   (init-dwim-cl--cmd 'sly-remove-notes "Remove compiler notes"
                      "Clear the compiler note highlights in this buffer" 56 :needs nil)

   (init-dwim-cl--cmd 'sly-undefine-function "Undefine function"
                      "Remove the function definition of a symbol (fmakunbound)" 30
                      :confidence 'low)))

(defun init-dwim-cl--compile-on-save ()
  "Compile and load the current Lisp file; used as `after-save-hook'."
  (when (and (derived-mode-p 'lisp-mode)
             (init-dwim-cl--connected-p)
             (buffer-file-name)
             (fboundp 'sly-compile-and-load-file))
    (call-interactively #'sly-compile-and-load-file)))

;;;;; Navigation and cross-references

(defun init-dwim-cl--navigation-actions ()
  "Actions to find definitions and cross-references."
  (list
   (init-dwim-cl--cmd 'sly-edit-definition "Find definition"
                      "Jump to the definition of the symbol at point" 80)

   (init-dwim-cl--cmd 'sly-edit-definition-other-window "Find definition other window"
                      "Jump to the definition in another window" 70)

   (init-dwim-cl--cmd 'sly-pop-find-definition-stack "Pop back from definition"
                      "Return to where the last definition jump started" 68
                      :needs nil)

   (init-dwim-cl--cmd 'sly-who-calls "Who calls"
                      "List the callers of the function at point" 74)

   (init-dwim-cl--cmd 'sly-calls-who "Calls who"
                      "List the functions called by the function at point" 66)

   (init-dwim-cl--cmd 'sly-who-references "Who references"
                      "List the code that references the variable at point" 64)

   (init-dwim-cl--cmd 'sly-who-binds "Who binds"
                      "List the code that binds the special variable at point" 50)

   (init-dwim-cl--cmd 'sly-who-sets "Who sets"
                      "List the code that assigns the variable at point" 50)

   (init-dwim-cl--cmd 'sly-who-macroexpands "Who macroexpands"
                      "List the code that expands the macro at point" 50)

   (init-dwim-cl--cmd 'sly-who-specializes "Who specializes"
                      "List the methods specialized on the class at point" 50)

   (init-dwim-cl--cmd 'sly-apropos "Apropos"
                      "Search the Lisp image for symbols matching a pattern" 60)

   (init-dwim-cl--cmd 'sly-apropos-all "Apropos (all packages)"
                      "Apropos including internal and non-exported symbols" 40)

   (init-dwim-cl--cmd 'sly-apropos-package "Apropos in package"
                      "List the symbols of one package" 40)

   (init-dwim-cl--make
    "List top-level definitions" "Occur listing of the def* forms in this buffer" 56
    (lambda () (occur "^(\\(?:[[:alnum:]_.-]+:+\\)?\\(?:def\\|define-\\)[^ \t\n]*[ \t\n]+"))
    :needs nil)))

;;;;; Documentation and introspection

(defun init-dwim-cl--doc-actions ()
  "Actions that describe, expand and inspect things in the Lisp image."
  (list
   (init-dwim-cl--cmd 'sly-describe-symbol "Describe symbol"
                      "Show documentation for the symbol at point" 78)

   (init-dwim-cl--cmd 'sly-describe-function "Describe function"
                      "Show the documentation of the function at point" 72)

   (init-dwim-cl--cmd '(sly-autodoc-manually sly-show-arglist) "Arglist at point"
                      "Show the argument list of the function at point" 76)

   (init-dwim-cl--cmd '(sly-documentation-lookup sly-hyperdoc-lookup hyperspec-lookup)
                      "Look up in CLHS" "Open the HyperSpec entry for the symbol at point" 66
                      :needs nil)

   (init-dwim-cl--make
    "Search CLHS online" "Search the web for the HyperSpec entry of the symbol at point" 40
    (lambda ()
      (browse-url (format "https://duckduckgo.com/?q=%s"
                          (url-hexify-string
                           (format "clhs %s" (init-dwim--symbol-string))))))
    :needs 'symbol :available (lambda () (fboundp 'browse-url)))

   (init-dwim-cl--make
    "Search Quickdocs" "Search Quickdocs for a Common Lisp library" 30
    (lambda ()
      (let ((q (read-string "Search Quickdocs: " (init-dwim--symbol-string))))
        (browse-url (format "https://quickdocs.org/-/search?q=%s" (url-hexify-string q)))))
    :needs nil :available (lambda () (fboundp 'browse-url)))

   (init-dwim-cl--cmd 'sly-disassemble-symbol "Disassemble"
                      "Show the machine code of the function at point" 52)

   (init-dwim-cl--cmd 'sly-macroexpand-1 "Macroexpand-1"
                      "Expand the macro form at point once" 70)

   (init-dwim-cl--cmd 'sly-macroexpand-all "Macroexpand all"
                      "Fully expand every macro in the form at point" 66)

   (init-dwim-cl--cmd 'sly-compiler-macroexpand-1 "Compiler-macroexpand-1"
                      "Expand the compiler macro form at point once" 40)

   (init-dwim-cl--cmd 'sly-format-string-expand "Expand format string"
                      "Show the code a `format' control string expands to" 35)

   (init-dwim-cl--cmd 'macrostep-expand "Macrostep expand"
                      "Expand macros step by step in place (sly-macrostep)" 68
                      :needs nil)

   (init-dwim-cl--make
    "Show qualified symbol" "Echo and copy the package-qualified name of the symbol at point" 38
    (lambda ()
      (let* ((sym (replace-regexp-in-string "\\`.*::?" "" (init-dwim--symbol-string)))
             (form (format "(let ((s (find-symbol (string-upcase %s)))) (if s (let ((*package* (find-package :keyword))) (prin1-to-string s)) :not-found))"
                           (init-dwim-cl--lisp-string sym)))
             (value (cadr (init-dwim-cl--eval-sync form))))
        (when (equal value ":NOT-FOUND")
          (user-error "Symbol %s is not interned in the current package" sym))
        (let ((qualified (downcase (init-dwim-cl--unquote value))))
          (kill-new qualified)
          (message "Copied: %s" qualified))))
    :needs '(connection symbol))

   (init-dwim-cl--make
    "Show current package" "Echo the Lisp package governing point" 34
    (lambda () (message "Package: %s" (or (init-dwim-cl--buffer-package) "unknown")))
    :needs nil)

   (init-dwim-cl--make
    "Copy current package" "Copy the name of the package governing point" 33
    (lambda ()
      (let ((pkg (or (init-dwim-cl--buffer-package) (user-error "No package found"))))
        (kill-new pkg)
        (message "Copied: %s" pkg)))
    :needs nil)))

(defun init-dwim-cl--inspect-actions ()
  "Actions that open the SLY inspector on things."
  (list
   (init-dwim-cl--cmd 'sly-inspect "Inspect value"
                      "Evaluate an expression and inspect the result" 75)

   (init-dwim-cl--make
    "Inspect symbol" "Inspect the symbol at point as an object" 54
    (lambda () (sly-inspect (format "'%s" (init-dwim--symbol-string))))
    :needs '(connection symbol) :available (lambda () (fboundp 'sly-inspect)))

   (init-dwim-cl--make
    "Inspect class" "Inspect the class named by the symbol at point" 50
    (lambda () (sly-inspect (format "(find-class '%s)" (init-dwim--symbol-string))))
    :needs '(connection symbol) :available (lambda () (fboundp 'sly-inspect)))

   (init-dwim-cl--make
    "Inspect function object" "Inspect the function named by the symbol at point" 49
    (lambda () (sly-inspect (format "(fdefinition '%s)" (init-dwim--symbol-string))))
    :needs '(connection symbol) :available (lambda () (fboundp 'sly-inspect)))

   (init-dwim-cl--make
    "Inspect package" "Choose a package and inspect it" 45
    (lambda ()
      (let* ((names (init-dwim-cl--eval-list
                     "(sort (mapcar #'package-name (list-all-packages)) #'string<)"))
             (name (completing-read "Package: " names nil t nil nil
                                    (init-dwim-cl--buffer-package))))
        (sly-inspect (format "(find-package %s)" (init-dwim-cl--lisp-string name)))))
    :available (lambda () (fboundp 'sly-inspect)))

   (init-dwim-cl--make
    "Inspect last REPL value" "Inspect `*', the value of the last REPL evaluation" 60
    (lambda () (sly-inspect "*"))
    :available (lambda () (fboundp 'sly-inspect)))))

;;;;; Tracing, stickers, threads and runtime introspection

(defun init-dwim-cl--runtime-actions ()
  "Actions for tracing, stickers, threads and runtime introspection."
  (list
   (init-dwim-cl--cmd 'sly-toggle-trace-fdefinition "Trace function"
                      "Toggle tracing of the function at point" 62)

   (init-dwim-cl--cmd 'sly-trace-dialog "Trace dialog"
                      "Open the dialog listing traced functions and their calls" 58)

   (init-dwim-cl--cmd 'sly-untrace-all "Untrace all"
                      "Stop tracing every function" 50)

   (init-dwim-cl--cmd 'sly-stickers-dwim "Sticker: place or inspect"
                      "Place a sticker on the sexp at point, or inspect it" 64)

   (init-dwim-cl--cmd 'sly-stickers-replay "Stickers: replay recordings"
                      "Step through what the stickers recorded" 49)

   (init-dwim-cl--cmd 'sly-stickers-fetch "Stickers: fetch recordings"
                      "Fetch new sticker recordings from the Lisp image" 44)

   (init-dwim-cl--cmd 'sly-stickers-toggle-break-on-stickers "Stickers: toggle break"
                      "Break into the debugger when a sticker is hit" 43)

   (init-dwim-cl--cmd 'sly-stickers-next-sticker "Next sticker"
                      "Move to the next sticker" 41 :needs nil)

   (init-dwim-cl--cmd 'sly-stickers-prev-sticker "Previous sticker"
                      "Move to the previous sticker" 40 :needs nil)

   (init-dwim-cl--cmd 'sly-stickers-clear-defun-stickers "Stickers: clear in defun"
                      "Remove the stickers of the current top-level form" 48)

   (init-dwim-cl--cmd 'sly-stickers-clear-buffer-stickers "Stickers: clear in buffer"
                      "Remove every sticker of this buffer" 47)

   (init-dwim-cl--cmd 'sly-list-threads "List threads"
                      "Show the Lisp threads and let you interrupt or kill them" 46)

   (init-dwim-cl--make
    "Show features" "Pretty-print `*features*' in the output buffer" 29
    (lambda () (init-dwim-cl--eval-display "*features*" "(sort (copy-list *features*) #'string<)"))
    :confidence 'low :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Show memory usage (room)" "Run `(room)' and show its report" 28
    (lambda () (init-dwim-cl--eval-display "room" "(room)"))
    :confidence 'low :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "Run garbage collection" "Force a full GC in the Lisp image" 27
    (lambda ()
      (init-dwim-cl--eval-display
       "gc" "(progn #+sbcl (sb-ext:gc :full t) #+ccl (ccl:gc) #+ecl (si:gc t) #-(or sbcl ccl ecl) nil t)")
      (message "GC requested"))
    :confidence 'low :available (lambda () (fboundp 'sly-eval-async)))

   (init-dwim-cl--make
    "List all packages" "Show every package of the Lisp image" 31
    (lambda ()
      (init-dwim-cl--eval-display
       "packages" "(sort (mapcar #'package-name (list-all-packages)) #'string<)"))
    :confidence 'low :available (lambda () (fboundp 'sly-eval-async)))))

;;;;; REPL control from source buffers

(defun init-dwim-cl--repl-control-actions ()
  "Actions that keep the REPL in sync with the source buffers."
  (list
   (init-dwim-cl--cmd 'sly-mrepl-sync "Sync REPL with buffer"
                      "Set the REPL package and directory from this buffer" 74
                      :category "CL REPL"
                      :predicate (lambda () (not (init-dwim-cl--repl-p))))

   (init-dwim-cl--make
    "Set Lisp directory to buffer's" "Make this buffer's directory the Lisp default directory" 48
    (lambda ()
      (let ((dir (expand-file-name default-directory)))
        (message "Lisp directory: %s" (sly-eval `(slynk:set-default-directory ,dir)))))
    :category "CL REPL" :available (lambda () (fboundp 'sly-eval)))

   (init-dwim-cl--make
    "Set Lisp directory to project root" "Make the project root the Lisp default directory" 49
    (lambda ()
      (let ((dir (expand-file-name (init-dwim--project-root))))
        (message "Lisp directory: %s" (sly-eval `(slynk:set-default-directory ,dir)))))
    :category "CL REPL" :available (lambda () (fboundp 'sly-eval)))

   (init-dwim-cl--cmd 'sly-cd "Set Lisp directory..."
                      "Choose the Lisp default directory" 40 :category "CL REPL")

   (init-dwim-cl--make
    "Show Lisp directory" "Echo *default-pathname-defaults* of the Lisp image" 30
    (lambda ()
      (message "%s" (init-dwim-cl--unquote
                     (cadr (init-dwim-cl--eval-sync "(namestring *default-pathname-defaults*)")))))
    :category "CL REPL")))

;;;;; SLY REPL buffer

(defun init-dwim-cl--repl-actions ()
  "Actions available inside the SLY REPL."
  (list
   (init-dwim-cl--cmd 'sly-mrepl-clear-repl "Clear REPL"
                      "Erase the whole REPL buffer" 80 :needs nil :category "CL REPL")

   (init-dwim-cl--cmd 'sly-mrepl-clear-recent-output "Clear recent output"
                      "Erase the output of the last evaluation" 70 :needs nil
                      :category "CL REPL")

   (init-dwim-cl--cmd 'sly-mrepl-previous-prompt "Previous prompt"
                      "Move to the previous REPL prompt" 62 :needs nil :category "CL REPL")

   (init-dwim-cl--cmd 'sly-mrepl-next-prompt "Next prompt"
                      "Move to the next REPL prompt" 61 :needs nil :category "CL REPL")

   (init-dwim-cl--cmd 'sly-mrepl-shortcut "REPL shortcut"
                      "Run one of the comma shortcuts (cd, in-package, quickload...)" 66
                      :category "CL REPL")

   (init-dwim-cl--make
    "Back to last Lisp buffer" "Return to the most recent Lisp source buffer" 64
    (lambda () (pop-to-buffer (init-dwim-cl--last-lisp-buffer)))
    :needs nil :category "CL REPL"
    :predicate #'init-dwim-cl--last-lisp-buffer)

   (init-dwim-cl--make
    "Save REPL transcript" "Write the REPL buffer to a file" 50
    (lambda ()
      (let ((file (read-file-name "Save transcript to: " default-directory nil nil
                                  "repl-transcript.txt")))
        (write-region (point-min) (point-max) file)
        (message "Saved %s" file)))
    :needs nil :category "CL REPL")))

;;;;; Debugger, inspector, xref and trace dialog buffers

(defun init-dwim-cl--debugger-actions ()
  "Actions available inside the SLY debugger."
  (let ((cat "CL Debugger"))
    (list
     (init-dwim-cl--cmd 'sly-db-abort "Abort to previous level"
                        "Invoke the abort restart of this debugger level" 100
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-quit "Quit to top level"
                        "Leave every debugger level and return to the REPL" 98
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-continue "Continue"
                        "Invoke the continue restart" 96 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-invoke-restart-by-name "Invoke restart by name"
                        "Pick one of the restarts by name" 92 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-restart-frame "Restart frame"
                        "Restart the frame at point from its beginning" 90
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-eval-in-frame "Eval in frame"
                        "Evaluate an expression in the lexical context of the frame" 88
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-pprint-eval-in-frame "Eval in frame and pretty-print"
                        "Evaluate in the frame and pretty-print the value" 84
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-inspect-in-frame "Inspect in frame"
                        "Evaluate in the frame and inspect the value" 86
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-show-source "Show frame source"
                        "Jump to the source of the frame at point" 85
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-toggle-details "Toggle frame details"
                        "Show or hide locals and catch tags of the frame" 70
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-down "Next frame" "Move to the next frame" 64
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-up "Previous frame" "Move to the previous frame" 63
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-step "Step into" "Step into the current frame" 78
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-next "Step over" "Step over the current form" 77
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-out "Step out" "Step out of the current frame" 76
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-return-from-frame "Return from frame"
                        "Return a value from the frame, skipping the rest of it" 80
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-break-on-return "Break on return"
                        "Stop in the debugger when the frame returns" 66
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-disassemble "Disassemble frame"
                        "Show the machine code of the frame" 55
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-db-break-with-default-debugger "Use default debugger"
                        "Hand this condition over to the implementation's debugger" 40
                        :needs nil :category cat :confidence 'low)
     (init-dwim-cl--make
      "Copy backtrace" "Copy the whole debugger buffer to the kill ring" 62
      (lambda ()
        (kill-new (buffer-substring-no-properties (point-min) (point-max)))
        (message "Backtrace copied"))
      :needs nil :category cat))))

(defun init-dwim-cl--inspector-actions ()
  "Actions available inside the SLY inspector."
  (let ((cat "CL Inspector"))
    (list
     (init-dwim-cl--cmd 'sly-inspector-pop "Inspector: back"
                        "Return to the previously inspected object" 90
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-next "Inspector: forward"
                        "Go forward in the inspection history" 88
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-reinspect "Inspector: refresh"
                        "Re-inspect the current object" 80 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-describe "Inspector: describe"
                        "Run `describe' on the current object" 78 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-eval "Inspector: eval"
                        "Evaluate an expression with `*' bound to the object" 76
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-show-source "Inspector: show source"
                        "Jump to the source of the inspected object" 74
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-toggle-verbose "Inspector: toggle verbose"
                        "Toggle the verbose display of the object" 60
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-history "Inspector: history"
                        "Show everything inspected so far" 55 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-inspector-quit "Inspector: quit"
                        "Close the inspector" 70 :needs nil :category cat))))

(defun init-dwim-cl--xref-actions ()
  "Actions available inside SLY xref buffers."
  (let ((cat "CL Xref"))
    (list
     (init-dwim-cl--cmd 'sly-xref-goto "Xref: go to"
                        "Visit the xref at point and close the list" 90
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-xref-show "Xref: show"
                        "Show the xref at point, keeping the list" 85
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-recompile-xref "Xref: recompile"
                        "Recompile the definition at point" 70 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-recompile-all-xrefs "Xref: recompile all"
                        "Recompile every definition in the list" 65
                        :needs nil :category cat)
     (init-dwim-cl--make "Xref: close" "Close the xref window" 50
                         #'quit-window :needs nil :category cat))))

(defun init-dwim-cl--trace-dialog-actions ()
  "Actions available inside the SLY trace dialog."
  (let ((cat "CL Trace"))
    (list
     (init-dwim-cl--cmd 'sly-trace-dialog-toggle-trace "Trace: toggle function"
                        "Toggle tracing of a function" 90 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-trace-dialog-fetch-traces "Trace: fetch calls"
                        "Fetch the newly recorded trace entries" 85
                        :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-trace-dialog-clear-fetched-traces "Trace: clear calls"
                        "Forget the fetched trace entries" 70 :needs nil :category cat)
     (init-dwim-cl--cmd 'sly-untrace-all "Trace: untrace all"
                        "Stop tracing every function" 60 :category cat))))

;;;;; Tests

(defun init-dwim-cl--test-actions ()
  "Actions that run and scaffold tests (FiveAM, Parachute, Rove, Fiasco...)."
  (let ((cat "CL Test"))
    (list
     (init-dwim-cl--make
      "Run test at point" "Run the test defined at point with the detected framework" 90
      (lambda ()
        (let* ((name (or (init-dwim-cl--test-at-point)
                         (user-error "Point is not inside a test definition")))
               (framework (or (init-dwim-cl--test-framework) 'fiveam)))
          (init-dwim-cl--run-test-form
           (init-dwim-cl--test-form framework (init-dwim-cl--qualify name)))))
      :category cat
      :predicate #'init-dwim-cl--test-at-point)

     (init-dwim-cl--make
      "Run all tests in buffer" "Run every test defined in this buffer" 80
      (lambda ()
        (let* ((framework (or (init-dwim-cl--test-framework) 'fiveam))
               (forms (mapcar (lambda (name)
                                (init-dwim-cl--test-form framework (init-dwim-cl--qualify name)))
                              (init-dwim-cl--buffer-tests))))
          (init-dwim-cl--run-test-form (format "(list %s)" (string-join forms " ")))))
      :category cat
      :predicate #'init-dwim-cl--buffer-tests)

     (init-dwim-cl--make
      "Run current suite" "Run the FiveAM suite selected by the governing in-suite form" 78
      (lambda ()
        (init-dwim-cl--run-test-form
         (format "(fiveam:run! '%s)" (init-dwim-cl--qualify (init-dwim-cl--current-suite)))))
      :category cat
      :predicate (lambda () (and (eq (init-dwim-cl--test-framework) 'fiveam)
                                 (init-dwim-cl--current-suite))))

     (init-dwim-cl--make
      "Run FiveAM suite..." "Choose one of the suites defined in this buffer and run it" 70
      (lambda ()
        (let ((suite (completing-read "Suite: " (init-dwim-cl--buffer-suites) nil nil)))
          (init-dwim-cl--run-test-form
           (format "(fiveam:run! '%s)" (init-dwim-cl--qualify suite)))))
      :category cat
      :predicate #'init-dwim-cl--buffer-suites)

     (init-dwim-cl--make
      "Re-run last test" "Repeat the last test form sent from init-dwim" 76
      (lambda () (init-dwim-cl--repl-eval init-dwim-cl--last-test))
      :category cat
      :predicate (lambda () init-dwim-cl--last-test))

     (init-dwim-cl--make
      "Insert test skeleton" "Insert a test for the definition at point, in the detected framework" 47
      (lambda ()
        (let* ((framework (or (init-dwim-cl--test-framework) 'fiveam))
               (default (format "%s-test" (or (init-dwim-cl--defun-name) "thing")))
               (name (read-string "Test name: " default)))
          (save-excursion
            (end-of-defun)
            (insert "\n" (init-dwim-cl--test-skeleton framework name)))
          (message "Inserted %s test skeleton" framework)))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Jump to test or implementation" "Visit the test file of this source file, or vice versa" 55
      (lambda () (init-dwim-cl--open-first (init-dwim-cl--counterpart-files) "Counterpart file"))
      :needs 'file :category cat))))

;;;;; Editing, refactoring and structure

(defun init-dwim-cl--edit-actions ()
  "Lisp-aware editing and refactoring actions."
  (let ((cat "CL Edit"))
    (list
     (init-dwim-cl--cmd 'sly-export-symbol-at-point "Export symbol"
                        "Add the symbol at point to the :export list of its package" 54
                        :category cat)
     (init-dwim-cl--cmd 'sly-unexport-symbol-at-point "Unexport symbol"
                        "Remove the symbol at point from the :export list" 50
                        :category cat)
     (init-dwim-cl--cmd 'sly-import-symbol-at-point "Import symbol"
                        "Add the symbol at point to the :import-from clause" 52
                        :category cat)
     (init-dwim-cl--cmd 'sly-export-class "Export class"
                        "Export a class with its slot accessors" 40 :category cat)
     (init-dwim-cl--cmd 'sly-export-structure "Export structure"
                        "Export a structure with its accessors" 40 :category cat)
     (init-dwim-cl--cmd 'sly-update-indentation "Update indentation from Lisp"
                        "Teach Emacs the indentation of macros loaded in the image" 30
                        :category cat)

     (init-dwim-cl--make
      "Rename symbol in buffer" "Rename every occurrence of the symbol at point (case-insensitive)" 50
      #'init-dwim-cl--rename-symbol
      :needs 'symbol :category cat)

     (init-dwim-cl--make
      "Reindent defun" "Reindent the top-level form at point" 56
      (lambda ()
        (let ((b (init-dwim-cl--bounds 'defun)))
          (indent-region (car b) (cdr b))))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Reindent buffer" "Reindent the whole buffer with Lisp indentation rules" 55
      (lambda () (indent-region (point-min) (point-max)))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Reindent region" "Reindent the active region" 57
      (lambda () (indent-region (region-beginning) (region-end)))
      :needs 'region :category cat)

     (init-dwim-cl--make
      "Toggle #+(or) on defun" "Comment out or restore the top-level form with a reader conditional" 54
      (lambda () (init-dwim-cl--toggle-reader-skip 'defun))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Toggle #+(or) on sexp" "Comment out or restore the sexp at point with a reader conditional" 53
      (lambda () (init-dwim-cl--toggle-reader-skip 'sexp))
      :needs nil :category cat
      :predicate (lambda () (init-dwim-cl--bounds 'sexp)))

     (init-dwim-cl--make
      "Wrap form in..." "Wrap the region or sexp in progn, let, when, handler-case, time..." 52
      (lambda ()
        (init-dwim-cl--wrap-form
         (completing-read "Wrap in: " (mapcar #'car init-dwim-cl--wrappers) nil t)))
      :needs nil :category cat
      :predicate (lambda () (or (use-region-p) (init-dwim-cl--bounds 'sexp))))

     (init-dwim-cl--make
      "Insert debug print" "Insert a (format t ...) printing the symbol at point" 44
      (lambda ()
        (let ((sym (init-dwim--symbol-string)))
          (save-excursion
            (end-of-line)
            (insert "\n" (concat "(format t \"~&DEBUG " sym " = ~S~%\" " sym ")")))
          (forward-line 1)
          (indent-according-to-mode)))
      :needs 'symbol :category cat)

     (init-dwim-cl--make
      "Insert (break)" "Insert a break call to drop into the debugger here" 43
      (lambda ()
        (let ((sym (init-dwim--symbol-string)))
          (insert (if sym
                      (concat "(break \"" sym " = ~S\" " sym ")")
                    "(break)"))))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Remove debug prints" "Delete every line inserted by \"Insert debug print\"" 38
      (lambda ()
        (save-excursion
          (goto-char (point-min))
          (flush-lines "^[ \t]*(format t \"~&DEBUG ")))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Copy defun name" "Copy the name of the definition at point" 34
      (lambda ()
        (let ((name (or (init-dwim-cl--defun-name) (user-error "No definition at point"))))
          (kill-new name)
          (message "Copied: %s" name)))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Copy form as Markdown" "Copy the region or defun fenced as a ```lisp block" 33
      (lambda ()
        (cl-destructuring-bind (str _beg _end)
            (init-dwim-cl--form (if (use-region-p) 'region 'defun))
          (kill-new (concat "```lisp\n" str "\n```"))
          (message "Copied as Markdown")))
      :needs nil :category cat))))

(defun init-dwim-cl--structural-actions ()
  "Structural editing actions (built-in, with Paredit/Smartparens when present)."
  (let ((cat "CL Edit"))
    (list
     (init-dwim-cl--make "Mark defun" "Select the top-level form at point" 40
                         #'mark-defun :needs nil :category cat)
     (init-dwim-cl--make "Mark sexp" "Select the sexp at point" 39
                         #'mark-sexp :needs nil :category cat)
     (init-dwim-cl--make "Kill sexp" "Kill the sexp after point" 38
                         #'kill-sexp :needs nil :category cat)
     (init-dwim-cl--make "Transpose sexps" "Swap the sexps around point" 37
                         #'transpose-sexps :needs nil :category cat)
     (init-dwim-cl--make
      "Splice sexp" "Remove the parentheses around the sexp containing point" 44
      (lambda ()
        (save-excursion
          (backward-up-list)
          (delete-pair)))
      :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-raise-sexp sp-raise-sexp raise-sexp) "Raise sexp"
                        "Replace the enclosing form with the sexp at point" 45
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-forward-slurp-sexp sp-forward-slurp-sexp) "Slurp forward"
                        "Pull the next sexp into the current list" 46
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-forward-barf-sexp sp-forward-barf-sexp) "Barf forward"
                        "Push the last sexp out of the current list" 45
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-backward-slurp-sexp sp-backward-slurp-sexp) "Slurp backward"
                        "Pull the previous sexp into the current list" 44
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-backward-barf-sexp sp-backward-barf-sexp) "Barf backward"
                        "Push the first sexp out of the current list" 43
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-split-sexp sp-split-sexp) "Split sexp"
                        "Split the list at point into two" 42
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-join-sexps sp-join-sexp) "Join sexps"
                        "Join the two adjacent lists" 41
                        :needs nil :category cat)
     (init-dwim-cl--cmd '(paredit-wrap-round sp-wrap-round) "Wrap in parens"
                        "Wrap the sexp at point in a new list" 47
                        :needs nil :category cat))))

;;;;; Templates and scaffolding

(defun init-dwim-cl--template-actions ()
  "Actions that insert Lisp boilerplate."
  (let ((cat "CL Edit"))
    (list
     (init-dwim-cl--make
      "Insert in-package" "Insert an in-package form, completing from the Lisp image" 68
      (lambda ()
        (let* ((names (and (init-dwim-cl--connected-p)
                           (ignore-errors
                             (init-dwim-cl--eval-list
                              "(sort (mapcar #'package-name (list-all-packages)) #'string<)"))))
               (default (or (init-dwim-cl--buffer-defpackage)
                            (file-name-base (or (buffer-file-name) "user"))))
               (name (completing-read "in-package: " names nil nil nil nil default)))
          (unless (bolp) (insert "\n"))
          (insert (format "(in-package #:%s)\n" (downcase name)))))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Insert defpackage" "Insert a defpackage and in-package skeleton" 62
      (lambda ()
        (let ((name (read-string "Package name: "
                                 (file-name-base (or (buffer-file-name) "my-package")))))
          (init-dwim-cl--insert-template (init-dwim-cl--defpackage-template name))))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Insert Lisp template" "Insert a definition or control-structure skeleton" 66
      (lambda ()
        (let ((name (completing-read "Template: "
                                     (mapcar #'car init-dwim-cl-templates) nil t)))
          (init-dwim-cl--insert-template (cdr (assoc name init-dwim-cl-templates)))))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Insert declaim optimize" "Insert an optimize declaim from a preset" 45
      (lambda ()
        (let ((name (completing-read "Optimize preset: "
                                     (mapcar #'car init-dwim-cl-optimize-presets) nil t)))
          (insert (cdr (assoc name init-dwim-cl-optimize-presets)) "\n")))
      :needs nil :category cat)

     (init-dwim-cl--make
      "Insert defsystem skeleton" "Insert an asdf:defsystem form in this .asd file" 60
      (lambda ()
        (let ((name (read-string "System name: "
                                 (file-name-base (buffer-file-name)))))
          (init-dwim-cl--insert-template (init-dwim-cl--defsystem-template name))))
      :needs nil :category cat
      :predicate #'init-dwim-cl--asd-buffer-p)

     (init-dwim-cl--make
      "Insert test system skeleton" "Insert a NAME/tests defsystem for FiveAM, Rove or Parachute" 55
      (lambda ()
        (let* ((name (read-string "Main system name: "
                                  (file-name-base (buffer-file-name))))
               (framework (completing-read
                           "Test framework: "
                           (mapcar #'car init-dwim-cl--tests-system-templates) nil t))
               (text (replace-regexp-in-string
                      "@NAME@" name
                      (cdr (assoc framework init-dwim-cl--tests-system-templates))
                      t t)))
          (init-dwim-cl--insert-template text)))
      :needs nil :category cat
      :predicate #'init-dwim-cl--asd-buffer-p)

     (init-dwim-cl--make
      "New Lisp file" "Create a Lisp file next to this one, with an in-package header" 35
      (lambda ()
        (let* ((name (read-file-name "New Lisp file: " default-directory))
               (file (if (string-match-p "\\.[[:alpha:]]+\\'" name) name (concat name ".lisp")))
               (pkg (init-dwim-cl--buffer-package)))
          (find-file file)
          (when (and pkg (= (buffer-size) 0))
            (insert (format "(in-package #:%s)\n\n" (downcase pkg))))))
      :needs nil :category cat))))

;;;;; ASDF and Quicklisp inside the running image

(defun init-dwim-cl--system-actions ()
  "Actions that operate on ASDF systems and Quicklisp in the running image."
  (let ((cat "CL Project"))
    (list
     (init-dwim-cl--make
      "Load system" "Load an ASDF system of this project into the Lisp image" 83
      (lambda () (init-dwim-cl--asdf-repl "(asdf:load-system %s)"))
      :category cat :predicate (lambda () (init-dwim-cl--project-systems)))

     (init-dwim-cl--make
      "Force reload system" "Recompile and reload an ASDF system from scratch" 70
      (lambda () (init-dwim-cl--asdf-repl "(asdf:load-system %s :force t)"))
      :category cat :predicate (lambda () (init-dwim-cl--project-systems)))

     (init-dwim-cl--make
      "Quickload system" "Load a system with Quicklisp, fetching dependencies" 72
      (lambda ()
        (let ((system (init-dwim-cl--read-any-system "Quickload: ")))
          (init-dwim-cl--ensure-quicklisp)
          (init-dwim-cl--repl-eval
           (format "(ql:quickload %s)" (init-dwim-cl--lisp-string system)))))
      :category cat)

     (init-dwim-cl--make
      "Test system" "Run asdf:test-system in the Lisp image" 78
      (lambda () (init-dwim-cl--asdf-repl "(asdf:test-system %s)"))
      :category cat :predicate (lambda () (init-dwim-cl--project-systems)))

     (init-dwim-cl--make
      "Register project with ASDF" "Push the project's ASDF root onto asdf:*central-registry*" 60
      (lambda ()
        (init-dwim-cl--ensure-asdf)
        (let ((dir (file-name-as-directory (expand-file-name (init-dwim-cl--system-dir)))))
          (init-dwim-cl--eval-sync
           (format "(pushnew (pathname %s) asdf:*central-registry* :test #'equal)"
                   (init-dwim-cl--lisp-string dir)))
          (message "Registered %s" dir)))
      :category cat)

     (init-dwim-cl--make
      "Register project tree with ASDF" "Search the whole project for systems (source registry :tree)" 59
      (lambda ()
        (init-dwim-cl--ensure-asdf)
        (let ((dir (file-name-as-directory (expand-file-name (init-dwim--project-root)))))
          (init-dwim-cl--eval-sync
           (format "(asdf:initialize-source-registry (list :source-registry (list :tree (pathname %s)) :inherit-configuration))"
                   (init-dwim-cl--lisp-string dir)))
          (message "Registered tree %s" dir)))
      :category cat)

     (init-dwim-cl--make
      "List loaded systems" "Show the ASDF systems loaded in the image" 40
      (lambda ()
        (init-dwim-cl--ensure-asdf)
        (init-dwim-cl--eval-display "Loaded systems" "(sort (copy-list (asdf:already-loaded-systems)) #'string<)"))
      :category cat)

     (init-dwim-cl--make
      "Describe system" "Run `describe' on an ASDF system object" 38
      (lambda ()
        (let ((system (init-dwim-cl--read-any-system "Describe system: ")))
          (init-dwim-cl--ensure-asdf)
          (init-dwim-cl--eval-display
           (format "System %s" system)
           (format "(describe (asdf:find-system %s))" (init-dwim-cl--lisp-string system)))))
      :category cat)

     (init-dwim-cl--make
      "Show system dependencies" "List what a system depends on" 37
      (lambda ()
        (let ((system (init-dwim-cl--read-any-system "Dependencies of: ")))
          (init-dwim-cl--ensure-asdf)
          (init-dwim-cl--eval-display
           (format "Dependencies of %s" system)
           (format "(let ((s (asdf:find-system %s))) (list :depends-on (asdf:system-depends-on s) :defsystem-depends-on (asdf:system-defsystem-depends-on s) :weakly-depends-on (asdf:system-weakly-depends-on s)))"
                   (init-dwim-cl--lisp-string system)))))
      :category cat)

     (init-dwim-cl--make
      "Clear ASDF source registry" "Forget the cached system locations so new .asd files are seen" 25
      (lambda ()
        (init-dwim-cl--ensure-asdf)
        (init-dwim-cl--eval-sync "(asdf:clear-source-registry)")
        (message "ASDF source registry cleared"))
      :category cat :confidence 'low)

     (init-dwim-cl--make
      "Quicklisp apropos" "Search Quicklisp for systems matching a term" 44
      (lambda ()
        (let ((term (read-string "Search Quicklisp for: " (init-dwim--symbol-string))))
          (init-dwim-cl--ensure-quicklisp)
          (init-dwim-cl--eval-display
           (format "Quicklisp: %s" term)
           (format "(ql:system-apropos %s)" (init-dwim-cl--lisp-string term)))))
      :category cat)

     (init-dwim-cl--make
      "Quicklisp: who depends on" "List the Quicklisp systems depending on a system" 30
      (lambda ()
        (let ((system (init-dwim-cl--read-any-system "Who depends on: ")))
          (init-dwim-cl--ensure-quicklisp)
          (init-dwim-cl--eval-display
           (format "Dependents of %s" system)
           (format "(ql:who-depends-on %s)" (init-dwim-cl--lisp-string system)))))
      :category cat :confidence 'medium)

     (init-dwim-cl--make
      "Quicklisp: rescan local-projects" "Make Quicklisp notice new systems in local-projects" 33
      (lambda ()
        (init-dwim-cl--ensure-quicklisp)
        (init-dwim-cl--eval-display "Rescan" "(ql:register-local-projects)")
        (message "Quicklisp local-projects rescanned"))
      :category cat)

     (init-dwim-cl--make
      "Quicklisp: update dist" "Update the Quicklisp distribution to the latest release" 20
      (lambda ()
        (init-dwim-cl--ensure-quicklisp)
        (init-dwim-cl--repl-eval "(ql:update-dist \"quicklisp\")"))
      :category cat :confidence 'low)

     (init-dwim-cl--make
      "Quicklisp: update client" "Update the Quicklisp client itself" 19
      (lambda ()
        (init-dwim-cl--ensure-quicklisp)
        (init-dwim-cl--repl-eval "(ql:update-client)"))
      :category cat :confidence 'low)

     ;; sly-asdf contrib (https://github.com/mmgeorge/sly-asdf)
     (init-dwim-cl--cmd 'sly-open-system "Open system file"
                        "Visit a file of an ASDF system (sly-asdf)" 52 :category cat)
     (init-dwim-cl--cmd 'sly-browse-system "Browse system"
                        "Browse the source directory of a system (sly-asdf)" 45 :category cat)
     (init-dwim-cl--cmd 'sly-save-system "Save system buffers"
                        "Save every modified buffer of a system (sly-asdf)" 40 :category cat)
     (init-dwim-cl--cmd 'sly-delete-system-fasls "Delete system FASLs"
                        "Remove compiled files of a system (sly-asdf)" 38 :category cat)
     (init-dwim-cl--cmd 'sly-rgrep-system "Grep in system"
                        "Search the source files of a system (sly-asdf)" 46 :category cat)
     (init-dwim-cl--cmd 'sly-isearch-system "Isearch in system"
                        "Incremental search across a system (sly-asdf)" 36 :category cat)
     (init-dwim-cl--cmd 'sly-query-replace-system "Query-replace in system"
                        "Replace across the source files of a system (sly-asdf)" 35
                        :category cat))))

;;;;; Project tooling outside the running image

(defun init-dwim-cl--project-actions ()
  "Actions that run in fresh images or open Lisp project/config files."
  (let ((cat "CL Project"))
    (list
     (init-dwim-cl--make
      "Test system (fresh image)" "Run asdf:test-system in a clean batch Lisp, like CI would" 76
      (lambda ()
        (let* ((system (init-dwim-cl--read-system "Test system: "))
               (loads (cons system (init-dwim-cl--test-systems-for system)))
               (quicklisp (init-dwim-cl--quicklisp-p)))
          (init-dwim-cl--run-batch
           (append (when quicklisp
                     (list (format "(ql:quickload '(%s) :silent t)"
                                   (mapconcat #'init-dwim-cl--lisp-string
                                              (delete-dups loads) " "))))
                   (list (format "(asdf:test-system %s)" (init-dwim-cl--lisp-string system))))
           "test-system" :quicklisp quicklisp)))
      :needs 'project :category cat
      :predicate #'init-dwim-cl--lisp-program)

     (init-dwim-cl--make
      "Load system (fresh image)" "Load a system in a clean batch Lisp to catch missing dependencies" 60
      (lambda ()
        (let ((system (init-dwim-cl--read-system "Load system: "))
              (quicklisp (init-dwim-cl--quicklisp-p)))
          (init-dwim-cl--run-batch
           (list (if quicklisp
                     (format "(ql:quickload %s)" (init-dwim-cl--lisp-string system))
                   (format "(asdf:load-system %s)" (init-dwim-cl--lisp-string system))))
           "load-system" :quicklisp quicklisp)))
      :needs 'project :category cat
      :predicate #'init-dwim-cl--lisp-program)

     (init-dwim-cl--make
      "Force-compile system (fresh image)" "Recompile everything from scratch and show all warnings" 58
      (lambda ()
        (let ((system (init-dwim-cl--read-system "Compile system: "))
              (quicklisp (init-dwim-cl--quicklisp-p)))
          (init-dwim-cl--run-batch
           (list (format "(asdf:operate 'asdf:compile-op %s :force t)"
                         (init-dwim-cl--lisp-string system)))
           "compile-system" :quicklisp quicklisp)))
      :needs 'project :category cat
      :predicate #'init-dwim-cl--lisp-program)

     (init-dwim-cl--make
      "Build system (asdf:make)" "Run asdf:make, e.g. to produce an executable via program-op" 54
      (lambda ()
        (let ((system (init-dwim-cl--read-system "Build system: "))
              (quicklisp (init-dwim-cl--quicklisp-p)))
          (init-dwim-cl--run-batch
           (list (format "(asdf:make %s)" (init-dwim-cl--lisp-string system)))
           "build" :quicklisp quicklisp)))
      :needs 'project :category cat
      :predicate #'init-dwim-cl--lisp-program)

     (init-dwim-cl--make
      "Run file (fresh image)" "Load this file in a clean batch Lisp and show the output" 52
      (lambda ()
        (when (buffer-modified-p) (save-buffer))
        (init-dwim-cl--run-batch
         (list (format "(load %s)" (init-dwim-cl--lisp-string (buffer-file-name))))
         "run-file" :quicklisp (init-dwim-cl--quicklisp-p)))
      :needs 'file :category cat
      :predicate #'init-dwim-cl--lisp-program)

     (init-dwim-cl--make
      "Open system definition" "Visit the .asd file of this project" 50
      (lambda () (init-dwim-cl--open-first (init-dwim-cl--asd-files) ".asd file"))
      :needs 'project :category cat)

     (init-dwim-cl--make
      "Open package.lisp" "Visit the package definition file of this project" 45
      (lambda () (init-dwim-cl--open-first (init-dwim-cl--project-files "\\`package\\.lisp\\'") "package.lisp"))
      :needs nil :category cat
      :predicate (lambda () (init-dwim-cl--project-systems)))

     (init-dwim-cl--make
      "Open ~/.sbclrc" "Edit the SBCL init file" 22
      (lambda () (find-file (expand-file-name "~/.sbclrc")))
      :needs nil :category cat :confidence 'low
      :predicate (lambda () (file-exists-p (expand-file-name "~/.sbclrc"))))

     (init-dwim-cl--make
      "Open Quicklisp local-projects" "Browse ~/quicklisp/local-projects" 23
      (lambda () (dired (expand-file-name "~/quicklisp/local-projects/")))
      :needs nil :category cat :confidence 'low
      :predicate (lambda () (file-directory-p (expand-file-name "~/quicklisp/local-projects/"))))

     (init-dwim-cl--make
      "Open ASDF source registry config" "Browse ~/.config/common-lisp/source-registry.conf.d" 21
      (lambda ()
        (dired (expand-file-name "~/.config/common-lisp/")))
      :needs nil :category cat :confidence 'low
      :predicate (lambda () (file-directory-p (expand-file-name "~/.config/common-lisp/")))))))

;;;; 4. The provider

(defun init-dwim-common-lisp-provider ()
  "Return actions for Common Lisp buffers via SLY, ASDF and Quicklisp.
Which groups of actions are offered depends on the kind of buffer: Lisp
source, SLY REPL, SLY debugger, inspector, xref list or trace dialog."
  (when (init-dwim-cl--any-context-p)
    (append
     (init-dwim-cl--lifecycle-actions)
     (when (init-dwim-cl--lisp-p)
       (append (init-dwim-cl--eval-actions)
               (init-dwim-cl--compile-actions)
               (init-dwim-cl--navigation-actions)
               (init-dwim-cl--test-actions)
               (init-dwim-cl--edit-actions)
               (init-dwim-cl--structural-actions)
               (init-dwim-cl--template-actions)
               (init-dwim-cl--project-actions)))
     (when (or (init-dwim-cl--lisp-p) (init-dwim-cl--repl-p))
       (append (init-dwim-cl--doc-actions)
               (init-dwim-cl--inspect-actions)
               (init-dwim-cl--runtime-actions)
               (init-dwim-cl--repl-control-actions)
               (init-dwim-cl--system-actions)))
     (when (init-dwim-cl--repl-p) (init-dwim-cl--repl-actions))
     (when (init-dwim-cl--debugger-p) (init-dwim-cl--debugger-actions))
     (when (init-dwim-cl--inspector-p) (init-dwim-cl--inspector-actions))
     (when (init-dwim-cl--xref-p) (init-dwim-cl--xref-actions))
     (when (init-dwim-cl--trace-p) (init-dwim-cl--trace-dialog-actions)))))

;;; ── Rust ─────────────────────────────────────────────────────────────────

(defun init-dwim-rust-provider ()
  "Return actions for Rust buffers."
  (when (init-dwim--rust-mode-p)
    (list
     (init-dwim-make-action
      :title "cargo run"
      :description "Build and run the current Cargo project"
      :category "Rust"
      :priority 95
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo run")))

     (init-dwim-make-action
      :title "cargo build"
      :description "Compile the current Cargo project"
      :category "Rust"
      :priority 90
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo build")))

     (init-dwim-make-action
      :title "cargo test"
      :description "Run the project's test suite"
      :category "Rust"
      :priority 88
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo test")))

     (init-dwim-make-action
      :title "cargo check"
      :description "Check for errors without producing an executable"
      :category "Rust"
      :priority 86
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo check")))

     (init-dwim-make-action
      :title "cargo clippy"
      :description "Run the Clippy linter"
      :category "Rust"
      :priority 82
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo clippy")))

     (init-dwim-make-action
      :title "cargo fmt"
      :description "Format Rust source with rustfmt"
      :category "Rust"
      :priority 80
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo fmt")))

     (init-dwim-make-action
      :title "cargo doc --open"
      :description "Build and open documentation in the browser"
      :category "Rust"
      :priority 70
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo doc --open" t)))

     (init-dwim-make-action
      :title "cargo add dependency"
      :description "Add a crate dependency via cargo add"
      :category "Rust"
      :priority 65
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda ()
                (let ((crate (read-string "Crate name: ")))
                  (init-dwim--run-in-project
                   (format "cargo add %s" (shell-quote-argument crate))))))

     (init-dwim-make-action
      :title "cargo bench"
      :description "Run benchmarks for the current Cargo project"
      :category "Rust"
      :priority 58
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo bench")))

     (init-dwim-make-action
      :title "cargo fix"
      :description "Automatically apply compiler-suggested fixes"
      :category "Rust"
      :priority 56
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo fix --allow-dirty")))

     (init-dwim-make-action
      :title "cargo publish (dry-run)"
      :description "Simulate publishing the crate to crates.io"
      :category "Rust"
      :priority 40
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo publish --dry-run")))
     
     (init-dwim-make-action
      :title "cargo update"
      :description "Update all dependencies to latest compatible versions"
      :category "Rust"
      :priority 60
      :predicate (lambda () (executable-find "cargo"))
      :action (lambda () (init-dwim--run-in-project "cargo update"))))))

;;; ── Go ───────────────────────────────────────────────────────────────────

(defun init-dwim-go-provider ()
  "Return actions for Go buffers."
  (when (init-dwim--go-mode-p)
    (list
     (init-dwim-make-action
      :title "go run ."
      :description "Build and run the current Go package"
      :category "Go"
      :priority 95
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go run .")))

     (init-dwim-make-action
      :title "go build ."
      :description "Compile the current Go package"
      :category "Go"
      :priority 90
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go build .")))

     (init-dwim-make-action
      :title "go test ./..."
      :description "Run all tests in the project"
      :category "Go"
      :priority 88
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go test ./...")))

     (init-dwim-make-action
      :title "go vet ./..."
      :description "Run the Go vet static analyser"
      :category "Go"
      :priority 84
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go vet ./...")))

     (init-dwim-make-action
      :title "go mod tidy"
      :description "Add missing and remove unused Go module dependencies"
      :category "Go"
      :priority 80
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go mod tidy")))

     (init-dwim-make-action
      :title "go mod download"
      :description "Download all Go module dependencies"
      :category "Go"
      :priority 75
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go mod download")))

     (init-dwim-make-action
      :title "go generate ./..."
      :description "Run go generate across the entire project"
      :category "Go"
      :priority 70
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go generate ./...")))

     (init-dwim-make-action
      :title "go install ./..."
      :description "Compile and install the current Go project"
      :category "Go"
      :priority 65
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go install ./...")))

     (init-dwim-make-action
      :title "go clean"
      :description "Remove object files and cached build artifacts"
      :category "Go"
      :priority 60
      :predicate (lambda () (executable-find "go"))
      :action (lambda () (init-dwim--run-in-project "go clean")))

     (init-dwim-make-action
      :title "Add Go import"
      :description "Add an import path to the current file's import block"
      :category "Go"
      :priority 78
      :predicate (lambda ()
                   (and (init-dwim--go-mode-p)
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (let ((pkg (read-string "Import path: ")))
                  (save-excursion
                    (goto-char (point-min))
                    (if (re-search-forward "^import (" nil t)
                        (progn (forward-line 1)
                               (insert (format "\t\"%s\"\n" pkg)))
                      (goto-char (point-min))
                      (re-search-forward "^package " nil t)
                      (end-of-line)
                      (insert (format "\n\nimport \"%s\"" pkg)))))))
     
     (init-dwim-make-action
      :title "Format buffer (gofmt)"
      :description "Format the current Go file using gofmt"
      :category "Go"
      :priority 82
      :predicate (lambda ()
                   (and (init-dwim--buffer-file-p)
                        (or (executable-find "gofmt")
                            (fboundp 'apheleia-format-buffer))))
      :action (lambda ()
                (cond
                 ((fboundp 'apheleia-format-buffer) (apheleia-format-buffer))
                 ((executable-find "gofmt")
                  (shell-command-on-region
                   (point-min) (point-max) "gofmt" nil t))))))))

;;; ── TypeScript ───────────────────────────────────────────────────────────

(defun init-dwim-typescript-provider ()
  "Return actions for TypeScript buffers."
  (when (init-dwim--typescript-mode-p)
    (list
     (init-dwim-make-action
      :title "Type-check (tsc --noEmit)"
      :description "Run the TypeScript compiler in check-only mode"
      :category "TypeScript"
      :priority 92
      :predicate (lambda () (executable-find "tsc"))
      :action (lambda () (init-dwim--run-in-project "tsc --noEmit")))

     (init-dwim-make-action
      :title "Run file with ts-node"
      :description "Execute the current TypeScript file with ts-node"
      :category "TypeScript"
      :priority 88
      :predicate (lambda ()
                   (and (executable-find "ts-node")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "ts-node %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Run tests"
      :description "Run the project's test suite (jest or vitest)"
      :category "TypeScript"
      :priority 86
      :predicate (lambda ()
                   (or (executable-find "jest")
                       (executable-find "vitest")
                       (init-dwim-extra--project-has-file-p "package.json")))
      :action (lambda ()
                (cond
                 ((executable-find "vitest")
                  (init-dwim--run-in-project "npx vitest run"))
                 (t
                  (init-dwim--run-in-project "npx jest")))))

     (init-dwim-extra--make-prettier-action "TypeScript" 86)

     (init-dwim-make-action
      :title "Add type annotation"
      :description "Prompt for and insert a TypeScript type at point"
      :category "TypeScript"
      :priority 70
      :action (lambda ()
                (let ((type (read-string "Type annotation: ")))
                  (insert (format ": %s" type)))))

     (init-dwim-make-action
      :title "Add 'as const'"
      :description "Append 'as const' after the expression at point"
      :category "TypeScript"
      :priority 65
      :action (lambda () (insert " as const")))

     (init-dwim-make-action
      :title "Run with tsx"
      :description "Execute the current TypeScript file with tsx"
      :category "TypeScript"
      :priority 86
      :predicate (lambda ()
                   (and (executable-find "tsx")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "tsx %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Toggle @ts-nocheck"
      :description "Insert or remove a @ts-nocheck comment at the top of the file"
      :category "TypeScript"
      :priority 55
      :action (lambda ()
                (save-excursion
                  (goto-char (point-min))
                  (if (re-search-forward "// @ts-nocheck" (line-end-position 3) t)
                      (progn (beginning-of-line) (kill-line 1)
                             (message "Removed @ts-nocheck"))
                    (goto-char (point-min))
                    (insert "// @ts-nocheck\n")
                    (message "Added @ts-nocheck")))))
     
     (init-dwim-make-action
      :title "Toggle strict null comment"
      :description "Insert or remove // @ts-strict-null comment"
      :category "TypeScript"
      :priority 60
      :action (lambda ()
                (save-excursion
                  (goto-char (point-min))
                  (if (re-search-forward "// @ts-strict-null" nil t)
                      (progn (beginning-of-line)
                             (kill-line 1)
                             (message "Removed @ts-strict-null"))
                    (goto-char (point-min))
                    (insert "// @ts-strict-null\n")
                    (message "Added @ts-strict-null"))))))))

;;; ── JavaScript ───────────────────────────────────────────────────────────

(defun init-dwim-javascript-provider ()
  "Return actions for JavaScript buffers."
  (when (init-dwim--javascript-mode-p)
    (list
     (init-dwim-make-action
      :title "Run file with node"
      :description "Execute the current JavaScript file with node"
      :category "JavaScript"
      :priority 92
      :predicate (lambda ()
                   (and (executable-find "node")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "node %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "ESLint fix"
      :description "Auto-fix ESLint issues in the current file"
      :category "JavaScript"
      :priority 88
      :predicate (lambda ()
                   (and (executable-find "eslint")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "eslint --fix %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-extra--make-prettier-action "JavaScript" 84)

     (init-dwim-make-action
      :title "Run jest tests"
      :description "Run jest tests for the current project"
      :category "JavaScript"
      :priority 82
      :predicate (lambda ()
                   (or (executable-find "jest")
                       (init-dwim-extra--project-has-file-p "package.json")))
      :action (lambda ()
                (init-dwim--run-in-project "npx jest")))

     (init-dwim-make-action
      :title "Insert console.log"
      :description "Insert a console.log for the symbol at point"
      :category "JavaScript"
      :priority 75
      :action (lambda ()
                (let ((sym (or (init-dwim--symbol-string) "")))
                  (end-of-line)
                  (newline-and-indent)
                  (insert (format "console.log('%s:', %s);" sym sym)))))

     (init-dwim-make-action
      :title "Insert debugger"
      :description "Insert a debugger statement at point"
      :category "JavaScript"
      :priority 70
      :action (lambda ()
                (end-of-line)
                (newline-and-indent)
                (insert "debugger;")))

     (init-dwim-make-action
      :title "Run file with bun"
      :description "Execute the current JavaScript file with Bun"
      :category "JavaScript"
      :priority 90
      :predicate (lambda ()
                   (and (executable-find "bun")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "bun run %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Insert async/await wrapper"
      :description "Wrap the region or current line in an async IIFE"
      :category "JavaScript"
      :priority 60
      :action (lambda ()
                (if (use-region-p)
                    (let ((text (buffer-substring-no-properties
                                 (region-beginning) (region-end))))
                      (delete-region (region-beginning) (region-end))
                      (insert (format "(async () => {\n%s\n})();" text)))
                  (end-of-line)
                  (newline-and-indent)
                  (insert "(async () => {\n  \n})();"))))

     (init-dwim-make-action
      :title "Insert try/catch block"
      :description "Wrap the region in a try/catch block"
      :category "JavaScript"
      :priority 58
      :action (lambda ()
                (if (use-region-p)
                    (let ((text (buffer-substring-no-properties
                                 (region-beginning) (region-end))))
                      (delete-region (region-beginning) (region-end))
                      (insert (format "try {\n%s\n} catch (err) {\n  console.error(err);\n}" text)))
                  (insert "try {\n  \n} catch (err) {\n  console.error(err);\n}"))))
     
     (init-dwim-make-action
      :title "Convert require → import"
      :description "Convert a CommonJS require on the current line to ESM import"
      :category "JavaScript"
      :priority 65
      :action (lambda ()
                (save-excursion
                  (beginning-of-line)
                  (when (re-search-forward
                         "const \\(\\w+\\) = require(\\(['\"]\\)\\([^'\"]+\\)\\2);"
                         (line-end-position) t)
                    (let ((name (match-string 1))
                          (path (match-string 3)))
                      (replace-match
                       (format "import %s from '%s';" name path))))))))))

;;; ── Ruby ─────────────────────────────────────────────────────────────────

(defun init-dwim-ruby-provider ()
  "Return actions for Ruby buffers."
  (when (init-dwim--ruby-mode-p)
    (list
     (init-dwim-make-action
      :title "Run file with ruby"
      :description "Execute the current Ruby file"
      :category "Ruby"
      :priority 95
      :predicate (lambda ()
                   (and (executable-find "ruby")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "ruby %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Run RSpec for current file"
      :description "Run RSpec on the current file"
      :category "Ruby"
      :priority 92
      :predicate (lambda ()
                   (and (executable-find "rspec")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "bundle exec rspec %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Run nearest RSpec example"
      :description "Run the RSpec example closest to point"
      :category "Ruby"
      :priority 90
      :predicate (lambda ()
                   (and (executable-find "rspec")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "bundle exec rspec %s:%d"
                                 (shell-quote-argument (buffer-file-name))
                                 (line-number-at-pos)))))

     (init-dwim-make-action
      :title "Run full RSpec suite"
      :description "Run the entire RSpec test suite"
      :category "Ruby"
      :priority 85
      :predicate (lambda () (executable-find "rspec"))
      :action (lambda ()
                (init-dwim--run-in-project "bundle exec rspec")))

     (init-dwim-make-action
      :title "Run rubocop on file"
      :description "Lint the current file with RuboCop"
      :category "Ruby"
      :priority 80
      :predicate (lambda ()
                   (and (executable-find "rubocop")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "rubocop %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Run rubocop --autocorrect"
      :description "Auto-fix safe RuboCop offenses in the current file"
      :category "Ruby"
      :priority 78
      :predicate (lambda ()
                   (and (executable-find "rubocop")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "rubocop --autocorrect %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Start Ruby REPL (inf-ruby)"
      :description "Open an inferior Ruby REPL"
      :category "Ruby"
      :priority 72
      :predicate (lambda () (fboundp 'inf-ruby))
      :action (lambda () (inf-ruby)))

     (init-dwim-make-action
      :title "Send buffer to Ruby REPL"
      :description "Send the entire buffer to an inf-ruby process"
      :category "Ruby"
      :priority 70
      :predicate (lambda () (fboundp 'ruby-send-buffer))
      :action (lambda () (ruby-send-buffer)))

     (init-dwim-make-action
      :title "Send region to Ruby REPL"
      :description "Send the active region to an inf-ruby process"
      :category "Ruby"
      :priority 68
      :predicate (lambda ()
                   (and (fboundp 'ruby-send-region)
                        (use-region-p)))
      :action (lambda ()
                (ruby-send-region (region-beginning) (region-end))))

     (init-dwim-make-action
      :title "Insert binding.pry breakpoint"
      :description "Insert a pry debugger breakpoint at point"
      :category "Ruby"
      :priority 65
      :action (lambda ()
                (end-of-line)
                (newline-and-indent)
                (insert "binding.pry"))))))

;;; ── Shell script ──────────────────────────────────────────────────────────

(defun init-dwim-sh-provider ()
  "Return actions for shell-script buffers (sh-mode, `bash-ts-mode')."
  (when (init-dwim--sh-mode-p)
    (list
     (init-dwim-make-action
      :title "Run script with bash"
      :description "Execute the current script with bash"
      :category "ShellScript"
      :priority 95
      :predicate (lambda ()
                   (and (executable-find "bash")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "bash %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Run script with sh"
      :description "Execute the current script with /bin/sh"
      :category "ShellScript"
      :priority 92
      :predicate (lambda ()
                   (and (executable-find "sh")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "sh %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Lint with shellcheck"
      :description "Run ShellCheck static analysis on the current file"
      :category "ShellScript"
      :priority 88
      :predicate (lambda ()
                   (and (executable-find "shellcheck")
                        (init-dwim--buffer-file-p)))
      :action (lambda ()
                (compile (format "shellcheck %s"
                                 (shell-quote-argument (buffer-file-name))))))

     (init-dwim-make-action
      :title "Insert strict mode header"
      :description "Insert 'set -euo pipefail' at the top of the script"
      :category "ShellScript"
      :priority 75
      :action (lambda ()
                (save-excursion
                  (goto-char (point-min))
                  (when (looking-at "#!")
                    (forward-line 1))
                  (insert "\nset -euo pipefail\n"))))

     (init-dwim-make-action
      :title "Send to eshell for testing"
      :description "Send the current line or region to eshell"
      :category "ShellScript"
      :priority 65
      :predicate (lambda () (fboundp 'eshell))
      :action (lambda ()
                (let ((cmd (if (use-region-p)
                               (buffer-substring-no-properties
                                (region-beginning) (region-end))
                             (thing-at-point 'line t))))
                  (eshell)
                  (with-current-buffer "*eshell*"
                    (insert (string-trim cmd))
                    (eshell-send-input))))))))


;;; ── SQL ───────────────────────────────────────────────────────────────────

(defun init-dwim-sql-provider ()
  "Actions for SQL buffers: sessions, sending statements and inspecting tables."
  (when (derived-mode-p 'sql-mode)
    (let* ((bounds (init-dwim--region-bounds))
           (actions nil))
      (push
       (init-dwim-make-action
        :title "Connect to database"
        :description "Start a SQL session from one of the saved connections"
        :category "SQL"
        :priority 95
        :predicate (lambda () (commandp 'sql-connect))
        :action (lambda () (call-interactively #'sql-connect)))
       actions)

      (when bounds
        (push
         (init-dwim-make-action
          :title "Send region to SQL session"
          :description "Run the selected statements in the SQL session"
          :category "SQL"
          :priority 94
          :predicate (lambda () (fboundp 'sql-send-region))
          :action (lambda () (sql-send-region (car bounds) (cdr bounds))))
         actions))

      (push
       (init-dwim-make-action
        :title "Send statement at point"
        :description "Run the statement around point in the SQL session"
        :category "SQL"
        :priority 92
        :predicate (lambda () (commandp 'sql-send-paragraph))
        :action (lambda () (call-interactively #'sql-send-paragraph)))
       actions)

      (push
       (init-dwim-make-action
        :title "Send buffer to SQL session"
        :description "Run the whole buffer in the SQL session"
        :category "SQL"
        :priority 85
        :predicate (lambda () (commandp 'sql-send-buffer))
        :action (lambda () (call-interactively #'sql-send-buffer)))
       actions)

      (push
       (init-dwim-make-action
        :title "List database objects"
        :description "List the tables, views and other objects of the database"
        :category "SQL"
        :priority 72
        :predicate (lambda () (commandp 'sql-list-all))
        :action (lambda () (call-interactively #'sql-list-all)))
       actions)

      (push
       (init-dwim-make-action
        :title "Describe table"
        :description "Show the columns of a table, defaulting to the name at point"
        :category "SQL"
        :priority 71
        :predicate (lambda () (commandp 'sql-list-table))
        :action (lambda () (call-interactively #'sql-list-table)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show SQL session buffer"
        :description "Switch to the buffer of the SQL session"
        :category "SQL"
        :priority 70
        :predicate (lambda () (commandp 'sql-show-sqli-buffer))
        :action (lambda () (call-interactively #'sql-show-sqli-buffer)))
       actions)

      (push
       (init-dwim-make-action
        :title "Select SQL session buffer"
        :description "Choose which session this buffer sends its statements to"
        :category "SQL"
        :priority 60
        :predicate (lambda () (commandp 'sql-set-sqli-buffer))
        :action (lambda () (call-interactively #'sql-set-sqli-buffer)))
       actions)

      (push
       (init-dwim-make-action
        :title "Change SQL dialect"
        :description "Set the database product used for highlighting and sessions"
        :category "SQL"
        :priority 55
        :predicate (lambda () (commandp 'sql-set-product))
        :action (lambda () (call-interactively #'sql-set-product)))
       actions)
      actions)))

;;; ── EWW browser ───────────────────────────────────────────────────────────

(defun init-dwim-eww-provider ()
  "Return actions for EWW browser buffers."
  (when (init-dwim--eww-buffer-p)
    (list
     (init-dwim-make-action
      :title "EWW reload page"
      :description "Reload the current EWW page"
      :category "EWW"
      :priority 90
      :predicate (lambda () (fboundp 'eww-reload))
      :action (lambda () (eww-reload)))

     (init-dwim-make-action
      :title "EWW copy current URL"
      :description "Copy the URL of the current EWW page to the kill ring"
      :category "EWW"
      :priority 88
      :predicate (lambda () (fboundp 'eww-current-url))
      :action (lambda ()
                (let ((url (eww-current-url)))
                  (kill-new url)
                  (message "Copied: %s" url))))

     (init-dwim-make-action
      :title "Open in external browser"
      :description "Open the current EWW URL in the system browser"
      :category "EWW"
      :priority 85
      :predicate (lambda () (fboundp 'eww-current-url))
      :action (lambda ()
                (browse-url (eww-current-url))))

     (init-dwim-make-action
      :title "EWW back"
      :description "Go back in EWW browsing history"
      :category "EWW"
      :priority 82
      :predicate (lambda () (fboundp 'eww-back-url))
      :action (lambda () (eww-back-url)))

     (init-dwim-make-action
      :title "EWW forward"
      :description "Go forward in EWW browsing history"
      :category "EWW"
      :priority 80
      :predicate (lambda () (fboundp 'eww-forward-url))
      :action (lambda () (eww-forward-url)))

     (init-dwim-make-action
      :title "EWW toggle readable mode"
      :description "Switch EWW to/from readable article view"
      :category "EWW"
      :priority 75
      :predicate (lambda () (fboundp 'eww-readable))
      :action (lambda () (eww-readable)))

     (init-dwim-make-action
      :title "EWW bookmark current page"
      :description "Add the current EWW page to EWW bookmarks"
      :category "EWW"
      :priority 70
      :predicate (lambda () (fboundp 'eww-add-bookmark))
      :action (lambda () (eww-add-bookmark)))

     (init-dwim-make-action
      :title "EWW save as Org link note"
      :description "Capture the current page as an Org note with a link"
      :category "EWW"
      :priority 65
      :predicate (lambda ()
                   (and (fboundp 'eww-current-url)
                        (fboundp 'init-dwim-extra--append-org-note)))
      :action (lambda ()
                (let* ((url (eww-current-url))
                       (title (plist-get eww-data :title))
                       (heading (format "[[%s][%s]]" url (or title url))))
                  (init-dwim-extra--append-org-note heading nil)
                  (message "Saved: %s" (or title url)))))

     (init-dwim-make-action
      :title "Open URL from EWW in new buffer"
      :description "Prompt for a URL and open it in a new EWW buffer"
      :category "EWW"
      :priority 55
      :predicate (lambda () (fboundp 'eww))
      :action (lambda ()
                (let ((url (read-string "URL: ")))
                  (eww url t)))))))

;;; ── Image viewer ──────────────────────────────────────────────────────────

(defun init-dwim-image-provider ()
  "Return actions for image buffers (image-mode)."
  (when (init-dwim--image-buffer-p)
    (list
     (init-dwim-make-action
      :title "Zoom image in"
      :description "Increase the displayed image size"
      :category "Image"
      :priority 90
      :predicate (lambda () (fboundp 'image-increase-size))
      :action (lambda () (image-increase-size 2)))

     (init-dwim-make-action
      :title "Zoom image out"
      :description "Decrease the displayed image size"
      :category "Image"
      :priority 88
      :predicate (lambda () (fboundp 'image-decrease-size))
      :action (lambda () (image-decrease-size 2)))

     (init-dwim-make-action
      :title "Fit image to window"
      :description "Scale the image to fit the current window"
      :category "Image"
      :priority 85
      :predicate (lambda () (fboundp 'image-fit-to-window))
      :action (lambda () (image-fit-to-window)))

     (init-dwim-make-action
      :title "Reset image size"
      :description "Show image at its original (100%) size"
      :category "Image"
      :priority 82
      :predicate (lambda () (fboundp 'image-transform-reset-to-original))
      :action (lambda () (image-transform-reset-to-original)))

     (init-dwim-make-action
      :title "Rotate image clockwise"
      :description "Rotate the image 90° clockwise"
      :category "Image"
      :priority 75
      :predicate (lambda () (fboundp 'image-rotate))
      :action (lambda () (image-rotate)))

     (init-dwim-make-action
      :title "Rotate image counter-clockwise"
      :description "Rotate the image 90° counter-clockwise"
      :category "Image"
      :priority 73
      :predicate (lambda () (fboundp 'image-rotate))
      :action (lambda () (image-rotate -1)))

     (init-dwim-make-action
      :title "Copy image file path"
      :description "Copy the path of the displayed image file"
      :category "Image"
      :priority 68
      :predicate (lambda () (buffer-file-name))
      :action (lambda ()
                (kill-new (buffer-file-name))
                (message "Copied: %s" (buffer-file-name))))

     (init-dwim-make-action
      :title "Open image externally"
      :description "Open the image in the system's default image viewer"
      :category "Image"
      :priority 65
      :predicate (lambda () (buffer-file-name))
      :action (lambda ()
                (init-dwim--open-externally (buffer-file-name))))

     (init-dwim-make-action
      :title "Show image metadata"
      :description "Display EXIF/image attributes in the minibuffer"
      :category "Image"
      :priority 60
      :predicate (lambda ()
                   (and (buffer-file-name)
                        (fboundp 'image-get-display-property)))
      :action (lambda ()
                (let ((img (image-get-display-property)))
                  (if img
                      (message "%S" (cdr img))
                    (message "No image display property found"))))))))

;;; ── Info reader ───────────────────────────────────────────────────────────

(defun init-dwim-info-provider ()
  "Return actions for Info documentation buffers."
  (when (init-dwim--info-buffer-p)
    (list
     (init-dwim-make-action
      :title "Info follow link at point"
      :description "Follow the cross-reference or menu item at point"
      :category "Info"
      :priority 95
      :predicate (lambda () (fboundp 'Info-follow-nearest-node))
      :action (lambda () (Info-follow-nearest-node)))

     (init-dwim-make-action
      :title "Info go to node by name"
      :description "Jump to a named Info node"
      :category "Info"
      :priority 88
      :predicate (lambda () (fboundp 'Info-goto-node))
      :action (lambda () (call-interactively #'Info-goto-node)))

     (init-dwim-make-action
      :title "Info copy node name"
      :description "Copy the current node name to the kill ring"
      :category "Info"
      :priority 85
      :action (lambda ()
                (when-let ((node (concat "(" Info-current-file ")"
                                         Info-current-node)))
                  (kill-new node)
                  (message "Copied: %s" node))))

     (init-dwim-make-action
      :title "Info search in manual"
      :description "Search for a string in the current Info manual"
      :category "Info"
      :priority 82
      :predicate (lambda () (fboundp 'Info-search))
      :action (lambda () (call-interactively #'Info-search)))

     (init-dwim-make-action
      :title "Info go up"
      :description "Go to the parent node of the current node"
      :category "Info"
      :priority 78
      :predicate (lambda () (fboundp 'Info-up))
      :action (lambda () (Info-up)))

     (init-dwim-make-action
      :title "Info table of contents"
      :description "Go to the top/contents node of the current manual"
      :category "Info"
      :priority 75
      :predicate (lambda () (fboundp 'Info-top-node))
      :action (lambda () (Info-top-node)))

     (init-dwim-make-action
      :title "Info next node"
      :description "Move to the next node"
      :category "Info"
      :priority 72
      :predicate (lambda () (fboundp 'Info-next))
      :action (lambda () (Info-next)))

     (init-dwim-make-action
      :title "Info previous node"
      :description "Move to the previous node"
      :category "Info"
      :priority 70
      :predicate (lambda () (fboundp 'Info-prev))
      :action (lambda () (Info-prev)))

     (init-dwim-make-action
      :title "Info lookup symbol at point"
      :description "Open Info documentation for the symbol at point"
      :category "Info"
      :priority 68
      :predicate (lambda () (fboundp 'info-lookup-symbol))
      :action (lambda ()
                (let ((sym (init-dwim--symbol-string)))
                  (if sym
                      (info-lookup-symbol (intern sym))
                    (call-interactively #'info-lookup-symbol)))))

     (init-dwim-make-action
      :title "Open Elisp manual"
      :description "Jump to the top of the Emacs Lisp reference manual"
      :category "Info"
      :priority 53
      :predicate (lambda () (fboundp 'info))
      :action (lambda () (info "(elisp)"))))))

;;; ── DAP debugger ──────────────────────────────────────────────────────────

(defun init-dwim-dap-provider ()
  "Return actions for DAP (Debug Adapter Protocol) debug sessions."
  (when (featurep 'dap-mode)
    (list
     (init-dwim-make-action
      :title "DAP start debug session"
      :description "Launch a DAP debug session (prompts for configuration)"
      :category "DAP"
      :priority 100
      :predicate (lambda () (fboundp 'dap-debug))
      :action (lambda () (call-interactively #'dap-debug)))

     (init-dwim-make-action
      :title "DAP continue"
      :description "Continue execution in the active debug session"
      :category "DAP"
      :priority 95
      :predicate (lambda ()
                   (and (fboundp 'dap-continue)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-continue nil)))

     (init-dwim-make-action
      :title "DAP step over"
      :description "Step over the current expression"
      :category "DAP"
      :priority 93
      :predicate (lambda ()
                   (and (fboundp 'dap-next)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-next nil)))

     (init-dwim-make-action
      :title "DAP step in"
      :description "Step into the call at point"
      :category "DAP"
      :priority 91
      :predicate (lambda ()
                   (and (fboundp 'dap-step-in)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-step-in nil)))

     (init-dwim-make-action
      :title "DAP step out"
      :description "Step out of the current function"
      :category "DAP"
      :priority 89
      :predicate (lambda ()
                   (and (fboundp 'dap-step-out)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-step-out nil)))

     (init-dwim-make-action
      :title "DAP restart session"
      :description "Restart the active debug session"
      :category "DAP"
      :priority 80
      :predicate (lambda ()
                   (and (fboundp 'dap-restart-frame)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-restart-frame nil)))

     (init-dwim-make-action
      :title "DAP terminate session"
      :description "Stop the active debug session"
      :category "DAP"
      :priority 75
      :predicate (lambda ()
                   (and (fboundp 'dap-disconnect)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-disconnect nil)))

     (init-dwim-make-action
      :title "DAP show locals"
      :description "Display local variables for the current frame"
      :category "DAP"
      :priority 70
      :predicate (lambda ()
                   (and (fboundp 'dap-ui-locals)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (dap-ui-locals)))

     (init-dwim-make-action
      :title "DAP list breakpoints"
      :description "Show all breakpoints in the DAP breakpoints buffer"
      :category "DAP"
      :priority 65
      :predicate (lambda () (fboundp 'dap-ui-breakpoints))
      :action (lambda () (dap-ui-breakpoints)))

     (init-dwim-make-action
      :title "DAP remove all breakpoints"
      :description "Clear every breakpoint from the current session"
      :category "DAP"
      :priority 60
      :predicate (lambda () (fboundp 'dap-breakpoint-delete-all))
      :action (lambda () (dap-breakpoint-delete-all)))

     (init-dwim-make-action
      :title "DAP evaluate expression"
      :description "Evaluate an expression in the current debug context"
      :category "DAP"
      :priority 55
      :predicate (lambda ()
                   (and (fboundp 'dap-eval-thing-at-point)
                        (init-dwim--dap-session-active-p)))
      :action (lambda () (call-interactively #'dap-eval-thing-at-point))))))

;;; ── Occur results ─────────────────────────────────────────────────────────

(defun init-dwim-occur-provider ()
  "Return actions for Occur results buffers."
  (when (init-dwim--occur-buffer-p)
    (list
     (init-dwim-make-action
      :title "Jump to occurrence"
      :description "Visit the source location of the match at point"
      :category "Occur"
      :priority 100
      :predicate (lambda () (fboundp 'occur-mode-goto-occurrence))
      :action (lambda () (occur-mode-goto-occurrence)))

     (init-dwim-make-action
      :title "Next occurrence"
      :description "Move to the next match in the Occur buffer"
      :category "Occur"
      :priority 90
      :predicate (lambda () (fboundp 'occur-next))
      :action (lambda () (occur-next 1)))

     (init-dwim-make-action
      :title "Previous occurrence"
      :description "Move to the previous match in the Occur buffer"
      :category "Occur"
      :priority 88
      :predicate (lambda () (fboundp 'occur-prev))
      :action (lambda () (occur-prev 1)))

     (init-dwim-make-action
      :title "Edit occurrences (occur-edit-mode)"
      :description "Make the Occur buffer directly editable"
      :category "Occur"
      :priority 82
      :predicate (lambda () (fboundp 'occur-edit-mode))
      :action (lambda () (occur-edit-mode)))

     (init-dwim-make-action
      :title "Copy all matches to kill ring"
      :description "Copy the text of every Occur match"
      :category "Occur"
      :priority 75
      :action (lambda ()
                (let ((matches '()))
                  (save-excursion
                    (goto-char (point-min))
                    (while (not (eobp))
                      (let ((line (buffer-substring-no-properties
                                   (line-beginning-position)
                                   (line-end-position))))
                        (unless (string-match-p "^\\s-*[0-9]+ match" line)
                          (push line matches)))
                      (forward-line 1)))
                  (kill-new (string-join (nreverse matches) "\n"))
                  (message "Copied %d lines" (length matches)))))

     (init-dwim-make-action
      :title "Re-run Occur query"
      :description "Prompt for a new pattern and refresh the Occur buffer"
      :category "Occur"
      :priority 65
      :predicate (lambda () (fboundp 'revert-buffer))
      :action (lambda () (revert-buffer))))))

;;; ── Man / WoMan pages ─────────────────────────────────────────────────────

(defun init-dwim-man-provider ()
  "Return actions for Man and WoMan documentation buffers."
  (when (init-dwim--man-buffer-p)
    (list
     (init-dwim-make-action
      :title "Man page for symbol at point"
      :description "Open the man page for the word at point"
      :category "Man"
      :priority 95
      :predicate (lambda () (fboundp 'man))
      :action (lambda ()
                (let ((sym (or (init-dwim--symbol-string)
                               (read-string "Man page: "))))
                  (man sym))))

     (init-dwim-make-action
      :title "Copy current section"
      :description "Copy the text of the current man page section"
      :category "Man"
      :priority 85
      :action (lambda ()
                (save-excursion
                  (let ((beg (progn
                               (re-search-backward "^[A-Z]" nil t)
                               (point)))
                        (end (progn
                               (forward-line 1)
                               (or (re-search-forward "^[A-Z]" nil t)
                                   (point-max)))))
                    (kill-new (buffer-substring-no-properties beg end))
                    (message "Section copied")))))

     (init-dwim-make-action
      :title "Go to section"
      :description "Jump to a section of the man page by name"
      :category "Man"
      :priority 75
      :action (lambda ()
                (let ((section (read-string "Section name: ")))
                  (goto-char (point-min))
                  (if (re-search-forward (concat "^" (regexp-quote section)) nil t)
                      (beginning-of-line)
                    (user-error "Section not found: %s" section)))))

     (init-dwim-make-action
      :title "Copy man page to kill ring"
      :description "Copy the full text of this man page"
      :category "Man"
      :priority 65
      :action (lambda ()
                (kill-new (buffer-substring-no-properties (point-min) (point-max)))
                (message "Man page copied")))

     (init-dwim-make-action
      :title "Open with WoMan"
      :description "Re-open the same page using WoMan"
      :category "Man"
      :priority 55
      :predicate (lambda () (fboundp 'woman))
      :action (lambda ()
                (let ((page (or (thing-at-point 'word t)
                                (read-string "WoMan page: "))))
                  (woman page)))))))

;;; ── Org-table ─────────────────────────────────────────────────────────────

(defun init-dwim-org-table-provider ()
  "Return actions for Org tables."
  (when (and (derived-mode-p 'org-mode)
             (org-at-table-p))
    (list
     (init-dwim-make-action
      :title "Recalculate table"
      :description "Recompute all formula cells in this table"
      :category "OrgTable"
      :priority 95
      :predicate (lambda () (fboundp 'org-table-recalculate))
      :action (lambda () (org-table-recalculate t)))

     (init-dwim-make-action
      :title "Recalculate all tables"
      :description "Recompute all Org tables in the buffer"
      :category "OrgTable"
      :priority 80
      :predicate (lambda () (fboundp 'org-table-recalculate-buffer-tables))
      :action (lambda () (org-table-recalculate-buffer-tables)))

     (init-dwim-make-action
      :title "Sort column ascending"
      :description "Sort the table rows by the current column (A→Z / 0→9)"
      :category "OrgTable"
      :priority 85
      :predicate (lambda () (fboundp 'org-table-sort-lines))
      :action (lambda () (org-table-sort-lines nil ?a)))

     (init-dwim-make-action
      :title "Sort column descending"
      :description "Sort the table rows by the current column (Z→A / 9→0)"
      :category "OrgTable"
      :priority 83
      :predicate (lambda () (fboundp 'org-table-sort-lines))
      :action (lambda () (org-table-sort-lines nil ?A)))

     (init-dwim-make-action
      :title "Insert row"
      :description "Insert a new blank row at the current position"
      :category "OrgTable"
      :priority 78
      :predicate (lambda () (fboundp 'org-table-insert-row))
      :action (lambda () (org-table-insert-row)))

     (init-dwim-make-action
      :title "Insert column"
      :description "Insert a new blank column at the current position"
      :category "OrgTable"
      :priority 76
      :predicate (lambda () (fboundp 'org-table-insert-column))
      :action (lambda () (org-table-insert-column)))

     (init-dwim-make-action
      :title "Delete row"
      :description "Delete the current table row"
      :category "OrgTable"
      :priority 60
      :predicate (lambda () (fboundp 'org-table-kill-row))
      :action (lambda () (org-table-kill-row)))

     (init-dwim-make-action
      :title "Delete column"
      :description "Delete the current table column"
      :category "OrgTable"
      :priority 58
      :predicate (lambda () (fboundp 'org-table-delete-column))
      :action (lambda () (org-table-delete-column)))

     (init-dwim-make-action
      :title "Move column left"
      :description "Move the current Org table column one position to the left"
      :category "OrgTable"
      :priority 72
      :predicate (lambda () (fboundp 'org-table-move-column-left))
      :action (lambda () (org-table-move-column-left)))

     (init-dwim-make-action
      :title "Move column right"
      :description "Move the current Org table column one position to the right"
      :category "OrgTable"
      :priority 70
      :predicate (lambda () (fboundp 'org-table-move-column-right))
      :action (lambda () (org-table-move-column-right)))

     (init-dwim-make-action
      :title "Toggle formula debugger"
      :description "Enable or disable the Org table formula debugger"
      :category "OrgTable"
      :priority 52
      :predicate (lambda () (fboundp 'org-table-toggle-formula-debugger))
      :action (lambda () (org-table-toggle-formula-debugger)))

     (init-dwim-make-action
      :title "Open CSV export and display"
      :description "Export table to CSV and visit the file"
      :category "OrgTable"
      :priority 50
      :predicate (lambda () (fboundp 'org-table-export))
      :action (lambda ()
                (let ((file (make-temp-file "org-table-" nil ".csv")))
                  (org-table-export file "orgtbl-to-csv")
                  (find-file-other-window file))))
     
     (init-dwim-make-action
      :title "Export table to CSV"
      :description "Save this Org table as a CSV file"
      :category "OrgTable"
      :priority 55
      :predicate (lambda () (fboundp 'org-table-export))
      :action (lambda ()
                (let ((file (read-file-name "Export CSV to: " nil nil nil
                                            "table.csv")))
                  (org-table-export file "orgtbl-to-csv")))))))

;;; ── Org Babel ─────────────────────────────────────────────────────────────

(defun init-dwim-org-babel-provider ()
  "Return actions for Org Babel source blocks."
  (when (init-dwim--org-src-block-p)
    (list
     (init-dwim-make-action
      :title "Execute source block"
      :description "Evaluate the source block at point"
      :category "Babel"
      :priority 100
      :predicate (lambda () (fboundp 'org-babel-execute-src-block))
      :action (lambda () (org-babel-execute-src-block)))

     (init-dwim-make-action
      :title "Execute buffer source blocks"
      :description "Execute all source blocks in the buffer"
      :category "Babel"
      :priority 90
      :predicate (lambda () (fboundp 'org-babel-execute-buffer))
      :action (lambda () (org-babel-execute-buffer)))

     (init-dwim-make-action
      :title "Tangle file"
      :description "Extract all source blocks to their target files"
      :category "Babel"
      :priority 85
      :predicate (lambda () (fboundp 'org-babel-tangle))
      :action (lambda () (org-babel-tangle)))

     (init-dwim-make-action
      :title "Detangle file"
      :description "Propagate changes from tangled files back into the Org buffer"
      :category "Babel"
      :priority 75
      :predicate (lambda () (fboundp 'org-babel-detangle))
      :action (lambda () (org-babel-detangle)))

     (init-dwim-make-action
      :title "Edit source block in dedicated buffer"
      :description "Open the block at point in its native language buffer"
      :category "Babel"
      :priority 88
      :predicate (lambda () (fboundp 'org-edit-src-code))
      :action (lambda () (org-edit-src-code)))

     (init-dwim-make-action
      :title "Jump to named source block"
      :description "Prompt for a named block and jump to it"
      :category "Babel"
      :priority 70
      :predicate (lambda () (fboundp 'org-babel-goto-named-src-block))
      :action (lambda () (call-interactively #'org-babel-goto-named-src-block)))

     (init-dwim-make-action
      :title "Remove block result"
      :description "Delete the :RESULTS: drawer for the block at point"
      :category "Babel"
      :priority 65
      :predicate (lambda () (fboundp 'org-babel-remove-result))
      :action (lambda () (org-babel-remove-result)))

     (init-dwim-make-action
      :title "Copy block body"
      :description "Copy the source code of the block to the kill ring"
      :category "Babel"
      :priority 60
      :predicate (lambda () (fboundp 'org-babel-mark-block))
      :action (lambda ()
                (org-babel-mark-block)
                (kill-new (buffer-substring-no-properties
                           (region-beginning) (region-end)))
                (deactivate-mark)
                (message "Block body copied")))

     (init-dwim-make-action
      :title "Switch source block language"
      :description "Change the language header of the block at point"
      :category "Babel"
      :priority 55
      :action (lambda ()
                (save-excursion
                  (org-babel-goto-src-block-head)
                  (let ((lang (read-string "Language: "
                                           (org-element-property
                                            :language (org-element-at-point)))))
                    (when (re-search-forward "#\\+begin_src\\s-+\\(\\S-+\\)" nil t)
                      (replace-match lang t t nil 1)))))))))

;;; ── Rectangle ────────────────────────────────────────────────────────────

(defun init-dwim-rectangle-provider ()
  "Return rectangle-editing actions."
  (list
   (init-dwim-make-action
    :title "Kill rectangle"
    :description "Cut the rectangle between point and mark"
    :category "Rectangle"
    :priority 88
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'kill-rectangle)))

   (init-dwim-make-action
    :title "Copy rectangle"
    :description "Copy the rectangle between point and mark"
    :category "Rectangle"
    :priority 86
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'copy-rectangle-as-kill)))

   (init-dwim-make-action
    :title "Yank rectangle"
    :description "Paste the last rectangle at point"
    :category "Rectangle"
    :priority 84
    :action (lambda () (call-interactively #'yank-rectangle)))

   (init-dwim-make-action
    :title "Open rectangle"
    :description "Insert spaces pushing text right in the rectangle region"
    :category "Rectangle"
    :priority 80
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'open-rectangle)))

   (init-dwim-make-action
    :title "Clear rectangle"
    :description "Blank out the rectangle (replace with spaces)"
    :category "Rectangle"
    :priority 78
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'clear-rectangle)))

   (init-dwim-make-action
    :title "Delete rectangle"
    :description "Delete the text in the rectangle region"
    :category "Rectangle"
    :priority 76
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'delete-rectangle)))

   (init-dwim-make-action
    :title "String rectangle"
    :description "Replace each line in the rectangle with a string"
    :category "Rectangle"
    :priority 74
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'string-rectangle)))

   (init-dwim-make-action
    :title "Number lines in rectangle"
    :description "Prefix each line in the rectangle with a line number"
    :category "Rectangle"
    :priority 70
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (call-interactively #'rectangle-number-lines)))))

;;; ── Calc ─────────────────────────────────────────────────────────────────

(defun init-dwim-calc-provider ()
  "Return calculator and unit-conversion actions."
  (list
   (init-dwim-make-action
    :title "Open Calc"
    :description "Open the Emacs calculator"
    :category "Calc"
    :priority 75
    :action (lambda () (calc)))

   (init-dwim-make-action
    :title "Evaluate expression at point"
    :description "Compute the arithmetic expression at or around point"
    :category "Calc"
    :priority 85
    :action (lambda ()
              (let* ((expr (or (init-dwim--region-string)
                               (thing-at-point 'sexp t)
                               (read-string "Expression: ")))
                     (result (calc-eval expr)))
                (message "%s = %s" (string-trim expr) result))))

   (init-dwim-make-action
    :title "Insert calc result"
    :description "Evaluate an expression and insert the result at point"
    :category "Calc"
    :priority 80
    :action (lambda ()
              (let* ((expr (read-string "Expression: "))
                     (result (calc-eval expr)))
                (insert result))))

   (init-dwim-make-action
    :title "Quick-calc (minibuffer)"
    :description "Compute a quick arithmetic expression in the minibuffer"
    :category "Calc"
    :priority 78
    :predicate (lambda () (fboundp 'quick-calc))
    :action (lambda () (call-interactively #'quick-calc)))

   (init-dwim-make-action
    :title "Convert units"
    :description "Convert a value from one unit to another"
    :category "Calc"
    :priority 70
    :predicate (lambda () (fboundp 'calc-convert-units))
    :action (lambda ()
              (calc)
              (call-interactively #'calc-convert-units)))

   (init-dwim-make-action
    :title "Compute region as expression"
    :description "Treat the selected text as an expression and show the result"
    :category "Calc"
    :priority 82
    :predicate (lambda () (use-region-p))
    :action (lambda ()
              (let* ((text (buffer-substring-no-properties
                            (region-beginning) (region-end)))
                     (result (calc-eval (string-trim text))))
                (message "%s = %s" (string-trim text) result))))

   (init-dwim-make-action
    :title "Copy last Calc result"
    :description "Copy the last Calc stack result to the kill ring"
    :category "Calc"
    :priority 65
    :predicate (lambda () (fboundp 'calc-eval))
    :action (lambda ()
              (let ((result (calc-eval "$ 1" 'push)))
                (kill-new result)
                (message "Copied: %s" result))))))

;;; ── Org Agenda ───────────────────────────────────────────────────────────

(defun init-dwim-org-agenda-provider ()
  "Return actions specific to Org agenda buffers."
  (when (derived-mode-p 'org-agenda-mode)
    (list
     (init-dwim-make-action
      :title "Jump to original heading"
      :description "Visit the Org heading corresponding to this agenda entry"
      :category "OrgAgenda"
      :priority 100
      :predicate (lambda () (fboundp 'org-agenda-goto))
      :action (lambda () (org-agenda-goto)))

     (init-dwim-make-action
      :title "Mark done"
      :description "Cycle the TODO state of the entry at point to DONE"
      :category "OrgAgenda"
      :priority 95
      :predicate (lambda () (fboundp 'org-agenda-todo))
      :action (lambda () (org-agenda-todo 'done)))

     (init-dwim-make-action
      :title "Schedule entry"
      :description "Set or change the scheduled date for the entry"
      :category "OrgAgenda"
      :priority 90
      :predicate (lambda () (fboundp 'org-agenda-schedule))
      :action (lambda () (call-interactively #'org-agenda-schedule)))

     (init-dwim-make-action
      :title "Set deadline for entry"
      :description "Set or change the deadline for the entry"
      :category "OrgAgenda"
      :priority 88
      :predicate (lambda () (fboundp 'org-agenda-deadline))
      :action (lambda () (call-interactively #'org-agenda-deadline)))

     (init-dwim-make-action
      :title "Refile"
      :description "Refile the entry to another Org heading"
      :category "OrgAgenda"
      :priority 85
      :predicate (lambda () (fboundp 'org-agenda-refile))
      :action (lambda () (org-agenda-refile)))

     (init-dwim-make-action
      :title "Archive"
      :description "Archive the entry at point"
      :category "OrgAgenda"
      :priority 80
      :predicate (lambda () (fboundp 'org-agenda-archive))
      :action (lambda () (org-agenda-archive)))

     (init-dwim-make-action
      :title "Clock in entry"
      :description "Start clocking the entry at point"
      :category "OrgAgenda"
      :priority 82
      :predicate (lambda () (fboundp 'org-agenda-clock-in))
      :action (lambda () (org-agenda-clock-in)))

     (init-dwim-make-action
      :title "Filter by tag"
      :description "Narrow the agenda view to a specific tag"
      :category "OrgAgenda"
      :priority 75
      :predicate (lambda () (fboundp 'org-agenda-filter-by-tag))
      :action (lambda () (call-interactively #'org-agenda-filter-by-tag)))

     (init-dwim-make-action
      :title "Set effort from agenda"
      :description "Set an effort estimate for the entry at point"
      :category "OrgAgenda"
      :priority 73
      :predicate (lambda () (fboundp 'org-agenda-set-effort))
      :action (lambda () (call-interactively #'org-agenda-set-effort)))

     (init-dwim-make-action
      :title "Bulk action on marked"
      :description "Apply a batch action to all agenda entries marked with 'm'"
      :category "OrgAgenda"
      :priority 68
      :predicate (lambda () (fboundp 'org-agenda-bulk-action))
      :action (lambda () (org-agenda-bulk-action)))

     (init-dwim-make-action
      :title "Open agenda in new frame"
      :description "Display this agenda view in a dedicated frame"
      :category "OrgAgenda"
      :priority 60
      :action (lambda ()
                (let ((buf (current-buffer)))
                  (make-frame)
                  (switch-to-buffer buf))))
     
     (init-dwim-make-action
      :title "Toggle follow mode"
      :description "Auto-show the original heading when navigating the agenda"
      :category "OrgAgenda"
      :priority 70
      :predicate (lambda () (fboundp 'org-agenda-follow-mode))
      :action (lambda () (org-agenda-follow-mode))))))

(defun init-dwim-org-agenda-extra-provider ()
  "Additional actions for Org agenda buffers: quick rescheduling and views."
  (when (derived-mode-p 'org-agenda-mode)
    (let (actions)
      (push
       (init-dwim-make-action
        :title "Schedule for today"
        :description "Set the scheduled date of the entry to today"
        :category "OrgAgenda"
        :priority 87
        :predicate (lambda () (fboundp 'org-agenda-schedule))
        :action (lambda () (org-agenda-schedule nil (init-dwim--date-string 0))))
       actions)

      (push
       (init-dwim-make-action
        :title "Schedule for tomorrow"
        :description "Set the scheduled date of the entry to tomorrow"
        :category "OrgAgenda"
        :priority 86
        :predicate (lambda () (fboundp 'org-agenda-schedule))
        :action (lambda () (org-agenda-schedule nil (init-dwim--date-string 1))))
       actions)

      (push
       (init-dwim-make-action
        :title "Schedule for next week"
        :description "Set the scheduled date of the entry to seven days from today"
        :category "OrgAgenda"
        :priority 84
        :predicate (lambda () (fboundp 'org-agenda-schedule))
        :action (lambda () (org-agenda-schedule nil (init-dwim--date-string 7))))
       actions)

      (push
       (init-dwim-make-action
        :title "Postpone entry one day"
        :description "Move the timestamp of the entry one day later"
        :category "OrgAgenda"
        :priority 83
        :predicate (lambda () (fboundp 'org-agenda-date-later))
        :action (lambda () (org-agenda-date-later 1)))
       actions)

      (push
       (init-dwim-make-action
        :title "Move entry one day earlier"
        :description "Move the timestamp of the entry one day earlier"
        :category "OrgAgenda"
        :priority 82
        :predicate (lambda () (fboundp 'org-agenda-date-earlier))
        :action (lambda () (org-agenda-date-earlier 1)))
       actions)

      (push
       (init-dwim-make-action
        :title "Set entry priority"
        :description "Raise, lower or set the priority of the entry"
        :category "OrgAgenda"
        :priority 79
        :predicate (lambda () (commandp 'org-agenda-priority))
        :action (lambda () (call-interactively #'org-agenda-priority)))
       actions)

      (push
       (init-dwim-make-action
        :title "Set entry tags"
        :description "Edit the tags of the entry"
        :category "OrgAgenda"
        :priority 78
        :predicate (lambda () (commandp 'org-agenda-set-tags))
        :action (lambda () (call-interactively #'org-agenda-set-tags)))
       actions)

      (push
       (init-dwim-make-action
        :title "Go to today"
        :description "Move point to the current day in the agenda"
        :category "OrgAgenda"
        :priority 72
        :predicate (lambda () (commandp 'org-agenda-goto-today))
        :action (lambda () (call-interactively #'org-agenda-goto-today)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show day view"
        :description "Switch the agenda to a single day"
        :category "OrgAgenda"
        :priority 67
        :predicate (lambda () (commandp 'org-agenda-day-view))
        :action (lambda () (call-interactively #'org-agenda-day-view)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show week view"
        :description "Switch the agenda to a week"
        :category "OrgAgenda"
        :priority 66
        :predicate (lambda () (commandp 'org-agenda-week-view))
        :action (lambda () (call-interactively #'org-agenda-week-view)))
       actions)

      (push
       (init-dwim-make-action
        :title "Show month view"
        :description "Switch the agenda to a month"
        :category "OrgAgenda"
        :priority 65
        :predicate (lambda () (commandp 'org-agenda-month-view))
        :action (lambda () (call-interactively #'org-agenda-month-view)))
       actions)

      (push
       (init-dwim-make-action
        :title "Toggle log mode"
        :description "Show or hide closed and clocked entries"
        :category "OrgAgenda"
        :priority 62
        :predicate (lambda () (commandp 'org-agenda-log-mode))
        :action (lambda () (call-interactively #'org-agenda-log-mode)))
       actions)

      (push
       (init-dwim-make-action
        :title "Capture from agenda"
        :description "Create a new entry dated for the day at point"
        :category "OrgAgenda"
        :priority 61
        :predicate (lambda () (commandp 'org-agenda-capture))
        :action (lambda () (call-interactively #'org-agenda-capture)))
       actions)
      actions)))

(defun init-dwim-org-link-provider ()
  "Actions for the Org link, timestamp, checkbox or heading at point."
  (when (derived-mode-p 'org-mode)
    (let* ((ctx (ignore-errors (org-element-context)))
           (type (and ctx (org-element-type ctx)))
           (actions nil))
      ;; Links
      (when (eq type 'link)
        (let* ((raw   (org-element-property :raw-link ctx))
               (ltype (org-element-property :type ctx))
               (beg   (org-element-property :begin ctx))
               (end   (- (org-element-property :end ctx)
                         (or (org-element-property :post-blank ctx) 0)))
               (cb    (org-element-property :contents-begin ctx))
               (ce    (org-element-property :contents-end ctx))
               (desc  (and cb ce (buffer-substring-no-properties cb ce)))
               (text  (buffer-substring-no-properties beg end)))
          (push
           (init-dwim-make-action
            :title "Open link"
            :description "Follow the Org link at point"
            :category "OrgLink"
            :priority 98
            :action (lambda () (org-open-at-point)))
           actions)

          (when raw
            (push
             (init-dwim-make-action
              :title "Copy link target"
              :description "Copy the link target to the kill ring"
              :category "OrgLink"
              :priority 92
              :action (lambda () (kill-new raw) (message "Copied: %s" raw)))
             actions))

          (when desc
            (push
             (init-dwim-make-action
              :title "Copy link description"
              :description "Copy the link's visible text to the kill ring"
              :category "OrgLink"
              :priority 80
              :action (lambda () (kill-new desc) (message "Copied: %s" desc)))
             actions))

          (push
           (init-dwim-make-action
            :title "Edit link"
            :description "Edit target and description"
            :category "OrgLink"
            :priority 85
            :predicate (lambda () (fboundp 'org-insert-link))
            :action (lambda () (call-interactively #'org-insert-link)))
           actions)

          (when (and raw (not (equal text raw)))
            (push
             (init-dwim-make-action
              :title "Convert link to plain target"
              :description "Replace the bracket link with its bare target"
              :category "OrgLink"
              :priority 70
              :action (lambda () (init-dwim--replace-span beg end raw)))
             actions))

          (when cb
            (push
             (init-dwim-make-action
              :title "Remove link (keep description)"
              :description "Replace the link with its description text"
              :category "OrgLink"
              :priority 68
              :action (lambda () (init-dwim--replace-span beg end desc)))
             actions))

          (when (member ltype '("http" "https"))
            (push
             (init-dwim-make-action
              :title "Open link in EWW"
              :description "Browse the link target inside Emacs"
              :category "OrgLink"
              :priority 60
              :predicate (lambda () (fboundp 'eww))
              :action (lambda () (eww raw)))
             actions))))
      ;; Timestamps
      (when (eq type 'timestamp)
        (let ((time (ignore-errors (org-timestamp-to-time ctx))))
          (dolist (spec '(("Timestamp +1 day" 1 day 96 "Move the timestamp forward one day")
                          ("Timestamp -1 day" -1 day 95 "Move the timestamp back one day")
                          ("Timestamp +1 week" 7 day 90 "Move the timestamp forward one week")
                          ("Timestamp -1 week" -7 day 89 "Move the timestamp back one week")))
            (let ((n (nth 1 spec)) (unit (nth 2 spec)))
              (push
               (init-dwim-make-action
                :title (nth 0 spec)
                :description (nth 4 spec)
                :category "OrgTime"
                :priority (nth 3 spec)
                :action (lambda () (org-timestamp-change n unit)))
               actions)))

          (push
           (init-dwim-make-action
            :title "Edit timestamp"
            :description "Pick a new date with the calendar"
            :category "OrgTime"
            :priority 88
            :action (lambda () (org-time-stamp nil)))
           actions)

          (when time
            (let ((iso (format-time-string "%F" time)))
              (push
               (init-dwim-make-action
                :title "Copy timestamp as ISO date"
                :description "Copy the timestamp's date as YYYY-MM-DD"
                :category "OrgTime"
                :priority 70
                :action (lambda () (kill-new iso) (message "Copied: %s" iso)))
               actions)

              (push
               (init-dwim-make-action
                :title "Show this day in agenda"
                :description "Open the day view of the agenda for this date"
                :category "OrgTime"
                :priority 80
                :predicate (lambda () (fboundp 'org-agenda-list))
                :action (lambda () (org-agenda-list nil iso 'day)))
               actions)

              (unless (org-before-first-heading-p)
                (push
                 (init-dwim-make-action
                  :title "Use date as SCHEDULED for heading"
                  :description "Schedule the current heading on this date"
                  :category "OrgTime"
                  :priority 66
                  :action (lambda () (org-schedule nil iso)))
                 actions)

                (push
                 (init-dwim-make-action
                  :title "Use date as DEADLINE for heading"
                  :description "Set this date as the current heading's deadline"
                  :category "OrgTime"
                  :priority 65
                  :action (lambda () (org-deadline nil iso)))
                 actions))))))
      ;; Checkbox items and headings: progress cookies
      (let ((at-box (ignore-errors (org-at-item-checkbox-p)))
            (at-head (ignore-errors (org-at-heading-p))))
        (when (and (or at-box at-head) (not (org-before-first-heading-p)))
          (if (init-dwim--org-heading-has-cookie-p)
              (push
               (init-dwim-make-action
                :title "Remove progress cookie from heading"
                :description "Remove the [/] or [%] cookie from the heading"
                :category "OrgList"
                :priority 60
                :action #'init-dwim--org-remove-cookie)
               actions)

            (push
             (init-dwim-make-action
              :title "Add [/] progress cookie to heading"
              :description "Track checkbox/subtask completion in the heading"
              :category "OrgList"
              :priority 62
              :action #'init-dwim--org-add-cookie)
             actions))

          (push
           (init-dwim-make-action
            :title "Update checkbox and cookie counts"
            :description "Recount checkboxes and update progress cookies"
            :category "OrgList"
            :priority 55
            :action (lambda () (org-update-statistics-cookies 'all)))
           actions))

        (when at-box
          (push
           (init-dwim-make-action
            :title "Insert checkbox item below"
            :description "Add a new unchecked list item under this one"
            :category "OrgList"
            :priority 74
            :action (lambda () (org-insert-item t)))
           actions)))
      actions)))

;;; ── Outline ──────────────────────────────────────────────────────────────

(defun init-dwim-outline-provider ()
  "Return actions for outline-mode and outline-minor-mode."
  (when (or (derived-mode-p 'outline-mode)
            (bound-and-true-p outline-minor-mode))
    (list
     (init-dwim-make-action
      :title "Toggle subtree"
      :description "Fold or unfold the subtree at point"
      :category "Outline"
      :priority 90
      :predicate (lambda () (fboundp 'outline-toggle-children))
      :action (lambda () (outline-toggle-children)))

     (init-dwim-make-action
      :title "Show all"
      :description "Expand all headings in the buffer"
      :category "Outline"
      :priority 80
      :predicate (lambda () (fboundp 'outline-show-all))
      :action (lambda () (outline-show-all)))

     (init-dwim-make-action
      :title "Hide all"
      :description "Collapse all headings to just their first line"
      :category "Outline"
      :priority 78
      :predicate (lambda () (fboundp 'outline-hide-body))
      :action (lambda () (outline-hide-body)))

     (init-dwim-make-action
      :title "Promote heading"
      :description "Move heading one level up"
      :category "Outline"
      :priority 75
      :predicate (lambda () (not (derived-mode-p 'org-mode)))
      :action (lambda () (outline-promote)))

     (init-dwim-make-action
      :title "Demote heading"
      :description "Move heading one level down"
      :category "Outline"
      :priority 73
      :predicate (lambda () (not (derived-mode-p 'org-mode)))
      :action (lambda () (outline-demote)))

     (init-dwim-make-action
      :title "Move subtree up"
      :description "Move the subtree at point before the previous heading"
      :category "Outline"
      :priority 70
      :predicate (lambda () (not (derived-mode-p 'org-mode)))
      :action (lambda () (outline-move-subtree-up 1)))

     (init-dwim-make-action
      :title "Next heading"
      :description "Move point to the next outline heading"
      :category "Outline"
      :priority 65
      :predicate (lambda () (fboundp 'outline-next-heading))
      :action (lambda () (outline-next-heading)))

     (init-dwim-make-action
      :title "Previous heading"
      :description "Move point to the previous outline heading"
      :category "Outline"
      :priority 63
      :predicate (lambda () (fboundp 'outline-previous-heading))
      :action (lambda () (outline-previous-heading)))

     (init-dwim-make-action
      :title "Insert heading"
      :description "Insert a new heading at the same level after point"
      :category "Outline"
      :priority 60
      :predicate (lambda () (fboundp 'outline-insert-heading))
      :action (lambda () (outline-insert-heading)))
     
     (init-dwim-make-action
      :title "Move subtree down"
      :description "Move the subtree at point after the next heading"
      :category "Outline"
      :priority 68
      :predicate (lambda () (not (derived-mode-p 'org-mode)))
      :action (lambda () (outline-move-subtree-down 1))))))

;;; ── Abbrev ───────────────────────────────────────────────────────────────

(defun init-dwim-abbrev-provider ()
  "Return abbrev-mode management actions."
  (list
   (init-dwim-make-action
    :title "Define global abbrev"
    :description "Define an abbreviation that expands in all modes"
    :category "Abbrev"
    :priority 75
    :action (lambda () (call-interactively #'define-global-abbrev)))

   (init-dwim-make-action
    :title "Define local (mode) abbrev"
    :description "Define an abbreviation for the current major mode"
    :category "Abbrev"
    :priority 73
    :action (lambda () (call-interactively #'define-mode-abbrev)))

   (init-dwim-make-action
    :title "Expand abbrev at point"
    :description "Expand the abbreviation preceding point"
    :category "Abbrev"
    :priority 80
    :action (lambda () (expand-abbrev)))

   (init-dwim-make-action
    :title "List all abbrevs"
    :description "Open a buffer listing all defined abbreviations"
    :category "Abbrev"
    :priority 60
    :action (lambda () (list-abbrevs t)))

   (init-dwim-make-action
    :title "Edit abbrevs"
    :description "Open the abbrev definition buffer for editing"
    :category "Abbrev"
    :priority 55
    :predicate (lambda () (fboundp 'edit-abbrevs))
    :action (lambda () (edit-abbrevs)))

   (init-dwim-make-action
    :title "Read abbrev file"
    :description "Load abbreviations from the default abbrev file"
    :category "Abbrev"
    :priority 45
    :predicate (lambda () (fboundp 'read-abbrev-file))
    :action (lambda () (call-interactively #'read-abbrev-file)))

   (init-dwim-make-action
    :title "Kill all abbrevs"
    :description "Clear all abbreviations from all abbrev tables"
    :category "Abbrev"
    :priority 30
    :action (lambda ()
              (when (yes-or-no-p "Clear all abbrevs? ")
                (clear-abbrev-table global-abbrev-table)
                (message "All abbrevs cleared"))))
   
   (init-dwim-make-action
    :title "Write abbrev file"
    :description "Save all abbreviations to the abbrev file"
    :category "Abbrev"
    :priority 50
    :predicate (lambda () (fboundp 'write-abbrev-file))
    :action (lambda () (call-interactively #'write-abbrev-file)))))

;;; ── wgrep ────────────────────────────────────────────────────────────────

(defun init-dwim-wgrep-provider ()
  "Return wgrep actions when in a grep or rg results buffer."
  (when (and (or (derived-mode-p 'grep-mode)
                 (derived-mode-p 'rg-mode))
             (fboundp 'wgrep-change-to-wgrep-mode))
    (list
     (init-dwim-make-action
      :title "Enable wgrep editing"
      :description "Make the grep results buffer editable"
      :category "Search"
      :priority 95
      :predicate (lambda ()
                   (not (bound-and-true-p wgrep-p)))
      :action (lambda () (wgrep-change-to-wgrep-mode)))

     (init-dwim-make-action
      :title "Save wgrep changes"
      :description "Apply all edits made in the wgrep buffer to the files"
      :category "Search"
      :priority 90
      :predicate (lambda ()
                   (and (bound-and-true-p wgrep-p)
                        (fboundp 'wgrep-save-all-buffers)))
      :action (lambda () (wgrep-save-all-buffers)))

     (init-dwim-make-action
      :title "Abort wgrep"
      :description "Discard all wgrep edits"
      :category "Search"
      :priority 85
      :predicate (lambda ()
                   (and (bound-and-true-p wgrep-p)
                        (fboundp 'wgrep-abort-changes)))
      :action (lambda () (wgrep-abort-changes)))

     (init-dwim-make-action
      :title "Mark all matches for replacement"
      :description "Use wgrep to mark all results for a query-replace"
      :category "Search"
      :priority 80
      :predicate (lambda () (fboundp 'wgrep-change-to-wgrep-mode))
      :action (lambda ()
                (wgrep-change-to-wgrep-mode)
                (call-interactively #'query-replace-regexp)))

     (init-dwim-make-action
      :title "Export to occur"
      :description "Open the grep results in an occur-mode buffer"
      :category "Search"
      :priority 70
      :predicate (lambda () (fboundp 'occur-mode-display-occurrence))
      :action (lambda ()
                (occur (read-regexp "Export occurrences of: ")))))))

(defun init-dwim-grep-results-provider ()
  "Actions for grep result buffers."
  (when (derived-mode-p 'grep-mode)
    (list
     (init-dwim-make-action
      :title "Open all matched files"
      :description "Visit every file that has a match, without switching to them"
      :category "Grep"
      :priority 74
      :action (lambda ()
                (let ((files (or (init-dwim--grep-result-files)
                                 (user-error "No matched files found"))))
                  (when (or (<= (length files) 20)
                            (y-or-n-p (format "Open %d files? " (length files))))
                    (dolist (file files)
                      (find-file-noselect file))
                    (message "Opened %d files" (length files))))))

     (init-dwim-make-action
      :title "Copy matched file names"
      :description "Copy the unique file names of all matches to the kill ring"
      :category "Grep"
      :priority 72
      :action (lambda ()
                (let ((files (or (init-dwim--grep-result-files)
                                 (user-error "No matched files found"))))
                  (kill-new (mapconcat #'identity files "\n"))
                  (message "Copied %d file names" (length files))))))))

;;; ── Corfu / completion ───────────────────────────────────────────────────

(defun init-dwim-corfu-provider ()
  "Return completion-UI actions when corfu is active."
  (when (bound-and-true-p corfu-mode)
    (list
     (init-dwim-make-action
      :title "Trigger completion"
      :description "Manually open the corfu completion popup"
      :category "Completion"
      :priority 85
      :predicate (lambda () (fboundp 'completion-at-point))
      :action (lambda () (completion-at-point)))

     (init-dwim-make-action
      :title "Toggle corfu auto-complete"
      :description "Enable or disable automatic completion popup"
      :category "Completion"
      :priority 70
      :predicate (lambda () (boundp 'corfu-auto))
      :action (lambda ()
                (setq corfu-auto (not corfu-auto))
                (message "corfu-auto: %s" (if corfu-auto "on" "off"))))

     (init-dwim-make-action
      :title "Toggle corfu popupinfo"
      :description "Show or hide inline documentation in the completion popup"
      :category "Completion"
      :priority 68
      :predicate (lambda () (fboundp 'corfu-popupinfo-mode))
      :action (lambda ()
                (corfu-popupinfo-mode 'toggle)
                (message "corfu-popupinfo: %s"
                         (if (bound-and-true-p corfu-popupinfo-mode)
                             "on" "off"))))

     (init-dwim-make-action
      :title "Cape: complete file path"
      :description "Trigger file path completion via Cape"
      :category "Completion"
      :priority 65
      :predicate (lambda () (fboundp 'cape-file))
      :action (lambda () (cape-file)))

     (init-dwim-make-action
      :title "Cape: complete from dabbrev"
      :description "Complete from dynamic abbreviations (all buffers)"
      :category "Completion"
      :priority 63
      :predicate (lambda () (fboundp 'cape-dabbrev))
      :action (lambda () (cape-dabbrev)))

     (init-dwim-make-action
      :title "Cape: complete Elisp symbol"
      :description "Trigger Elisp symbol completion"
      :category "Completion"
      :priority 60
      :predicate (lambda ()
                   (and (fboundp 'cape-elisp-symbol)
                        (derived-mode-p 'emacs-lisp-mode)))
      :action (lambda () (cape-elisp-symbol))))))

;;; ── Highlight ────────────────────────────────────────────────────────────

(defun init-dwim-highlight-provider ()
  "Return highlight actions for symbols and patterns."
  (when (derived-mode-p 'prog-mode 'text-mode)
    (list
     (init-dwim-make-action
      :title "Highlight symbol at point"
      :description "Add a persistent highlight for the current symbol"
      :category "Highlight"
      :priority 80
      :predicate (lambda ()
                   (or (fboundp 'hi-lock-face-phrase-buffer)
                       (fboundp 'highlight-symbol-at-point)))
      :action (lambda ()
                (cond
                 ((fboundp 'highlight-symbol-at-point)
                  (highlight-symbol-at-point))
                 ((fboundp 'hi-lock-face-phrase-buffer)
                  (hi-lock-face-phrase-buffer
                   (regexp-quote (or (init-dwim--symbol-string) "")))))))

     (init-dwim-make-action
      :title "Unhighlight symbol"
      :description "Remove the hi-lock highlight for the symbol at point"
      :category "Highlight"
      :priority 78
      :predicate (lambda ()
                   (and (or (fboundp 'hi-lock-unface-buffer)
                            (fboundp 'highlight-symbol-remove-all))
                        (init-dwim--symbol-string)))
      :action (lambda ()
                (cond
                 ((fboundp 'highlight-symbol-remove-all)
                  (highlight-symbol-remove-all))
                 ((fboundp 'hi-lock-unface-buffer)
                  (hi-lock-unface-buffer
                   (regexp-quote (or (init-dwim--symbol-string) "")))))))

     (init-dwim-make-action
      :title "Highlight regexp"
      :description "Highlight a custom regular expression"
      :category "Highlight"
      :priority 75
      :predicate (lambda () (fboundp 'highlight-regexp))
      :action (lambda () (call-interactively #'highlight-regexp)))

     (init-dwim-make-action
      :title "Unhighlight all"
      :description "Remove all hi-lock highlights from the buffer"
      :category "Highlight"
      :priority 73
      :predicate (lambda () (fboundp 'hi-lock-unface-buffer))
      :action (lambda () (hi-lock-unface-buffer t)))

     (init-dwim-make-action
      :title "Next highlighted occurrence"
      :description "Jump to the next occurrence of the highlighted symbol"
      :category "Highlight"
      :priority 70
      :predicate (lambda () (fboundp 'highlight-symbol-next))
      :action (lambda () (highlight-symbol-next)))

     (init-dwim-make-action
      :title "Highlight current line"
      :description "Toggle hl-line-mode to highlight the current line"
      :category "Highlight"
      :priority 65
      :action (lambda () (hl-line-mode 'toggle)))

     (init-dwim-make-action
      :title "Write hi-lock patterns"
      :description "Save current hi-lock highlights as Lisp comments in the file"
      :category "Highlight"
      :priority 60
      :predicate (lambda () (fboundp 'hi-lock-write-interactive-patterns))
      :action (lambda () (hi-lock-write-interactive-patterns)))

     (init-dwim-make-action
      :title "List active highlights"
      :description "Display currently active hi-lock patterns in the minibuffer"
      :category "Highlight"
      :priority 55
      :predicate (lambda () (bound-and-true-p hi-lock-interactive-patterns))
      :action (lambda ()
                (if hi-lock-interactive-patterns
                    (message "Hi-lock patterns: %s"
                             (mapconcat #'car hi-lock-interactive-patterns ", "))
                  (message "No active hi-lock patterns"))))
     
     (init-dwim-make-action
      :title "Toggle highlight changes"
      :description "Visually mark recent edits using highlight-changes-mode"
      :category "Display"
      :priority 50
      :predicate (lambda () (fboundp 'highlight-changes-mode))
      :action (lambda ()
                (highlight-changes-mode 'toggle)
                (message "Highlight changes: %s"
                         (if (bound-and-true-p highlight-changes-mode) "on" "off"))))

     (init-dwim-make-action
      :title "Previous highlighted occurrence"
      :description "Jump to the previous occurrence of the highlighted symbol"
      :category "Highlight"
      :priority 68
      :predicate (lambda () (fboundp 'highlight-symbol-prev))
      :action (lambda () (highlight-symbol-prev))))))

;;; ── init-dwim-gptel-provider (unified, replaces ai-provider + gptel-provider) ──

(defun init-dwim-gptel-provider ()
  "Unified gptel DWIM provider.
 - Global AI actions whenever gptel is loaded (chat, code, text, git workflows)
 - gptel-buffer-specific session management actions
 - Context-sensitive system prompts per action
 - In-place rewrite and completion via `gptel-request'"
  (when (init-dwim--gptel-available-p)
    (let* ((in-chat       (init-dwim--gptel-in-chat-p))
           (in-prog       (derived-mode-p 'prog-mode))
           (in-text       (or (derived-mode-p 'text-mode)
                              (derived-mode-p 'org-mode)
                              (derived-mode-p 'markdown-mode)))
           (has-region    (use-region-p))
           (has-symbol    (init-dwim--symbol-string))
           (has-defun     (and in-prog (save-excursion
                                         (ignore-errors
                                           (beginning-of-defun) t))))
           (has-staged    (init-dwim--gptel-staged-diff))
           (has-project   (init-dwim--project-detected-p))
           (coding-sys    (symbol-name major-mode))
           (actions       nil))

      ;; ── 1. Open / start a new chat ──────────────────────────────────────
      (push
       (init-dwim-make-action
        :title "open chat"
        :description "Open a fresh gptel chat buffer with the engineering system prompt"
        :category "AI"
        :priority 70
        :action (lambda ()
                  (init-dwim--gptel-open-chat
                   (generate-new-buffer-name "*gptel*")
                   init-dwim-ai-system-prompt)))
       actions)

      ;; ── 2. Ask ad-hoc question (freeform) ───────────────────────────────
      (push
       (init-dwim-make-action
        :title "ask a question"
        :description "Type a freeform question and send it to the AI"
        :category "AI"
        :priority 68
        :action (lambda ()
                  (let ((q (read-string "Ask AI: ")))
                    (init-dwim--gptel-send-with-prompt
                     init-dwim-ai-system-prompt q))))
       actions)

      ;; ── 3. Ask with a named persona / directive ──────────────────────────
      (push
       (init-dwim-make-action
        :title "ask with preset directive"
        :description "Pick a saved gptel directive (persona) then ask a question"
        :category "AI"
        :priority 64
        :predicate (lambda () (and (boundp 'gptel-directives)
                                   gptel-directives))
        :action (lambda ()
                  (let* ((choices (mapcar (lambda (d) (symbol-name (car d)))
                                          gptel-directives))
                         (name    (completing-read "Directive: " choices nil t))
                         (sym     (intern name))
                         (prompt  (alist-get sym gptel-directives))
                         (q       (read-string "Ask: ")))
                    (init-dwim--gptel-send-with-prompt
                     (if (functionp prompt) (funcall prompt) prompt)
                     q (format "*gptel[%s]*" name)))))
       actions)

      ;; ── 4. Region → explain ─────────────────────────────────────────────
      (when has-region
        (push
         (init-dwim-make-action
          :title "explain selection"
          :description "Ask the AI to explain the selected text or code"
          :category "AI"
          :priority 80
          :action (lambda ()
                    (let ((text (init-dwim--gptel-region-text)))
                      (init-dwim--gptel-send-with-prompt
                       (if in-prog
                           (format "You are a senior %s expert. Explain code clearly and concisely." coding-sys)
                         "You are a helpful assistant. Explain the following text clearly.")
                       (format "Explain this:\n\n%s" text)))))
         actions))

      ;; ── 5. Region → plain-English translation ───────────────────────────
      (when (and has-region in-prog)
        (push
         (init-dwim-make-action
          :title "code → plain English"
          :description "Translate the selected code to a step-by-step plain English description"
          :category "AI"
          :priority 78
          :action (lambda ()
                    (let ((text (init-dwim--gptel-region-text)))
                      (init-dwim--gptel-send-with-prompt
                       "You are a patient coding tutor. Translate code to plain English, step by step."
                       (format "Explain what this %s code does in plain English, step by step:\n\n%s"
                               coding-sys text)))))
         actions))

      ;; ── 6. Region → improve prose ────────────────────────────────────────
      (when (and has-region in-text)
        (push
         (init-dwim-make-action
          :title "improve prose"
          :description "Rewrite the selected text for clarity, concision, and flow"
          :category "AI"
          :priority 76
          :action (lambda ()
                    (let ((text (init-dwim--gptel-region-text)))
                      (init-dwim--gptel-send-with-prompt
                       "You are an expert editor. Improve prose for clarity, concision, and flow. Preserve meaning exactly."
                       (format "Rewrite for clarity and flow:\n\n%s" text)))))
         actions))

      ;; ── 7. Region → in-place rewrite (gptel-rewrite) ────────────────────
      (when (and has-region (fboundp 'gptel-rewrite))
        (push
         (init-dwim-make-action
          :title "rewrite / refactor in place"
          :description "Use gptel-rewrite to refactor or rewrite the selected region in place"
          :category "AI"
          :priority 82
          :action (lambda ()
                    (call-interactively #'gptel-rewrite)))
         actions))

      ;; ── 8. Region → translate to language ───────────────────────────────
      (when has-region
        (push
         (init-dwim-make-action
          :title "translate selection"
          :description "Translate the selected text to a prompted human language"
          :category "AI"
          :priority 58
          :action (lambda ()
                    (let* ((lang (read-string "Translate to language: " "English"))
                           (text (init-dwim--gptel-region-text)))
                      (init-dwim--gptel-send-with-prompt
                       (format "You are a professional translator. Translate accurately to %s." lang)
                       (format "Translate to %s:\n\n%s" lang text)))))
         actions))

      ;; ── 9. Defun → generate docstring ────────────────────────────────────
      (when has-defun
        (push
         (init-dwim-make-action
          :title "generate docstring"
          :description "Ask the AI to write a docstring for the function at point"
          :category "AI"
          :priority 74
          :action (lambda ()
                    (let ((code (init-dwim--gptel-defun-text)))
                      (init-dwim--gptel-send-with-prompt
                       (format "You are a %s documentation expert. Write concise, accurate docstrings." coding-sys)
                       (format "Write a concise docstring for this function. Output only the docstring itself:\n\n%s"
                               code)))))
         actions))

      ;; ── 10. Defun → unit tests ───────────────────────────────────────────
      (when has-defun
        (push
         (init-dwim-make-action
          :title "write unit tests for function"
          :description "Generate unit tests for the function at point"
          :category "AI"
          :priority 72
          :action (lambda ()
                    (let ((code (init-dwim--gptel-defun-text)))
                      (init-dwim--gptel-send-with-prompt
                       (format "You are a senior %s engineer. Write thorough, idiomatic unit tests." coding-sys)
                       (format "Write unit tests for this %s function:\n\n%s"
                               coding-sys code)))))
         actions))

      ;; ── 11. Defun → time/space complexity analysis ───────────────────────
      (when has-defun
        (push
         (init-dwim-make-action
          :title "analyze complexity"
          :description "Ask the AI for time and space complexity of the function at point"
          :category "AI"
          :priority 60
          :action (lambda ()
                    (let ((code (init-dwim--gptel-defun-text)))
                      (init-dwim--gptel-send-with-prompt
                       "You are an algorithms expert. Analyze code complexity concisely."
                       (format "Analyze the time and space complexity of this function. Be concise:\n\n%s"
                               code)))))
         actions))

      ;; ── 12. Symbol → explain ─────────────────────────────────────────────
      (when has-symbol
        (push
         (init-dwim-make-action
          :title "explain symbol at point"
          :description "Explain what the symbol at point means in the current context"
          :category "AI"
          :priority 66
          :action (lambda ()
                    (let* ((sym (init-dwim--symbol-string))
                           (ctx (init-dwim--gptel-context-around-point 400)))
                      (init-dwim--gptel-send-with-prompt
                       (format "You are a senior %s expert. Be concise." coding-sys)
                       (format "Explain `%s` in the context of this %s code:\n\n%s"
                               sym coding-sys ctx)))))
         actions))

      ;; ── 13. Symbol → suggest better name ─────────────────────────────────
      (when has-symbol
        (push
         (init-dwim-make-action
          :title "suggest better name for symbol"
          :description "Ask the AI to propose 3 clearer names for the symbol at point"
          :category "AI"
          :priority 55
          :action (lambda ()
                    (let* ((sym (init-dwim--symbol-string))
                           (ctx (init-dwim--gptel-context-around-point 300)))
                      (init-dwim--gptel-send-with-prompt
                       "You are a senior engineer focused on code readability."
                       (format "Suggest 3 clearer names for `%s` given this context. Briefly justify each:\n\n%s"
                               sym ctx)))))
         actions))

      ;; ── 14. Diagnostic / error fix ───────────────────────────────────────
      (when (and in-prog
                 (or (bound-and-true-p flymake-mode)
                     (bound-and-true-p flycheck-mode)))
        (push
         (init-dwim-make-action
          :title "fix error at point"
          :description "Send the error at point and surrounding code to the AI for a fix"
          :category "AI"
          :priority 85
          :action (lambda ()
                    (let* ((diag (or (when-let ((diags (flymake-diagnostics (point))))
                                       (flymake-diagnostic-text (car diags)))
                                     ""))
                           (code (buffer-substring-no-properties
                                  (line-beginning-position)
                                  (min (point-max) (+ (line-beginning-position) 600)))))
                      (init-dwim--gptel-send-with-prompt
                       (format "You are a senior %s engineer. Suggest a minimal fix. Be concise." coding-sys)
                       (format "Error: %s\n\nCode:\n%s\n\nSuggest a fix." diag code)))))
         actions))

      ;; ── 15. Explain last *Messages* error ────────────────────────────────
      (push
       (init-dwim-make-action
        :title "explain last Emacs error"
        :description "Send the tail of *Messages* to the AI to explain the last error"
        :category "AI"
        :priority 62
        :predicate (lambda () (get-buffer "*Messages*"))
        :action (lambda ()
                  (let ((msgs (with-current-buffer "*Messages*"
                                (buffer-substring-no-properties
                                 (max (point-min) (- (point-max) 1200))
                                 (point-max)))))
                    (init-dwim--gptel-send-with-prompt
                     "You are an Emacs expert. Explain Emacs errors and how to fix them concisely."
                     (format "Explain this Emacs error and how to fix it:\n\n%s" msgs)))))
       actions)

      ;; ── 16. Summarize buffer ─────────────────────────────────────────────
      (push
       (init-dwim-make-action
        :title "summarize buffer"
        :description "Ask the AI for a concise summary of the current buffer"
        :category "AI"
        :priority 52
        :action (lambda ()
                  (let ((text (buffer-substring-no-properties (point-min) (point-max))))
                    (init-dwim--gptel-request-to-buffer
                     (if in-prog
                         (format "You are a senior %s engineer. Summarize code concisely." coding-sys)
                       "You are a helpful assistant. Summarize content clearly.")
                     (format "Provide a concise 3-5 sentence summary of this content:\n\n%s"
                             (substring text 0 (min (length text) 8000)))
                     "*gptel-summary*"))))
       actions)

      ;; ── 17. AI inline completion at point ────────────────────────────────
      (when in-prog
        (push
         (init-dwim-make-action
          :title "complete code at point"
          :description "Ask the AI to suggest a completion for the code before point"
          :category "AI"
          :priority 67
          :action (lambda ()
                    (let ((ctx (buffer-substring-no-properties
                                (max (point-min) (- (point) 800))
                                (point))))
                      (init-dwim--gptel-request-to-buffer
                       (format "You are a %s code completion engine. Output only the continuation, no explanation." coding-sys)
                       (format "Continue this %s code naturally:\n\n%s" coding-sys ctx)
                       "*gptel-completion*"))))
         actions))

      ;; ── 18. Git: commit message from staged diff ─────────────────────────
      (when has-staged
        (push
         (init-dwim-make-action
          :title "draft commit message"
          :description "Generate a conventional commit message from the staged diff"
          :category "AI"
          :priority 90
          :action (lambda ()
                    (let ((diff (init-dwim--gptel-staged-diff)))
                      (init-dwim--gptel-request-to-buffer
                       "You are an expert at writing git commit messages. Follow the Conventional Commits spec. Be concise. Output only the commit message."
                       (format "Write a conventional commit message for this diff:\n\n#+begin_src diff\n%s\n#+end_src"
                               diff)
                       "*gptel-commit-msg*"))))
         actions))

      ;; ── 19. Git: pull request description ───────────────────────────────
      (when (and has-project (init-dwim--gptel-branch-log))
        (push
         (init-dwim-make-action
          :title "draft pull request description"
          :description "Generate a PR description from branch commits and diff stat"
          :category "AI"
          :priority 75
          :action (lambda ()
                    (let* ((root   (init-dwim--project-root))
                           (log    (or (init-dwim--gptel-branch-log) ""))
                           (stat   (shell-command-to-string
                                    (format "git -C %s diff main...HEAD --stat 2>/dev/null || git -C %s diff master...HEAD --stat 2>/dev/null"
                                            (shell-quote-argument root)
                                            (shell-quote-argument root)))))
                      (init-dwim--gptel-request-to-buffer
                       "You are a senior engineer. Write clear, structured pull request descriptions with: summary, motivation, and list of changes."
                       (format "Write a pull request description.\n\nCommits:\n%s\n\nChanged files:\n%s"
                               log stat)
                       "*gptel-pr-description*"))))
         actions))

      ;; ── 20. Git: explain last commit ─────────────────────────────────────
      (when has-project
        (push
         (init-dwim-make-action
          :title "explain last commit"
          :description "Summarize and explain the last git commit in this project"
          :category "AI"
          :priority 56
          :action (lambda ()
                    (let* ((root  (init-dwim--project-root))
                           (patch (shell-command-to-string
                                   (format "git -C %s show --stat HEAD 2>/dev/null"
                                           (shell-quote-argument root)))))
                      (init-dwim--gptel-request-to-buffer
                       "You are an expert code reviewer. Explain commits clearly."
                       (format "Explain what this git commit does:\n\n%s" patch)
                       "*gptel-commit-explain*"))))
         actions))

      ;; ── 21. Code review for region or defun ──────────────────────────────
      (when (or has-region has-defun)
        (push
         (init-dwim-make-action
          :title "code review"
          :description "Ask the AI to review the selected code for bugs, style, and improvements"
          :category "AI"
          :priority 77
          :action (lambda ()
                    (let ((code (or (init-dwim--gptel-region-text)
                                    (init-dwim--gptel-defun-text))))
                      (init-dwim--gptel-send-with-prompt
                       (format "You are a senior %s code reviewer. Identify bugs, style issues, and improvement opportunities. Be concise and actionable." coding-sys)
                       (format "Review this %s code:\n\n%s" coding-sys code)))))
         actions))

      ;; ── 23. Org babel: explain src block ─────────────────────────────────
      (when (and (derived-mode-p 'org-mode)
                 (fboundp 'org-babel-where-is-src-block-head)
                 (org-babel-where-is-src-block-head))
        (push
         (init-dwim-make-action
          :title "explain Org src block"
          :description "Send the current Org babel source block to the AI for explanation"
          :category "AI"
          :priority 73
          :action (lambda ()
                    (save-excursion
                      (let* ((info (org-babel-get-src-block-info))
                             (lang (car info))
                             (body (cadr info)))
                        (init-dwim--gptel-send-with-prompt
                         (format "You are a %s expert and Org mode user. Explain code clearly." lang)
                         (format "Explain this %s src block:\n\n%s" lang body))))))
         actions))

      ;; ── 24. gptel-menu (transient) ───────────────────────────────────────
      (push
       (init-dwim-make-action
        :title "open gptel menu"
        :description "Open gptel's transient menu to configure model, backend, system prompt, etc."
        :category "AI"
        :priority 45
        :predicate (lambda () (fboundp 'gptel-menu))
        :action (lambda () (call-interactively #'gptel-menu)))
       actions)

      ;; ── 26. Set / edit system prompt ─────────────────────────────────────
      (push
       (init-dwim-make-action
        :title "set system prompt"
        :description "Edit the gptel system prompt for the current buffer or session"
        :category "AI"
        :priority 43
        :action (lambda ()
                  (let ((new-prompt (read-string "System prompt: "
                                                 (bound-and-true-p gptel--system-message))))
                    (if in-chat
                        (setq-local gptel--system-message new-prompt)
                      (setq gptel-system-prompt new-prompt))
                    (message "gptel system prompt updated."))))
       actions)

      ;; ── 27. Toggle streaming ─────────────────────────────────────────────
      (push
       (init-dwim-make-action
        :title "toggle streaming"
        :description "Toggle gptel streaming on/off (affects response display)"
        :category "AI"
        :priority 38
        :predicate (lambda () (boundp 'gptel-stream))
        :action (lambda ()
                  (setq gptel-stream (not gptel-stream))
                  (message "gptel streaming: %s" (if gptel-stream "on" "off"))))
       actions)

      ;; ── 28. Abort in-flight request ──────────────────────────────────────
      (push
       (init-dwim-make-action
        :title "abort request"
        :description "Cancel the currently running gptel request"
        :category "AI"
        :priority 95
        :predicate (lambda ()
                     (and (fboundp 'gptel-abort)
                          (bound-and-true-p gptel--request-buffer)))
        :action (lambda () (gptel-abort (current-buffer))))
       actions)

      ;; ════════════════════════════════════════════════════════════════════
      ;; gptel CHAT BUFFER-ONLY actions (only when inside a gptel buffer)
      ;; ════════════════════════════════════════════════════════════════════

      (when in-chat
        ;; 29. Send current input
        (push
         (init-dwim-make-action
          :title "send message"
          :description "Send the current input to the AI (gptel-send)"
          :category "AI"
          :priority 100
          :action (lambda () (gptel-send)))
         actions)

        ;; 30. New chat buffer
        (push
         (init-dwim-make-action
          :title "new chat buffer"
          :description "Open a fresh gptel conversation buffer"
          :category "AI"
          :priority 88
          :action (lambda ()
                    (init-dwim--gptel-open-chat
                     (generate-new-buffer-name "*gptel*")
                     (bound-and-true-p gptel--system-message))))
         actions)

        ;; 33. Save chat to a dated log file
        (push
         (init-dwim-make-action
          :title "save chat to log file"
          :description "Write this gptel conversation to a dated .org log file"
          :category "AI"
          :priority 55
          :action (lambda ()
                    (let* ((dir  (expand-file-name "gptel-logs/" user-emacs-directory))
                           (_    (make-directory dir t))
                           (file (expand-file-name
                                  (format "chat-%s.org"
                                          (format-time-string "%Y%m%d-%H%M%S"))
                                  dir)))
                      (write-region (point-min) (point-max) file)
                      (message "Saved to %s" file))))
         actions)

        ;; 34. Restore / load a previous chat session
        (push
         (init-dwim-make-action
          :title "load saved chat session"
          :description "Open a previous chat log from the gptel-logs directory"
          :category "AI"
          :priority 52
          :action (lambda ()
                    (let* ((dir  (expand-file-name "gptel-logs/" user-emacs-directory))
                           (file (read-file-name "Load chat: " dir nil t)))
                      (find-file file)
                      (when (fboundp 'gptel-mode) (gptel-mode 1)))))
         actions)

        ;; 35. Clear conversation
        (push
         (init-dwim-make-action
          :title "clear chat buffer"
          :description "Erase the entire gptel conversation (with confirmation)"
          :category "AI"
          :priority 48
          :action (lambda ()
                    (when (yes-or-no-p "Clear gptel conversation? ")
                      (let ((inhibit-read-only t))
                        (erase-buffer))
                      (message "Conversation cleared."))))
         actions)

        ;; 36. Add current file as context
        (push
         (init-dwim-make-action
          :title "add file as context"
          :description "Pick a file and add it as gptel context for subsequent requests"
          :category "AI"
          :priority 60
          :predicate (lambda () (fboundp 'gptel-context-add-file))
          :action (lambda ()
                    (let ((file (read-file-name "Add file as context: ")))
                      (gptel-context-add-file file)
                      (message "Added %s as gptel context." (file-name-nondirectory file)))))
         actions)

        ;; 37. Add region from another buffer as context
        (push
         (init-dwim-make-action
          :title "add buffer region as context"
          :description "Mark a region in any buffer and add it as gptel context"
          :category "AI"
          :priority 57
          :predicate (lambda () (fboundp 'gptel-context-add))
          :action (lambda ()
                    (let ((buf (read-buffer "Buffer to pull context from: ")))
                      (with-current-buffer buf
                        (unless (use-region-p)
                          (user-error "No active region in that buffer"))
                        (gptel-context-add))
                      (message "Region from %s added as context." buf))))
         actions)

        ;; 38. Show / clear gptel context
        (push
         (init-dwim-make-action
          :title "clear context"
          :description "clear what is currently included as gptel context"
          :category "AI"
          :priority 53
          :predicate (lambda () (fboundp 'gptel-context-remove))
          :action (lambda () (call-interactively #'gptel-context-remove-all)))
         actions))

      ;; Return the collected actions
      (nreverse actions))))

(defun init-dwim-gptel-extra-provider ()
  "Additional AI actions for compilation output, diffs, regexps and web pages."
  (when (init-dwim--gptel-available-p)
    (let ((url (init-dwim--url-at-point))
          (actions nil))
      (when (init-dwim--compile-buffer-p)
        (push
         (init-dwim-make-action
          :title "explain compilation error"
          :description "Ask the AI to explain the failure at the end of this output"
          :category "AI"
          :priority 84
          :action (lambda ()
                    (let ((log (buffer-substring-no-properties
                                (save-excursion
                                  (goto-char (point-max))
                                  (forward-line -80)
                                  (point))
                                (point-max))))
                      (init-dwim--gptel-request-to-buffer
                       init-dwim-ai-system-prompt
                       (format "This is the output of a command run in project %s. Explain the root cause of the failure and the most likely fix.\n\n%s"
                               (file-name-nondirectory
                                (directory-file-name (init-dwim--project-root)))
                               log)))))
         actions))

      (when (derived-mode-p 'diff-mode 'magit-diff-mode 'magit-revision-mode)
        (push
         (init-dwim-make-action
          :title "review diff hunk at point"
          :description "Ask the AI to review the hunk around point"
          :category "AI"
          :priority 80
          :action (lambda ()
                    (let ((hunk (or (init-dwim--diff-hunk-text)
                                    (user-error "Point is not inside a diff hunk"))))
                      (init-dwim--gptel-request-to-buffer
                       init-dwim-ai-system-prompt
                       (format "Review this diff hunk. Point out bugs, risks and unclear changes, briefly.\n\n%s"
                               hunk)))))
         actions))

      (when url
        (push
         (init-dwim-make-action
          :title "summarize URL at point"
          :description "Fetch the page and ask the AI for a short summary"
          :category "AI"
          :priority 62
          :action (lambda ()
                    (message "Fetching %s ..." url)
                    (init-dwim--fetch-url-text
                     url
                     (lambda (text)
                       (init-dwim--gptel-request-to-buffer
                        init-dwim-ai-system-prompt
                        (format "Summarize this web page in five short bullet points.\n\nURL: %s\n\n%s"
                                url
                                (substring text 0 (min 12000 (length text)))))))))
         actions))

      (when (use-region-p)
        (push
         (init-dwim-make-action
          :title "port selection to another language"
          :description "Ask the AI to translate the selected code to another language"
          :category "AI"
          :priority 59
          :action (lambda ()
                    (let ((language (read-string "Port to which language? "))
                          (code (init-dwim--region-string)))
                      (init-dwim--gptel-request-to-buffer
                       init-dwim-ai-system-prompt
                       (format "Port this %s code to %s, keeping behaviour identical and idiomatic. Output the code first, then notes on differences.\n\n%s"
                               major-mode language code)))))
         actions))

      (push
       (init-dwim-make-action
        :title "write regexp from description"
        :description "Describe a pattern in words and get an Emacs regexp for it"
        :category "AI"
        :priority 58
        :action (lambda ()
                  (let ((description (read-string "What should the regexp match? ")))
                    (init-dwim--gptel-request-to-buffer
                     init-dwim-ai-system-prompt
                     (format "Write an Emacs Lisp regexp, as it would appear inside a Lisp string with escaped backslashes, that matches: %s\nGive the regexp first, then two short matching and two non-matching examples."
                             description)))))
       actions)

      (push
       (init-dwim-make-action
        :title "write shell command from description"
        :description "Describe a task in words and get a shell command for it"
        :category "AI"
        :priority 57
        :action (lambda ()
                  (let ((description (read-string "What should the command do? ")))
                    (init-dwim--gptel-request-to-buffer
                     init-dwim-ai-system-prompt
                     (format "Write a POSIX shell command that does the following: %s\nGive the command first, then one sentence on what each part does and any risks."
                             description)))))
       actions)
      actions)))

(defun init-dwim-editing-builtins-provider ()
  "Return editing actions backed purely by built-in Emacs commands."
  (list
   ;; ── sort-columns / sort-regexp-fields ──
   (init-dwim-make-action
    :title "Sort region by column"
    :description "Sort lines in the region by the content of a column range"
    :category "Edit"
    :priority 56
    :predicate #'use-region-p
    :action (lambda ()
              (call-interactively #'sort-columns)))

   (init-dwim-make-action
    :title "Sort by regexp field"
    :description "Sort lines using a regexp to identify the sort key"
    :category "Edit"
    :priority 54
    :action (lambda ()
              (call-interactively #'sort-regexp-fields)))

   ;; ── compare-windows ──
   (init-dwim-make-action
    :title "Compare windows"
    :description "Scroll both windows until their text diverges (compare-windows)"
    :category "Edit"
    :priority 50
    :predicate (lambda () (> (count-windows) 1))
    :action (lambda () (compare-windows nil)))))

(defun init-dwim-whitespace-edit-provider ()
  "Return whitespace normalization actions backed by built-in Emacs commands."
  (list
   (init-dwim-make-action
    :title "Tabify region or buffer"
    :description "Convert runs of spaces to tabs where possible"
    :category "Edit"
    :priority 58
    :action (lambda ()
              (if (use-region-p)
                  (tabify (region-beginning) (region-end))
                (tabify (point-min) (point-max)))
              (message "Tabified")))

   (init-dwim-make-action
    :title "Untabify region or buffer"
    :description "Convert all tabs to the equivalent number of spaces"
    :category "Edit"
    :priority 57
    :action (lambda ()
              (if (use-region-p)
                  (untabify (region-beginning) (region-end))
                (untabify (point-min) (point-max)))
              (message "Untabified")))

   (init-dwim-make-action
    :title "Just one space"
    :description "Collapse all whitespace around point to a single space"
    :category "Edit"
    :priority 55
    :action (lambda () (just-one-space)))

   (init-dwim-make-action
    :title "Delete horizontal whitespace"
    :description "Delete all spaces and tabs around point on the current line"
    :category "Edit"
    :priority 53
    :action (lambda () (delete-horizontal-space)))

   (init-dwim-make-action
    :title "Delete blank lines"
    :description "Remove blank lines around point (C-x C-o)"
    :category "Edit"
    :priority 52
    :action (lambda () (delete-blank-lines)))

   (init-dwim-make-action
    :title "Fix whitespace around point"
    :description "Normalize whitespace before point (fixup-whitespace)"
    :category "Edit"
    :priority 48
    :action (lambda () (fixup-whitespace)))

   (init-dwim-make-action
    :title "Open line below"
    :description "Insert a blank line below point without moving point (open-line)"
    :category "Edit"
    :priority 50
    :action (lambda () (open-line 1)))))

(defun init-dwim-motion-edit-provider ()
  "Return structural editing and motion actions backed by built-in Emacs commands."
  (list

   ;; ── Transpose ──────────────────────────────────────────────────────────
   (init-dwim-make-action
    :title "Transpose words"
    :description "Swap the word before point with the word after point"
    :category "Edit"
    :priority 65
    :action (lambda () (transpose-words 1)))

   (init-dwim-make-action
    :title "Transpose lines"
    :description "Swap the current line with the line above"
    :category "Edit"
    :priority 63
    :action (lambda () (transpose-lines 1)))

   (init-dwim-make-action
    :title "Transpose sexps"
    :description "Swap the balanced expressions before and after point"
    :category "Edit"
    :priority 60
    :predicate (lambda () (derived-mode-p 'prog-mode 'emacs-lisp-mode))
    :action (lambda () (transpose-sexps 1)))

   ;; ── Structural mark ───────────────────────────────────────────────────
   (init-dwim-make-action
    :title "Mark whole buffer"
    :description "Select the entire buffer contents (C-x h)"
    :category "Edit"
    :priority 72
    :action (lambda () (mark-whole-buffer)))

   (init-dwim-make-action
    :title "Mark paragraph"
    :description "Select the paragraph at point"
    :category "Edit"
    :priority 68
    :action (lambda () (mark-paragraph)))

   (init-dwim-make-action
    :title "Mark page"
    :description "Select the current page (bounded by ^L characters)"
    :category "Edit"
    :priority 60
    :action (lambda () (mark-page)))

   (init-dwim-make-action
    :title "Mark sexp"
    :description "Select the balanced expression after point"
    :category "Edit"
    :priority 65
    :predicate (lambda () (derived-mode-p 'prog-mode 'emacs-lisp-mode))
    :action (lambda () (mark-sexp)))

   ;; ── Word-level case ───────────────────────────────────────────────────
   (init-dwim-make-action
    :title "Upcase word"
    :description "Uppercase the word at or after point"
    :category "Edit"
    :priority 62
    :predicate (lambda () (not (use-region-p)))
    :action (lambda () (upcase-word 1)))

   (init-dwim-make-action
    :title "Downcase word"
    :description "Lowercase the word at or after point"
    :category "Edit"
    :priority 61
    :predicate (lambda () (not (use-region-p)))
    :action (lambda () (downcase-word 1)))

   (init-dwim-make-action
    :title "Capitalize word"
    :description "Capitalize the first letter of the word at or after point"
    :category "Edit"
    :priority 60
    :predicate (lambda () (not (use-region-p)))
    :action (lambda () (capitalize-word 1)))

   ;; ── Fill ──────────────────────────────────────────────────────────────
   (init-dwim-make-action
    :title "Fill individual paragraphs"
    :description "Fill each paragraph in the region independently"
    :category "Edit"
    :priority 62
    :predicate #'use-region-p
    :predicate (lambda () (fboundp 'fill-individual-paragraphs))
    :action (lambda ()
              (fill-individual-paragraphs (region-beginning) (region-end))))

   ;; ── Search / grep ─────────────────────────────────────────────────────
   (init-dwim-make-action
    :title "Multi-occur in open buffers"
    :description "Search for a pattern across all open buffers with occur"
    :category "Search"
    :priority 72
    :action (lambda ()
              (let ((re (read-regexp "Multi-occur pattern: "
                                     (init-dwim--symbol-string))))
                (multi-occur-in-matching-buffers "." re))))

   (init-dwim-make-action
    :title "lgrep (grep in directory)"
    :description "Run grep recursively and show results in a navigable buffer"
    :category "Search"
    :priority 68
    :predicate (lambda () (fboundp 'lgrep))
    :action (lambda () (call-interactively #'lgrep)))

   (init-dwim-make-action
    :title "rgrep (recursive grep)"
    :description "Recursive grep with file-type filtering in a navigable buffer"
    :category "Search"
    :priority 66
    :predicate (lambda () (fboundp 'rgrep))
    :action (lambda () (call-interactively #'rgrep)))

   ;; ── Regexp builder ────────────────────────────────────────────────────
   (init-dwim-make-action
    :title "Build regexp interactively (re-builder)"
    :description "Open re-builder to construct and test a regexp against the buffer"
    :category "Search"
    :priority 60
    :predicate (lambda () (fboundp 're-builder))
    :action (lambda () (re-builder)))))

;;;; Provider registration

(setq init-dwim-providers
      '(;; Global navigation, and completion helpers.
        init-dwim-consult-provider
        init-dwim-embark-provider
        init-dwim-transient-provider

        ;; Session and process management.
        init-dwim-session-provider
        init-dwim-proced-provider
        
        ;; Selection, point context, and editing objects.
        init-dwim-region-provider
        init-dwim-region-extra-provider
        init-dwim-clipboard-provider
        init-dwim-expand-region-provider
        init-dwim-rectangle-provider
        init-dwim-url-provider
        init-dwim-url-extra-provider
        init-dwim-file-utility-provider
        init-dwim-file-path-provider
        init-dwim-symbol-provider
        init-dwim-number-provider
        init-dwim-number-extra-provider
        init-dwim-literal-provider
        init-dwim-register-provider
        init-dwim-narrow-provider
        init-dwim-smartparens-provider
        init-dwim-highlight-provider
        init-dwim-editing-builtins-provider
        init-dwim-whitespace-edit-provider
        init-dwim-motion-edit-provider

        ;; Notes, text, Org, Markdown, snippets, and templates.
        init-dwim-quick-note-provider
        init-dwim-org-provider
        init-dwim-org-table-provider
        init-dwim-org-agenda-provider
        init-dwim-org-agenda-extra-provider
        init-dwim-org-clock-provider
        init-dwim-org-link-provider
        init-dwim-text-provider
        init-dwim-markdown-provider
        init-dwim-markdown-table-provider
        init-dwim-org-babel-provider
        init-dwim-spelling-provider
        init-dwim-snippet-provider
        init-dwim-abbrev-provider
        init-dwim-bookmark-provider
        init-dwim-file-template-provider

        ;; Files, buffers, windows, tabs, and sessions.
        init-dwim-buffer-provider
        init-dwim-reopen-closed-file-provider
        init-dwim-ibuffer-provider
        init-dwim-window-provider
        init-dwim-tab-bar-provider
        init-dwim-dired-provider
        init-dwim-dired-extra-provider
        init-dwim-find-dired-provider
        init-dwim-focus-provider
        init-dwim-security-provider
        init-dwim-tramp-provider
        init-dwim-calc-provider

        ;; Reader buffers (EWW, Info, Man).
        init-dwim-eww-provider
        init-dwim-info-provider
        init-dwim-man-provider
        init-dwim-image-provider
        
        ;; Projects, version control, diffs, and tasks.
        init-dwim-project-provider
        init-dwim-project-task-provider
        init-dwim-project-task-extra-provider
        init-dwim-project-command-history-provider
        init-dwim-vc-provider
        init-dwim-vc-dir-provider
        init-dwim-magit-provider
        init-dwim-git-revision-provider
        init-dwim-git-remote-provider
        init-dwim-git-state-provider
        init-dwim-commit-message-provider
        init-dwim-git-gutter-provider
        init-dwim-smerge-provider
        init-dwim-diff-provider
        init-dwim-ediff-provider
        init-dwim-launch-ediff-provider
        init-dwim-wgrep-provider
        init-dwim-grep-results-provider

        ;; Programming, diagnostics, languages, and structured data.
        init-dwim-programming-provider
        init-dwim-eglot-workspace-provider
        init-dwim-eglot-extra-provider
        init-dwim-diagnostics-provider        ; includes flymake (merged)
        init-dwim-diagnostic-at-point-provider
        init-dwim-dap-provider
        init-dwim-treesit-provider
        init-dwim-treesit-extra-provider
        init-dwim-outline-provider
        init-dwim-xref-provider
        init-dwim-xref-buffer-provider
        init-dwim-elisp-provider
        init-dwim-backtrace-provider
        init-dwim-python-provider
        init-dwim-clojure-provider
        init-dwim-common-lisp-provider
        init-dwim-rust-provider
        init-dwim-go-provider
        init-dwim-typescript-provider
        init-dwim-javascript-provider
        init-dwim-ruby-provider
        init-dwim-sh-provider
        init-dwim-sql-provider
        init-dwim-json-yaml-provider
        init-dwim-csv-provider
        init-dwim-restclient-provider
        init-dwim-docker-provider
        init-dwim-docker-extra-provider

        ;; Shells, terminals, output buffers, and search state.
        init-dwim-compile-provider
        init-dwim-occur-provider
        init-dwim-comint-provider
        init-dwim-eshell-buffer-provider
        init-dwim-shell-provider
        init-dwim-eat-provider
        init-dwim-isearch-provider
        init-dwim-corfu-provider

        ;; History and undo
        init-dwim-history-provider
        init-dwim-history-extra-provider
        init-dwim-vundo-provider
        
        ;; AI integrations.
        init-dwim-gptel-provider
        init-dwim-gptel-extra-provider

        ;; Emacs meta/help/package operations.
        init-dwim-help-provider
        init-dwim-evil-provider
        init-dwim-macro-provider
        init-dwim-package-provider
        init-dwim-package-menu-provider
        init-dwim-emacs-provider))

(provide 'init-dwim)

;;; init-dwim.el ends here

;;;; init-dwim user configuration

(setq init-dwim-max-candidates nil
      init-dwim-include-low-confidence-actions t
      init-dwim-completion-backend 'consult-if-available
      init-dwim-project-notes-file "NOTES.org"
      init-dwim-ai-system-prompt
      "You are a senior engineer helping inside Emacs. Be concise and actionable.")

;; Path for journal entries created by init-dwim-quick-note-provider.
;; Defaults to journal.org inside org-directory when set, else user-emacs-directory.
(defvar init-dwim-journal-file
  (expand-file-name "journal.org"
                    (or (bound-and-true-p org-directory)
                        user-emacs-directory))
  "File used for timestamped journal entries by `init-dwim-quick-note-provider'.")

;; The one custom keybinding in this setup.
;; M-RET is a good default because it is mnemonic, easy to press, works in GUI
;; and terminal Emacs on most systems, and is explicitly suggested by init-dwim.
(with-eval-after-load 'evil
  (evil-set-leader '(normal visual motion emacs) (kbd "SPC"))
  (evil-define-key '(normal visual motion emacs) 'global
    (kbd "<leader> SPC") #'init-dwim))

(setq initial-major-mode 'org-mode)
(setq initial-scratch-message nil)   ; Disable default message

(defun init-dwim-setup-scratch-buffer ()
  "Load content from file into *scratch* and place cursor at the beginning."
  (let ((scratch-file (expand-file-name "scratch.org" user-emacs-directory))
        (scratch-buf (get-buffer-create "*scratch*")))
    (with-current-buffer scratch-buf
      (erase-buffer)
      (if (file-exists-p scratch-file)
          (insert-file-contents scratch-file)
        (insert "#+TITLE: My Scratch Buffer\n\n"))
      (goto-char (point-min))     ; ← This moves the cursor to the start
      (org-mode))))

;; Run this after Emacs has finished initializing
(add-hook 'after-init-hook 'init-dwim-setup-scratch-buffer)

(provide 'init)
;;; init.el ends here
