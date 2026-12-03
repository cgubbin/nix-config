;;; threads.el -*- lexical-binding: t; -*-
;; Project system: work capture keys (thread, milestone, bug, report, ADR), the inbox's project
;; property, the work agenda "d" and the dashboard command on SPC n d.
(require 'cl-lib)
(require 'org-roam)
(require 'org-roam-capture)
(require 'org-agenda)

(defun kit/test-work-write-fixture (type body)
  (let ((file (kit/work-template-file type)))
    (make-directory (file-name-directory file) t)
    (write-region body nil file nil 'silent)))

;; Every work key exists under the "w" group, and "a" (ADR) reads templates/adr.org.
(cl-assert (assoc "w" org-roam-capture-templates))
(dolist (spec kit/work-note-types)
  (cl-assert (assoc (car spec) org-roam-capture-templates) nil "Missing work key %s" (car spec)))

;; Each key makes <timestamp>-<type>-<slug>.org with its filetags and the fixture body.
(dolist (spec (cons '("a" "adr" "Architecture decision record" "adr:decision") kit/work-note-types))
  (pcase-let* ((`(,key ,type ,_ ,tags) spec)
               (title (concat "Work " type " smoke")))
    (kit/test-work-write-fixture type (format "* Fixture body for %s\n" type))
    (let* ((file (kit/test-learning-capture key title))
           (text (kit/test-file-text file)))
      (cl-assert (string-match-p (format "\\`[0-9]\\{14\\}-%s-work_%s_smoke\\.org\\'" type type)
                                 (file-name-nondirectory file))
                 nil "Unexpected filename for %s: %s" key file)
      (cl-assert (string-match-p (regexp-quote (format "#+filetags: :%s:" tags)) text)
                 nil "Wrong filetags for %s: %s" key text)
      (cl-assert (string-match-p (regexp-quote (format "* Fixture body for %s" type)) text)
                 nil "Body for %s was not the fixture: %s" key text))))

;; A missing template stops the capture with an error naming the file.
(let ((missing (kit/work-template-file "report")))
  (delete-file missing)
  (let ((message (condition-case err
                     (progn (kit/test-learning-capture "wr" "Work report missing") nil)
                   (error (error-message-string err)))))
    (cl-assert (and message (string-match-p (regexp-quote missing) message))
               nil "Missing template did not fail naming %s: %S" missing message))
  (when-let ((buffer (seq-find (lambda (b) (buffer-local-value 'org-capture-mode b)) (buffer-list))))
    (with-current-buffer buffer (org-capture-kill))))

;; Inbox items carry a PROJECT property (empty outside a project).
(cl-assert (string-match-p ":PROJECT: %(kit/org-capture-project-root)"
                           (nth 4 (assoc "i" org-capture-templates))))

;; The work agenda: NEXT and WAITING without backlog, then the inbox.
(let ((command (assoc "d" org-agenda-custom-commands)))
  (cl-assert command nil "No agenda command d")
  (cl-assert (equal (mapcar #'cadr (nth 2 command)) '("-backlog/NEXT" "-backlog/WAITING" "LEVEL=2"))))

;; SPC n d runs the dashboard command.
(cl-assert (eq (lookup-key doom-leader-map (kbd "n d")) #'kit/dashboard))

;; The dashboard command runs scripts/dashboard and shows its output beside the agenda.
(let ((script (expand-file-name "scripts/dashboard" org-directory)))
  (make-directory (file-name-directory script) t)
  (write-region "#!/bin/sh\nprintf '#+title: Dashboard\\n* Threads (0 active)\\n' > \"$(dirname \"$0\")/../dashboard.org\"\n"
                nil script nil 'silent)
  (set-file-modes script #o755)
  (kit/dashboard)
  (cl-assert (equal (buffer-file-name (window-buffer (frame-first-window))) (kit/dashboard-file)))
  (cl-assert (get-buffer org-agenda-buffer-name))
  ;; Regenerating replaces a visited, unmodified dashboard without asking.
  (write-region "#!/bin/sh\nprintf '#+title: Dashboard\\n* Threads (2 active)\\n' > \"$(dirname \"$0\")/../dashboard.org\"\n"
                nil script nil 'silent)
  (kit/dashboard)
  (with-current-buffer (get-file-buffer (kit/dashboard-file))
    (cl-assert (string-match-p "2 active" (buffer-string))))
  ;; A failing script is reported, not shown as a stale dashboard.
  (write-region "#!/bin/sh\nexit 3\n" nil script nil 'silent)
  (cl-assert (condition-case nil (progn (kit/dashboard) nil) (user-error t))))
