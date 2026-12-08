;;; renodex.el --- Emacs integration for the Renode simulator -*- lexical-binding: t; -*-

;; Package-Requires: ((emacs "29.1"))
;; Version: 0.1

;;; Commentary:

;; renodex provides major modes with syntax highlighting for Renode
;; scripts (.resc) and platform description files (.repl), plus
;; completion-at-point for Monitor commands, $variables, @-paths and
;; REPL keywords.

;;; Code:

(require 'renodex-vars)
(require 'renodex-resc)
(require 'renodex-repl)
(require 'renodex-completion)

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.resc\\'" . renodex-resc-mode))

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.repl\\'" . renodex-repl-mode))

(provide 'renodex)
;;; renodex.el ends here
