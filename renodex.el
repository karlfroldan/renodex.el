;;; renodex.el --- Emacs integration for the Renode simulator -*- lexical-binding: t; -*-

;; Package-Requires: ((emacs "29.1"))
;; Version: 0.1

;;; Commentary:

;; renodex provides major modes for Renode script (.resc) and platform
;; description (.repl) files, and runs Renode headless from Emacs with a
;; comint buffer connected to its Monitor socket.
;;
;; Quickstart: open a .resc file, then M-x renodex-start.  The Renode log
;; appears in *renodex-log* and the Monitor in *renodex-monitor*.  From a
;; .resc buffer use C-c C-R i to include the current file, C-c C-R x to
;; start the emulation, C-c C-R p to pause and C-c C-R q to quit.

;;; Code:

(require 'renodex-vars)
(require 'renodex-resc)
(require 'renodex-repl)
(require 'renodex-monitor)
(require 'renodex-process)
(require 'renodex-extras)
(require 'renodex-completion)

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.resc\\'" . renodex-resc-mode))

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.repl\\'" . renodex-repl-mode))

(provide 'renodex)
;;; renodex.el ends here
