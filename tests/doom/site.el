;;; site.el -*- lexical-binding: t; -*-
;; Notes site: SPC n e builds the current note's page and opens it in the browser; callouts are
;; coloured in Org buffers and boxed in PDF exports.
(require 'cl-lib)

;; SPC n e runs the site command.
(cl-assert (eq (lookup-key doom-leader-map (kbd "n e")) #'kit/notes-site-open))

;; A buffer that is not a note in roam/ is refused, and nothing is opened.
(let ((opened nil) (kit/notes-site-browse-function (lambda (p) (setq opened p))))
  (with-temp-buffer
    (cl-assert (condition-case nil (progn (kit/notes-site-open) nil) (user-error t))
               nil "A non-note buffer was not refused"))
  (cl-assert (null opened)))

;; In a note, the command saves it, runs export/site.sh --note FILE and opens the printed page.
(let* ((roam (expand-file-name "roam" org-directory))
       (note (expand-file-name "20261207000000-site_smoke.org" roam))
       (script (expand-file-name "export/site.sh" org-directory))
       (args-file (make-temp-file "site-args"))
       (opened nil)
       (kit/notes-site-browse-function (lambda (p) (setq opened p))))
  (make-directory roam t)
  (make-directory (file-name-directory script) t)
  (write-region (format "#!/bin/sh\necho \"$@\" > %s\necho building\necho /tmp/site/page.html\n" args-file)
                nil script nil 'silent)
  (set-file-modes script #o755)
  (with-current-buffer (find-file-noselect note)
    (erase-buffer)
    (insert "#+title: Site smoke\nUnsaved text.\n")
    (kit/notes-site-open)
    (cl-assert (not (buffer-modified-p)) nil "The note was not saved first")
    (with-timeout (20 (error "The site build did not finish"))
      (while (not opened) (accept-process-output nil 0.1)))
    (cl-assert (equal opened "/tmp/site/page.html") nil "Opened %S, not the printed page" opened)
    (cl-assert (equal (string-trim (with-temp-buffer (insert-file-contents args-file) (buffer-string)))
                      (concat "--note " (file-truename note))))
    ;; A failing build is reported and opens nothing.
    (setq opened nil)
    (write-region "#!/bin/sh\necho broken >&2\nexit 3\n" nil script nil 'silent)
    (kit/notes-site-open)
    (with-timeout (20 (error "The failing build did not finish"))
      (while (process-live-p (get-process "notes-site")) (accept-process-output nil 0.1)))
    (accept-process-output nil 0.2)
    (cl-assert (null opened) nil "A failed build opened %S" opened)
    (set-buffer-modified-p nil)
    (kill-buffer)))

;; Callouts are coloured in Org buffers: body and begin line carry the type's faces.
(with-temp-buffer
  (insert "* Note\n#+begin_caveat\nWatch out.\n#+end_caveat\nAfter.\n")
  (org-mode)
  (font-lock-ensure)
  (goto-char (point-min))
  (search-forward "Watch")
  (cl-assert (memq 'kit/callout-caveat (ensure-list (get-text-property (point) 'face)))
             nil "Callout body face missing: %S" (get-text-property (point) 'face))
  (goto-char (point-min))
  (search-forward "begin_caveat")
  (cl-assert (memq 'kit/callout-caveat-line (ensure-list (get-text-property (point) 'face))))
  (search-forward "After")
  (cl-assert (not (memq 'kit/callout-caveat (ensure-list (get-text-property (point) 'face))))
             nil "Text after the block is coloured as a callout"))

;; Callouts export to PDF as boxed, labelled environments.
(let* ((root (make-temp-file "callout-pdf" t))
       (file (expand-file-name "callout.org" root)))
  (with-current-buffer (find-file-noselect file)
    (insert "#+title: Callout export\n#+options: toc:nil\n* Result\n#+begin_key\nThe residue is rank one.\n#+end_key\n")
    (save-buffer)
    (condition-case err
        (org-latex-export-to-pdf)
      (error (error "Callout PDF export failed: %s\n%s" (error-message-string err)
                    (if-let ((log (get-buffer "*Org PDF LaTeX Output*")))
                        (with-current-buffer log (buffer-string)) "missing log"))))
    (let ((pdf (expand-file-name "callout.pdf" root)))
      (cl-assert (file-exists-p pdf) nil "No PDF from a note with a callout")
      (with-temp-buffer
        (call-process "pdftotext" nil t nil pdf "-")
        (cl-assert (string-match-p "KEY RESULT" (buffer-string)) nil "PDF lacks the callout label: %s" (buffer-string))
        (cl-assert (string-match-p "rank one" (buffer-string)))))
    (set-buffer-modified-p nil)
    (kill-buffer)))

;; SPC n g updates the site (site.sh with no arguments) and opens its graph page.
(cl-assert (eq (lookup-key doom-leader-map (kbd "n g")) #'kit/notes-site-graph))
(let* ((script (expand-file-name "export/site.sh" org-directory))
       (args-file (make-temp-file "site-args"))
       (opened nil)
       (kit/notes-site-browse-function (lambda (p) (setq opened p))))
  (make-directory (file-name-directory script) t)
  (write-region (format "#!/bin/sh\necho \"[$*]\" > %s\necho built\n" args-file) nil script nil 'silent)
  (set-file-modes script #o755)
  (kit/notes-site-graph)
  (with-timeout (20 (error "The site update did not finish"))
    (while (not opened) (accept-process-output nil 0.1)))
  (cl-assert (equal opened (expand-file-name "export/site/graph.html" org-directory)) nil "Opened %S" opened)
  (cl-assert (equal (string-trim (with-temp-buffer (insert-file-contents args-file) (buffer-string))) "[]")
             nil "site.sh was not run without arguments"))
