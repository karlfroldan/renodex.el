;;; renodex-repl.el --- Major mode for Renode platform files (.repl) -*- lexical-binding: t; -*-

;;; Commentary:

;; Font-lock, syntax and indentation for REPL platform description files.
;; The grammar follows renode's Grammar.cs/PreLexer.cs: entries are
;; `name: Type @ register point` with attributes indented in multiples of
;; four spaces, comments are // and /* */, strings are "..." and '''...'''.

;;; Code:

(require 'renodex-vars)

(defvar renodex-repl-mode-syntax-table
  (let ((table (make-syntax-table)))
    (modify-syntax-entry ?/ ". 124b" table)
    (modify-syntax-entry ?* ". 23" table)
    (modify-syntax-entry ?\" "\"" table)
    (modify-syntax-entry ?' "\"" table)
    table)
  "Syntax table for `renodex-repl-mode'.")

(defconst renodex-repl--keywords-regexp
  (concat "\\<\\(" (regexp-opt renodex-repl-keywords) "\\)\\_>")
  "Regexp matching a reserved REPL keyword.")

(defconst renodex-repl--booleans-regexp
  (concat "\\<\\(" (regexp-opt renodex-repl-booleans) "\\)\\_>")
  "Regexp matching a REPL boolean literal.")

(defconst renodex-repl--font-lock-keywords
  `((,renodex-repl--keywords-regexp 1 font-lock-keyword-face)
    (,(concat "\\<\\(?:init\\|preinit\\|reset\\)[ \t]+\\(add\\)\\s-*:")
     1 font-lock-keyword-face)
    ("^\\(?:local[ \t]+\\)?\\([A-Za-z_][0-9A-Za-z_]*\\)[ \t]*:"
     1 font-lock-function-name-face)
    ("^[ \t]+\\([A-Za-z_][0-9A-Za-z_]*\\)[ \t]*:"
     1 font-lock-variable-name-face)
    ("\\(?:^\\|[;{ \t]\\)new[ \t]+\\([0-9A-Za-z_.]+\\)"
     1 font-lock-type-face)
    ("\\<[A-Z][0-9A-Za-z_]*\\(?:\\.[0-9A-Za-z_]+\\)+\\>"
     0 font-lock-type-face)
    (,renodex-repl--booleans-regexp 1 font-lock-constant-face)
    ("\\<0x[0-9A-Fa-f_]+\\>" 0 font-lock-constant-face)
    ("\\<[+-]?[0-9][0-9_]*\\(?:\\.[0-9]+\\)?\\>" 0 font-lock-constant-face)
    ("<[^>\n]*>" 0 font-lock-constant-face)
    ("@\\|->" 0 font-lock-preprocessor-face))
  "Font-lock keywords for `renodex-repl-mode'.")

(defun renodex-repl-indent-line ()
  "Indent the current line in REPL style: multiples of four spaces.
A line following an entry or attribute header (ending in : or {) is
indented one level deeper; a line starting with } is indented one level
shallower than the previous line."
  (let* ((current (buffer-substring-no-properties
                   (line-beginning-position) (line-end-position)))
         (base
          (save-excursion
            (beginning-of-line)
            (if (bobp)
                0
              (forward-line -1)
              (while (and (not (bobp)) (looking-at-p "[ \t]*$"))
                (forward-line -1))
              (let* ((prev-text (buffer-substring-no-properties
                                 (line-beginning-position) (line-end-position)))
                     (prev (current-indentation))
                     (trimmed (string-trim-right prev-text)))
                (+ prev
                   (if (or (string-suffix-p ":" trimmed)
                           (string-suffix-p "{" trimmed)
                           ;; an entry header: name: Type @ reg ...
                           (string-match-p "^[A-Za-z_][0-9A-Za-z_]*[ \t]*:"
                                           prev-text))
                       4 0)))))))
    (indent-line-to (max 0 (- base (if (string-prefix-p "}" (string-trim-left current))
                                       4 0))))))

;;;###autoload
(define-derived-mode renodex-repl-mode prog-mode "REPL"
  "Major mode for Renode platform description files (.repl).

\\{renodex-mode-map}"
  :syntax-table renodex-repl-mode-syntax-table
  :keymap renodex-mode-map
  (setq-local font-lock-defaults '(renodex-repl--font-lock-keywords))
  (setq-local indent-line-function #'renodex-repl-indent-line)
  (setq-local indent-tabs-mode nil)
  (setq-local comment-start "//")
  (setq-local comment-start-skip "//+ *"))

(provide 'renodex-repl)
;;; renodex-repl.el ends here
