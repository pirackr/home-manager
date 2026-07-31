;;; early-init.el --- Emacs early configuration -*- lexical-binding: t; -*-
;;
;;; Commentary:
;;
;; Directly edited configuration file (dotfiles/emacs/early-init.el).
;; Managed by Home Manager via an out-of-store symlink.
;;
;;; Code:

(setq package-quickstart t
      package-quickstart-file "hm-package-quickstart.el")


;; Avoid expensive frame resizing. Inspired by Doom Emacs.
(setq frame-inhibit-implied-resize t)

;; Performance optimizations
(setq gc-cons-threshold 100000000)  ;; 100mb during startup
(setq gc-cons-percentage 0.6)
(setq read-process-output-max (* 1024 1024))  ;; 1mb

;; Defer file-name handlers during startup for faster I/O (restored after init)
(defvar hm--file-name-handler-alist file-name-handler-alist)
(setq file-name-handler-alist nil)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq file-name-handler-alist hm--file-name-handler-alist)
            (makunbound 'hm--file-name-handler-alist)))

;; Native compilation settings
(when (fboundp 'native-comp-available-p)
  (setq native-comp-async-report-warnings-errors 'silent)
  (setq native-comp-jit-compilation t)
  (setq native-comp-deferred-compilation t)
  (setq native-comp-speed 2)
  (setq native-comp-debug 0)
  ;; Set native-comp cache directory to avoid permission issues
  (when (fboundp 'startup-redirect-eln-cache)
    (startup-redirect-eln-cache
      (convert-standard-filename
       (expand-file-name "var/eln-cache/" user-emacs-directory)))))

;;; early-init.el ends here
