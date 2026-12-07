;;; renodex-resc.el --- Major mode for Renode scripts (.resc) -*- lexical-binding: t; -*-

;;; Commentary:

;; Font-lock and syntax for Renode Monitor scripts (.resc).  The lexical
;; elements mirror renode's Tokenizer.cs: comments start with # or :,
;; strings are "..." or '...', multiline blocks use """...""", variables
;; are $name, paths are @path, and `cmd` is command substitution.

;;; Code:

(require 'renodex-vars)

(defvar renodex-resc-mode-syntax-table
  (let ((table (make-syntax-table)))
    (modify-syntax-entry ?# "<" table)
    (modify-syntax-entry ?\" "\"" table)
    (modify-syntax-entry ?' "\"" table)
    table)
  "Syntax table for `renodex-resc-mode'.")

(defconst renodex-resc--commands-regexp
  (concat "\\(?:^\\|[;][ \t]*\\)\\("
          (regexp-opt (append renodex-resc-commands renodex-resc-aliases))
          "\\)\\_>")
  "Regexp matching a built-in Monitor command at the start of a command.")

(defconst renodex-resc--font-lock-keywords
  `((,renodex-resc--commands-regexp 1 font-lock-keyword-face)
    ("`[^`\n]*`" 0 font-lock-preprocessor-face t)
    (,(concat "\\<\\(" (regexp-opt renodex-resc-roots) "\\)\\_>")
     1 font-lock-builtin-face)
    ("\\$[0-9A-Za-z_.]+" 0 font-lock-variable-name-face)
    ("@\\(?:\\\\ \\|[^; \t\n]\\)+" 0 font-lock-doc-face)
    ("<[^>\n]*>" 0 font-lock-constant-face)
    ("\\<0x[0-9A-Fa-f_]+\\>" 0 font-lock-constant-face)
    ("\\<[+-]?[0-9]+\\(?:\\.[0-9]+\\)?\\(?:e[+-]?[0-9]+\\)?\\>"
     0 font-lock-constant-face)
    ("\\<\\(?:true\\|True\\|false\\|False\\|null\\)\\>" 0 font-lock-constant-face)
    ("\\(?:^\\|[; \t]\\)\\(?:macro\\|runMacro\\|set\\)[ \t]+\\([0-9A-Za-z_.]+\\)"
     1 font-lock-function-name-face))
  "Font-lock keywords for `renodex-resc-mode'.")

(defconst renodex-resc--colon-comment-rules
  (syntax-propertize-rules
   ("\\(?:\\`\\|[ \t]\\)\\(:\\)" (1 "<")))
  "Mark a : at the start of a line or after whitespace as a comment starter.
This matches Tokenizer.cs, where ^:.* is a comment token, while keeping
colons inside literals (e.g. @https://... or 1:23:45) untouched.")

;;;###autoload
(define-derived-mode renodex-resc-mode prog-mode "RESC"
  "Major mode for Renode Monitor scripts (.resc).

\\{renodex-mode-map}"
  :syntax-table renodex-resc-mode-syntax-table
  :keymap renodex-mode-map
  (setq-local syntax-propertize-function renodex-resc--colon-comment-rules)
  (setq-local font-lock-defaults '(renodex-resc--font-lock-keywords))
  (setq-local comment-start "#")
  (setq-local comment-start-skip "#+ *"))

(provide 'renodex-resc)
;;; renodex-resc.el ends here
