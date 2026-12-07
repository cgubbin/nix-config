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
