;;; site.el -*- lexical-binding: t; -*-
;; Notes site: SPC n e rebuilds the current note's web page (export/site.sh in the vault) and opens
;; it in the browser, never in an Emacs frame (a PGTK daemon exits when a WSLg display closes).
;; SPC n g brings the site up to date and opens its graph page.
;; Callout blocks (key, caveat, evidence, open) get their own colours, as on the site.

(defvar kit/notes-site-browse-function #'kit/notes-site-browse
  "Function called with the absolute path of a built page to show it.")

(defun kit/notes-site--wsl-p ()
  (file-exists-p "/proc/sys/fs/binfmt_misc/WSLInterop"))

(defun kit/notes-site-browse (page)
  "Open PAGE in the browser: the Windows default browser under WSL, else xdg-open."
  (if (kit/notes-site--wsl-p)
      (let ((default-directory "/mnt/c/")
            (windows (string-trim (shell-command-to-string
                                   (concat "wslpath -w " (shell-quote-argument page))))))
        (call-process "/mnt/c/Windows/System32/cmd.exe" nil 0 nil "/c" "start" "" windows))
    (call-process "xdg-open" nil 0 nil page)))

(defun kit/notes-site--note-p (file)
  "Non-nil when FILE is an org note directly in the vault's roam/ folder."
  (and file
       (string-suffix-p ".org" file)
       (equal (file-name-directory (file-truename file))
              (file-name-as-directory (file-truename (expand-file-name "roam" org-directory))))))

(defun kit/notes-site-open ()
  "Save this note, rebuild its page in the notes site and open it in the browser."
  (interactive)
  (let ((file (buffer-file-name)))
    (unless (kit/notes-site--note-p file)
      (user-error "Not a note in %s" (expand-file-name "roam/" org-directory)))
    (save-buffer)
    (let ((script (expand-file-name "export/site.sh" org-directory))
          (output (get-buffer-create " *notes-site*")))
      (unless (file-executable-p script)
        (user-error "No site script: %s" script))
      (with-current-buffer output (erase-buffer))
      (message "Building the page for %s..." (file-name-nondirectory file))
      (make-process
       :name "notes-site" :buffer output :noquery t
       :command (list script "--note" file)
       :sentinel
       (lambda (process _event)
         (when (memq (process-status process) '(exit signal))
           (if (zerop (process-exit-status process))
               (let ((page (with-current-buffer output
                             (goto-char (point-max))
                             (string-trim (buffer-substring (line-beginning-position 0) (point-max))))))
                 (message "Opening %s" (file-name-nondirectory page))
                 (funcall kit/notes-site-browse-function page))
             (message "Notes site build failed; see the buffer \" *notes-site*\""))))))))

(defun kit/notes-site-graph ()
  "Bring the notes site up to date (changed pages and the graph) and open its graph page."
  (interactive)
  (let ((script (expand-file-name "export/site.sh" org-directory))
        (output (get-buffer-create " *notes-site*")))
    (unless (file-executable-p script)
      (user-error "No site script: %s" script))
    (save-some-buffers t (lambda () (kit/notes-site--note-p (buffer-file-name))))
    (with-current-buffer output (erase-buffer))
    (message "Updating the notes site...")
    (make-process
     :name "notes-site" :buffer output :noquery t
     :command (list script)
     :sentinel
     (lambda (process _event)
       (when (memq (process-status process) '(exit signal))
         (if (zerop (process-exit-status process))
             (let ((page (expand-file-name "export/site/graph.html" org-directory)))
               (message "Opening the notes graph")
               (funcall kit/notes-site-browse-function page))
           (message "Notes site build failed; see the buffer \" *notes-site*\"")))))))

(map! :leader
      :desc "Note as web page" "n e" #'kit/notes-site-open
      :desc "Notes graph (web)" "n g" #'kit/notes-site-graph)

;;; Callout blocks in Org buffers

(require 'color)
(require 'cl-lib)

(defconst kit/callout-colours
  '((key . "#89b4fa") (caveat . "#fab387") (evidence . "#a6e3a1") (open . "#cba6f7"))
  "Callout types and their colours (Catppuccin Mocha: blue, peach, green, mauve).")

(dolist (spec kit/callout-colours)
  (let ((face (intern (format "kit/callout-%s" (car spec))))
        (line (intern (format "kit/callout-%s-line" (car spec)))))
    (custom-declare-face face `((t :inherit org-block :extend t
                                   :background ,(format "%s" (cdr spec))))
                         (format "Body of a %s callout block." (car spec)) :group 'org-faces)
    (custom-declare-face line `((t :inherit org-block-begin-line :foreground ,(cdr spec) :weight bold))
                         (format "Begin and end lines of a %s callout block." (car spec)) :group 'org-faces)))

(defun kit/callout--background (colour)
  "COLOUR mixed 15% into the default background."
  (let ((bg (color-name-to-rgb (or (face-background 'default nil t) "#1e1e2e")))
        (fg (color-name-to-rgb colour)))
    (if (and bg fg)
        (apply #'color-rgb-to-hex (append (cl-mapcar (lambda (b f) (+ (* 0.85 b) (* 0.15 f))) bg fg) '(2)))
      colour)))

(defun kit/callout--matcher (type)
  "A font-lock matcher for whole TYPE blocks: group 1 is the body, 2 and 3 the begin and end lines."
  (lambda (limit)
    (let (found)
      (while (and (not found)
                  (re-search-forward (format "^[ \t]*#\\+begin_%s\\_>.*\n" type) limit t))
        (let ((begin (match-beginning 0)) (body (match-end 0)))
          (when (re-search-forward (format "^[ \t]*#\\+end_%s\\_>.*$" type) nil t)
            (set-match-data (list begin (point) body (match-beginning 0)
                                  begin body (match-beginning 0) (point)))
            (setq found t))))
      found)))

(defun kit/callout-fontify ()
  "Colour callout blocks in this Org buffer."
  (setq-local font-lock-multiline t)
  (dolist (spec kit/callout-colours)
    (let ((type (car spec)))
      (set-face-background (intern (format "kit/callout-%s" type)) (kit/callout--background (cdr spec)))
      (font-lock-add-keywords
       nil
       `((,(kit/callout--matcher type)
          (1 ',(intern (format "kit/callout-%s" type)) prepend)
          (2 ',(intern (format "kit/callout-%s-line" type)) prepend)
          (3 ',(intern (format "kit/callout-%s-line" type)) prepend)))
       'append))))

(add-hook 'org-mode-hook #'kit/callout-fontify)
