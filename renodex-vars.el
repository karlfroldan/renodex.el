;;; renodex-vars.el --- User options and syntax data for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; Shared defcustoms, keyword tables (taken from the Renode sources in
;; renode/) and the keymap used by all renodex modes.

;;; Code:

(defgroup renodex nil
  "Emacs integration for the Renode simulation framework."
  :group 'processes)

(declare-function renodex-start "renodex-process")
(declare-function renodex-include-script "renodex-monitor")
(declare-function renodex-send-region "renodex-monitor")
(declare-function renodex-send-buffer "renodex-monitor")
(declare-function renodex-send-command "renodex-monitor")
(declare-function renodex-show-monitor "renodex-monitor")
(declare-function renodex-start-emulation "renodex-monitor")
(declare-function renodex-pause-emulation "renodex-monitor")
(declare-function renodex-quit "renodex-process")
(declare-function renodex-uart-terminal "renodex-extras")
(declare-function renodex-status "renodex-extras")
(declare-function renodex-describe "renodex-completion")

(defcustom renodex-program "renode"
  "Name or path of the Renode executable."
  :type 'string)

(defcustom renodex-port 5555
  "TCP port on which the Renode Monitor listens when run headless."
  :type 'natnum)

(defcustom renodex-extra-args nil
  "Additional command line arguments passed to Renode on start."
  :type '(repeat string))

(defconst renodex-resc-commands
  '("alias" "allowPrivates" "analyzers" "autoSave" "commandFromHistory"
    "createPlatform" "currentTime" "displayImage" "execute" "help" "history"
    "include" "lastLog" "log" "logFile" "logLevel" "mach" "macro"
    "numbersMode" "path" "pause" "peripherals" "printenv" "python" "quit"
    "repeatLast" "require" "resd" "reverseExecMode" "runMacro" "set"
    "setAndRevertAfter" "showAnalyzer" "start" "string" "tags" "ui" "using"
    "verboseMode" "version" "watch")
  "Built-in Monitor commands, from renode Monitor.cs and Commands/*.cs.")

(defconst renodex-resc-aliases
  '("?" "c" "h" "i" "logF" "p" "peri" "privs" "py" "q" "rl" "s" "sa"
    "sara" "str" "w")
  "Single-word aliases of built-in Monitor commands.")

(defconst renodex-resc-roots
  '("emulation" "machine" "sysbus" "connector")
  "Top-level emulation objects addressable in the Monitor.")

(defconst renodex-repl-keywords
  '("using" "new" "as" "local" "preinit" "init" "reset" "none" "empty")
  "Reserved words of the REPL format (renode Grammar.cs Keywords).")

(defconst renodex-repl-booleans
  '("true" "True" "false" "False")
  "Boolean literals of the REPL format.")

(defvar renodex-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "C-c C-R s") #'renodex-start)
    (define-key map (kbd "C-c C-R i") #'renodex-include-script)
    (define-key map (kbd "C-c C-R r") #'renodex-send-region)
    (define-key map (kbd "C-c C-R b") #'renodex-send-buffer)
    (define-key map (kbd "C-c C-R m") #'renodex-send-command)
    (define-key map (kbd "C-c C-R v") #'renodex-show-monitor)
    (define-key map (kbd "C-c C-R x") #'renodex-start-emulation)
    (define-key map (kbd "C-c C-R p") #'renodex-pause-emulation)
    (define-key map (kbd "C-c C-R q") #'renodex-quit)
    (define-key map (kbd "C-c C-R u") #'renodex-uart-terminal)
    (define-key map (kbd "C-c C-R d") #'renodex-status)
    (define-key map (kbd "C-c C-R h") #'renodex-describe)
    map)
  "Keymap shared by all renodex major modes.")

(provide 'renodex-vars)
;;; renodex-vars.el ends here
