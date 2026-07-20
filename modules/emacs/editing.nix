{ config, lib, pkgs, ... }:

{
  config = lib.mkIf config.modules.emacs.enable {
    programs.emacs.init.usePackage = {
      # Text movement and manipulation
      move-text = {
        enable = true;
        package = epkgs: epkgs.move-text;
        defer = true;
        bind = {
          "M-S-<up>" = "move-text-up";
          "M-S-<down>" = "move-text-down";
        };
      };

      # Project management using built-in project.el
      # Additional configuration for project.el integration
      project = {
        enable = true;
        package = epkgs: epkgs.emacs; # Built-in package
        config = ''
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
        '';
      };

      # File tree explorer
      treemacs = {
        enable = true;
        package = epkgs: epkgs.treemacs;
        defer = true;
        command = [ "treemacs" "treemacs-select-window" ];
        config = ''
          (require 'treemacs)
        '';
      };

      treemacs-nerd-icons = {
        enable = true;
        package = epkgs: epkgs.treemacs-nerd-icons;
        after = [ "treemacs" ];
        defer = true;
      };

      treemacs-magit = {
        enable = true;
        package = epkgs: epkgs.treemacs-magit;
        after = [ "treemacs" "magit" ];
        defer = true;
      };


      treemacs-icons-dired = {
        enable = true;
        package = epkgs: epkgs.treemacs-icons-dired;
        after = [ "treemacs" ];
        defer = true;
      };

      # Git integration
      magit = {
        enable = true;
        package = epkgs: epkgs.magit;
        defer = true;
        command = [ "magit-status" "magit-log" "magit-diff" "magit-blame" ];
      };

      # GitHub integration
      forge = {
        enable = true;
        package = epkgs: epkgs.forge;
        after = [ "magit" ];
        init = ''
          (setq forge-add-default-sections nil)
          (setq forge-add-default-bindings nil)
        '';
      };

      # Git diff highlighting
      diff-hl = {
        enable = true;
        package = epkgs: epkgs.diff-hl;
        defer = true;
        hook = [
          "(find-file . diff-hl-mode)"
          "(dired-mode . diff-hl-dired-mode)"
          "(magit-post-refresh . diff-hl-magit-post-refresh)"
        ];
      };

      # Org mode and note-taking
      org = {
        enable = true;
        package = epkgs: epkgs.org;
        defer = true;
        config = ''
          (setq evil-want-C-i-jump nil)

          ;; Visual enhancements (à la Doom +pretty)
          (setq org-hide-emphasis-markers t)
          (setq org-pretty-entities t)
          (setq org-hide-leading-stars t)
          (setq org-startup-indented t)
          (setq org-fontify-done-headline t)
          (set-face-attribute 'org-headline-done nil :strike-through t)
          (with-eval-after-load 'org-agenda
            (set-face-attribute 'org-agenda-done nil :strike-through t))
          (setq org-fontify-quote-and-verse-blocks t)
          (setq org-fontify-whole-heading-line t)
          (setq org-tags-column 0)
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

          (defun my/org-set-started-when-wip ()
            "Set STARTED when an entry enters WIP for the first time.
Use an active timestamp so the start time appears in the org-agenda timeline."
            (when (and (string= org-state "WIP")
                       (not (org-entry-get nil "STARTED")))
              (org-entry-put nil "STARTED" (format-time-string "<%Y-%m-%d %a %H:%M>"))))

          (defun my/org-set-state-timestamps ()
            "Set timestamps for state transitions that should appear in agenda."
            (my/org-set-started-when-wip))
          (add-hook 'org-after-todo-state-change-hook #'my/org-set-state-timestamps)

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

          (setq org-directory
                (let ((path "${config.modules.emacs.orgDirectory}"))
                  (if (string-prefix-p "~/" path)
                      (expand-file-name path)
                    path)))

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
          (setq org-roam-directory
                (let ((path "${config.modules.emacs.orgRoamDirectory}"))
                  (if (string-prefix-p "~/" path)
                      (expand-file-name path)
                    path)))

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
                                                   ((org-agenda-overriding-header "󰄬 Completed")
                                                     (org-agenda-skip-function 'my/org-agenda-skip-unless-done-closed-today)
                                                     (org-agenda-sorting-strategy '(category-up priority-down))))
                                             (todo "PROJ"
                                                   ((org-agenda-overriding-header "󰉋 Projects")))
                                             (alltodo ""
                                                      ((org-agenda-overriding-header "󰔟 Upcoming")
                                                       (org-agenda-skip-function 'my/org-agenda-skip-unless-upcoming)
                                                       (org-agenda-sorting-strategy '(timestamp-up category-up priority-down))
                                                       (org-agenda-prefix-format '((todo . " %(my/org-agenda-entry-timestamp) %i %s")))))
                                              ))))
        '';
      };

      org-ql = {
        enable = true;
        package = epkgs: epkgs.org-ql;
        after = [ "org" ];
        defer = true;
        command = [
          "org-ql-search"
          "org-ql-sparse-tree"
          "org-ql-view"
          "org-ql-view-sidebar"
        ];
      };

      org-roam = {
        enable = true;
        package = epkgs: epkgs.org-roam;
        after = [ "org" ];
      };

      org-modern = {
        enable = true;
        package = epkgs: epkgs.org-modern;
        after = [ "org" ];
        hook = [
          "(org-mode . org-modern-mode)"
          "(org-agenda-finalize . org-modern-agenda)"
        ];
        config = ''
          ;; org-startup-indented enables indent-mode, which conflicts with
          ;; org-modern-hide-stars — disable it to avoid misalignment
          (setq org-modern-hide-stars nil)
        '';
      };

      # Dynamically show/hide emphasis markers based on cursor position
      org-appear = {
        enable = true;
        package = epkgs: epkgs.org-appear;
        after = [ "org" ];
        hook = [ "(org-mode . org-appear-mode)" ];
        config = ''
          (setq org-appear-autolinks t)
          (setq org-appear-autosubmarkers t)
          (setq org-appear-autoentities t)
        '';
      };

      # Code formatting
      apheleia = {
        enable = true;
        package = epkgs: epkgs.apheleia;
        defer = true;
        hook = [ "(prog-mode . apheleia-mode)" ];
      };
    };
  };
}
