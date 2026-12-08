;;; renodex-completion.el --- Completion for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; Completion-at-point for Renode Monitor commands, $variables and @-paths
;; in .resc files, and REPL keywords and entry names in .repl files.
;; All candidates are static or buffer-local; no running Renode is needed.
;;
;; Works with built-in `completion-at-point' and with company-mode through
;; `company-capf' when company is installed (soft dependency, no LSP).

;;; Code:

(require 'cl-lib)
(require 'project nil t)
(require 'renodex-vars)

(defcustom renodex-completion-cache-ttl 5
  "Seconds to cache @-path file listings."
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
  (let ((now (float-time))
        (entry (cdr (assoc key renodex--completion-cache))))
    (if (and entry (< (- now (car entry)) renodex-completion-cache-ttl))
        (cdr entry)
      (cdr (setf (alist-get key renodex--completion-cache)
                 (cons now (funcall producer)))))))

;;; @-path completion

(defun renodex--path-dirs ()
  "Directories to complete @-paths against."
  (delete-dups
   (mapcar #'expand-file-name
           (append (when (buffer-file-name)
                     (list (file-name-directory (buffer-file-name))))
                   (when-let ((project (and (fboundp 'project-current)
                                            (project-current))))
                     (list (project-root project)))
                   (list default-directory)))))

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

;;; Buffer-local sources

(defun renodex--buffer-variables ()
  "$variables and macros mentioned in the current buffer, without the $."
  (let ((vars nil))
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "\\$\\([0-9A-Za-z_.]+\\)" nil t)
        (push (match-string 1) vars)))
    (delete-dups (nreverse vars))))

(defun renodex--repl-entry-names ()
  "Entry names defined in the current .repl buffer."
  (let ((names nil))
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward renodex--repl-entry-header-regexp nil t)
        (push (match-string 1) names)))
    (nreverse names)))

;;; CAPF

(defun renodex--command-position-p (start)
  "Non-nil if START is at a command position (only whitespace/; before it)."
  (string-match-p "\\`[ \t;]*\\'"
                  (buffer-substring-no-properties (line-beginning-position) start)))

(defun renodex-completion-at-point ()
  "Completion-at-point function for renodex modes.
Completes Monitor commands, $variables and @-paths in .resc buffers;
REPL keywords and entry names in .repl buffers."
  (cond
   ;; @-path completion
   ((looking-back "@\\([^ \t\n;]*\\)" (line-beginning-position))
    (list (match-beginning 1) (point)
          (renodex--path-candidates (match-string 1))
          :category 'file))
   ;; $variable / $macro completion
   ((looking-back "\\$\\([0-9A-Za-z_.]*\\)" (line-beginning-position))
    (list (match-beginning 1) (point) (renodex--buffer-variables)))
   ;; command position
   (t
    (let ((symbol-start (save-excursion
                          (skip-chars-backward "0-9A-Za-z_.")
                          (point))))
      (when (renodex--command-position-p symbol-start)
        (list symbol-start (point)
              (delete-dups
               (if (derived-mode-p 'renodex-repl-mode)
                   (append renodex-repl-keywords (renodex--repl-entry-names))
                 (append renodex-resc-commands renodex-resc-aliases
                         renodex-resc-roots)))))))))

;;; Mode wiring

(defun renodex--setup-completion ()
  "Enable completion in the current renodex buffer."
  (add-hook 'completion-at-point-functions #'renodex-completion-at-point nil t)
  (when (and (fboundp 'company-capf) (boundp 'company-backends))
    (setq-local company-backends (cons 'company-capf company-backends))))

(dolist (hook '(renodex-resc-mode-hook renodex-repl-mode-hook))
  (add-hook hook #'renodex--setup-completion))

(provide 'renodex-completion)
;;; renodex-completion.el ends here
