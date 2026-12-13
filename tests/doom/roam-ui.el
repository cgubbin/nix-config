;;; roam-ui.el -*- lexical-binding: t; -*-
;; org-roam-ui serves from the daemon without opening a browser, and follows and updates on save.
(require 'cl-lib)
(kit/org-roam-ui-start)
(cl-assert (bound-and-true-p org-roam-ui-mode) nil "org-roam-ui-mode is not on in the daemon")
(cl-assert (not org-roam-ui-open-on-start) nil "org-roam-ui would open a browser on start")
(cl-assert (and org-roam-ui-follow org-roam-ui-update-on-save) nil "org-roam-ui does not follow or update on save")
(cl-assert (process-live-p (get-process "httpd")) nil "org-roam-ui's HTTP server is not listening")
;; Starting again is harmless.
(kit/org-roam-ui-start)
(cl-assert (bound-and-true-p org-roam-ui-mode))
;; The exact Catppuccin palette is sent, not a synced approximation.
(cl-assert (not org-roam-ui-sync-theme) nil "org-roam-ui still syncs the approximated theme")
(cl-assert (equal (alist-get 'bg org-roam-ui-custom-theme) (catppuccin-get-color 'base))
           nil "org-roam-ui background is not Catppuccin's base: %S" org-roam-ui-custom-theme)
(cl-assert (= (length org-roam-ui-custom-theme) 12))
;; The bundled renderer shows \[ ... \] and $$ ... $$ as display math (Nix patch).
(cl-assert (equal org-roam-ui-app-build-dir kit/org-roam-ui-app-dir) nil "org-roam-ui serves %s, not the patched app" org-roam-ui-app-build-dir)
(let* ((dir (expand-file-name "_next/static/chunks" org-roam-ui-app-build-dir))
       (hits (seq-filter (lambda (f) (with-temp-buffer (insert-file-contents f)
                                                        (search-forward "kitDisplay?\"div.math.math-display\"" nil t)))
                         (directory-files dir t "\\.js\\'"))))
  (cl-assert (= (length hits) 1) nil "display-math patch found in %d files" (length hits)))
