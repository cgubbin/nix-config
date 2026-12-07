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
  (unless org-roam-ui-mode
    (org-roam-ui-mode 1)))

;; Serve from the daemon as soon as it is up.
(when (daemonp)
  (add-hook 'emacs-startup-hook #'kit/org-roam-ui-start))
