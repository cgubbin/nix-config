;;; roam-ui.el -*- lexical-binding: t; -*-
;; Browser view of the notes: org-roam-ui serves the graph and rendered notes from the daemon on
;; http://localhost:35901 (websocket 35903). Under WSL, Windows reaches it through localhost
;; forwarding, so a Windows browser can view the notes without a GUI Emacs frame (a PGTK daemon
;; exits when a WSLg display connection closes). Read-only: editing stays in Emacs.
(use-package! org-roam-ui
  :after org-roam
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start nil))

(defun kit/org-roam-ui-start ()
  "Start the org-roam-ui server once, without opening a browser."
  (require 'org-roam)
  (require 'org-roam-ui)
  (kit/org-roam-ui-palette)
  ;; Serve the patched app (display math), built by Nix; see _org-roam-ui-app.nix.
  (when (bound-and-true-p kit/org-roam-ui-app-dir)
    (setq org-roam-ui-app-build-dir kit/org-roam-ui-app-dir))
  (unless org-roam-ui-mode
    (org-roam-ui-mode 1)))

;; Serve from the daemon as soon as it is up.
(when (daemonp)
  (add-hook 'emacs-startup-hook #'kit/org-roam-ui-start))

;; The daemon has only terminal frames, so syncing the theme sends rounded, partly wrong colours.
;; Send the theme's exact palette instead (Catppuccin; falls back to syncing for other themes).
(defconst kit/org-roam-ui-catppuccin-roles
  '((bg . base) (bg-alt . mantle) (fg . text) (fg-alt . subtext0)
    (red . red) (orange . peach) (yellow . yellow) (green . green)
    (cyan . teal) (blue . blue) (violet . mauve) (magenta . pink))
  "org-roam-ui colour roles and the Catppuccin colours that fill them.")

(defun kit/org-roam-ui-palette ()
  "Set org-roam-ui's theme to the exact Catppuccin palette, when Catppuccin is loaded."
  (when (fboundp 'catppuccin-get-color)
    (setq org-roam-ui-sync-theme nil
          org-roam-ui-custom-theme
          (mapcar (lambda (role) (cons (car role) (catppuccin-get-color (cdr role))))
                  kit/org-roam-ui-catppuccin-roles))))

(with-eval-after-load 'org-roam-ui
  (kit/org-roam-ui-palette))
