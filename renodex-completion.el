;;; renodex-completion.el --- Completion and help for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; Completion-at-point for Renode Monitor commands, peripherals, object
;; methods, variables and @-paths.  Candidates come from a static command
;; list plus the live Monitor (via `renodex-monitor-eval'), cached with a
;; TTL.  Works with built-in `completion-at-point' and with company-mode
;; through `company-capf' when company is installed (soft dependency).
;;
;; Eldoc shows the first line of `help <symbol>'; `renodex-describe'
;; shows the full help text in a popup buffer.

;;; Code:

(require 'cl-lib)
(require 'project nil t)
(require 'renodex-vars)
(require 'renodex-monitor)

(declare-function renodex--parse-peripherals "renodex-extras")
(declare-function renodex--parse-machines "renodex-extras")

(defcustom renodex-completion-cache-ttl 5
  "Seconds to cache live completion data from the Monitor."
  :group 'renodex
  :type 'number)

(defvar renodex--completion-cache nil
  "Alist of cache KEY to (TIME . VALUE).")

(defun renodex-refresh-completion-cache ()
  "Drop all cached completion data."
  (interactive)
  (setq renodex--completion-cache nil))

(defun renodex--cached (key producer)
  "Return cached value for KEY, calling PRODUCER (and caching) on miss/expiry."
  (let ((entry (assoc key renodex--completion-cache))
        (now (float-time)))
    (if (and entry (< (- now (car (cdr entry))) renodex-completion-cache-ttl))
        (cdr (cdr entry))
      (let ((value (funcall producer)))
        (setq renodex--completion-cache
              (cons (cons key (cons now value))
                    (assoc-delete-all key renodex--completion-cache)))
        value))))

;;; Parsers

(defconst renodex--help-line-regexp
  "^\\([0-9A-Za-z_?]+\\) *: \\(.*\\)$"
  "Regexp matching a command line in `help' output.")

(defun renodex--parse-help-table (output)
  "Parse `help' OUTPUT into an alist of (COMMAND . DESCRIPTION)."
  (let ((result nil))
    (with-temp-buffer
      (insert output)
      (goto-char (point-min))
      (while (re-search-forward renodex--help-line-regexp nil t)
        (push (cons (match-string 1) (match-string 2)) result)))
    (nreverse result)))

(defconst renodex--printenv-var-regexp
  "^\t[A-Za-z0-9_.]+ \\([0-9A-Za-z_.]+\\) = "
  "Regexp matching a variable line in `printenv' output.")

(defconst renodex--printenv-macro-regexp
  "^\t\\([0-9A-Za-z_.]+\\)$"
  "Regexp matching a macro name line in `printenv' output.")

(defun renodex--parse-printenv (output)
  "Parse `printenv' OUTPUT into (VARIABLES . MACROS), name lists."
  (let ((variables nil) (macros nil) (section nil))
    (with-temp-buffer
      (insert output)
      (goto-char (point-min))
      (while (not (eobp))
        (cond
         ((looking-at-p "^Variables:") (setq section 'vars))
         ((looking-at-p "^Macros:") (setq section 'macros))
         ((eq section 'vars)
          (when (looking-at renodex--printenv-var-regexp)
            (push (match-string 1) variables)))
         ((eq section 'macros)
          (when (looking-at renodex--printenv-macro-regexp)
            (push (match-string 1) macros))))
        (forward-line 1)))
    (cons (nreverse variables) (nreverse macros))))

(defconst renodex--method-line-regexp
  "^ - [^ ]+ \\([0-9A-Za-z_]+\\)\\(?: (\\(.*\\))\\)?$"
  "Regexp matching a method or property line in object introspection output.")

(defun renodex--parse-object-members (output)
  "Parse bare-object OUTPUT into an alist of (NAME . SIGNATURE)."
  (let ((result nil))
    (with-temp-buffer
      (insert output)
      (goto-char (point-min))
      (while (re-search-forward renodex--method-line-regexp nil t)
        (push (cons (match-string 1)
                    (or (match-string 2) ""))
              result)))
    (nreverse result)))

;;; Live candidate sources

(defun renodex--help-table ()
  "Cached alist of (COMMAND . DESCRIPTION) from `help'."
  (renodex--cached 'help-table
                   (lambda ()
                     (if (renodex-monitor-process)
                         (renodex--parse-help-table
                          (renodex-monitor-eval "help" 10))
                       nil))))

(defun renodex--live-peripherals ()
  "Cached list of peripheral names from `peripherals'."
  (renodex--cached 'peripherals
                   (lambda ()
                     (if (renodex-monitor-process)
                         (mapcar #'car (renodex--parse-peripherals
                                        (renodex-monitor-eval "peripherals")))
                       nil))))

(defun renodex--live-machines ()
  "Cached list of machine names from `mach'."
  (renodex--cached 'machines
                   (lambda ()
                     (if (renodex-monitor-process)
                         (mapcar #'cdr (renodex--parse-machines
                                        (renodex-monitor-eval "mach")))
                       nil))))

(defun renodex--live-variables ()
  "Cached cons (VARIABLES . MACROS) from `printenv'."
  (renodex--cached 'printenv
                   (lambda ()
                     (if (renodex-monitor-process)
                         (renodex--parse-printenv (renodex-monitor-eval "printenv"))
                       '(nil . nil)))))

(defun renodex--object-members (object)
  "Cached alist of (MEMBER . SIGNATURE) for OBJECT."
  (renodex--cached (intern (concat "object-" object))
                   (lambda ()
                     (renodex--parse-object-members
                      (renodex-monitor-eval object 10)))))

(defun renodex--renode-path-dirs ()
  "Directories of the Monitor's internal PATH, or nil."
  (renodex--cached 'renode-path-dirs
                   (lambda ()
                     (when (renodex-monitor-process)
                       (let ((out (renodex-monitor-eval "path")))
                         (when (string-match "Current 'PATH' value is: \\(.*\\)"
                                             out)
                           (cl-remove-if-not
                            #'file-directory-p
                            (split-string (match-string 1 out) ";" t))))))))

(defun renodex--path-dirs ()
  "Directories to complete @-paths against."
  (let ((dirs (list default-directory)))
    (when-let ((project (and (fboundp 'project-current) (project-current))))
      (push (project-root project) dirs))
    (when (buffer-file-name)
      (push (file-name-directory (buffer-file-name)) dirs))
    (when-let ((roots (renodex--renode-path-dirs)))
      (setq dirs (append roots dirs)))
    (delete-dups (mapcar #'expand-file-name dirs))))

(defun renodex--path-files (dir)
  "Cached recursive file list of DIR, relative to DIR."
  (renodex--cached (intern (concat "files-" dir))
                   (lambda ()
                     (if (file-directory-p dir)
                         (mapcar (lambda (f) (file-relative-name f dir))
                                 (directory-files-recursively dir "\\`[^.]"))
                       nil))))

(defun renodex--path-candidates (prefix)
  "@-path candidates starting with PREFIX, from all known base directories."
  (let ((files nil))
    (dolist (dir (renodex--path-dirs))
      (setq files (append files (renodex--path-files dir))))
    (cl-remove-if-not (lambda (f) (string-prefix-p prefix f))
                      (delete-dups files))))

;;; CAPF

(defun renodex--dotted-symbol ()
  (save-excursion
    (let ((end (progn (skip-chars-forward "0-9A-Za-z_.$") (point)))
          (start (progn (skip-chars-backward "0-9A-Za-z_.$") (point))))
      (when (> end start)
        (buffer-substring-no-properties start end)))))

(defun renodex--command-position-p (start)
  "Non-nil if START is at a command position (only whitespace/; before it)."
  (string-match-p "\\`[ \t;]*\\'"
                  (buffer-substring-no-properties (line-beginning-position) start)))

(defun renodex--object-before-point ()
  "Object token before the current symbol, or nil."
  (save-excursion
    (skip-chars-backward " \t")
    (let ((end (point)))
      (skip-chars-backward "0-9A-Za-z_.")
      (let ((obj (string-trim-right
                  (buffer-substring-no-properties (point) end) "\\.")))
        (when (and (> (length obj) 0)
                   (or (bolp) (memq (char-before) '(?\s ?\t ?\;))))
          obj)))))

(defun renodex--annotate (table)
  "Return an annotation function looking descriptions up in TABLE (alist)."
  (lambda (candidate)
    (when-let ((desc (cdr (assoc candidate table))))
      (concat " " desc))))

(defun renodex--help-doc-buffer (candidate)
  "Return a buffer with the Monitor `help' output for CANDIDATE."
  (let ((buffer (get-buffer-create "*renodex-help*"))
        (text (if (renodex-monitor-process)
                  (renodex-monitor-eval (concat "help " candidate) 10)
                (cdr (assoc candidate (renodex--help-table))))))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert (or text (format "No help available for %s" candidate)))
        (goto-char (point-min))
        (special-mode))
      buffer)))

(defun renodex--repl-entry-names ()
  "Entry names defined in the current .repl buffer."
  (let ((names nil))
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "^\\(?:local[ \t]+\\)?\\([A-Za-z_][0-9A-Za-z_]*\\)[ \t]*:"
                                nil t)
        (push (match-string 1) names)))
    (nreverse names)))

(defun renodex-completion-at-point ()
  "Completion-at-point function for renodex modes.
Completes Monitor commands, peripherals, machines, variables, object
members and @-paths."
  (cond
   ;; @-path completion
   ((looking-back "@\\([^ \t\n;]*\\)" (line-beginning-position))
    (list (match-beginning 1) (point)
          (renodex--path-candidates (match-string 1))
          :category 'file))
   ;; $variable / $macro completion
   ((looking-back "\\$\\([0-9A-Za-z_.]*\\)" (line-beginning-position))
    (let ((vars (renodex--live-variables)))
      (list (match-beginning 1) (point)
            (append (car vars) (cdr vars)))))
   ;; command or method position
   (t
    (let ((symbol-start (save-excursion
                          (skip-chars-backward "0-9A-Za-z_.")
                          (point))))
      (if (renodex--command-position-p symbol-start)
          (let* ((table (renodex--help-table))
                 (candidates
                  (if (derived-mode-p 'renodex-repl-mode)
                      (append renodex-repl-keywords (renodex--repl-entry-names))
                    (append renodex-resc-commands renodex-resc-aliases
                            renodex-resc-roots
                            (renodex--live-peripherals)
                            (renodex--live-machines)))))
            (list symbol-start (point)
                  (delete-dups candidates)
                  :annotation-function (renodex--annotate table)
                  :company-doc-buffer #'renodex--help-doc-buffer))
        ;; method/member position: the token before the current symbol is the object
        (when-let ((object (save-excursion
                             (goto-char symbol-start)
                             (renodex--object-before-point))))
          (let ((members (when (renodex-monitor-process)
                           (renodex--object-members object))))
            (when members
              (list symbol-start (point)
                    (mapcar #'car members)
                    :annotation-function (renodex--annotate members)
                    :company-doc-buffer #'renodex--help-doc-buffer)))))))))

;;; Eldoc and describe

(defun renodex-eldoc (callback &rest _ignored)
  "Eldoc documentation for the symbol at point: first line of `help'."
  (when (and (renodex-monitor-process)
             (not (eq (char-before) ?$)))
    (when-let ((symbol (renodex--dotted-symbol)))
      (let ((table (renodex--help-table)))
        (when-let ((desc (cdr (assoc (car (split-string symbol "\\.")) table))))
          (funcall callback (string-trim desc)))))))

(defun renodex-describe (thing)
  "Show Monitor `help' for THING (default: symbol at point) in a popup."
  (interactive
   (list (read-string "Describe: "
                      (or (renodex--dotted-symbol) "")
                      'renodex--command-history)))
  (pop-to-buffer (renodex--help-doc-buffer thing)))

;;; Mode wiring

(defun renodex--setup-completion ()
  "Enable completion and eldoc in the current renodex buffer."
  (add-hook 'completion-at-point-functions #'renodex-completion-at-point nil t)
  (add-hook 'eldoc-documentation-functions #'renodex-eldoc nil t)
  (when (and (fboundp 'company-capf) (boundp 'company-backends))
    (setq-local company-backends (cons 'company-capf company-backends))))

(dolist (hook '(renodex-resc-mode-hook renodex-repl-mode-hook
                renodex-monitor-mode-hook))
  (add-hook hook #'renodex--setup-completion))

(provide 'renodex-completion)
;;; renodex-completion.el ends here
