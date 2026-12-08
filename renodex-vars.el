;;; renodex-vars.el --- User options and syntax data for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; Keyword tables (taken from the Renode sources in renode/) shared by the
;; renodex major modes and completion.

;;; Code:

(defgroup renodex nil
  "Emacs integration for the Renode simulation framework."
  :group 'languages)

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

(defconst renodex--angle-brackets-regexp
  "<[^>\n]*>"
  "Regexp matching an <...> literal in .resc and .repl files.")

(defconst renodex--repl-entry-header-regexp
  "^\\(?:local[ \t]+\\)?\\([A-Za-z_][0-9A-Za-z_]*\\)[ \t]*:"
  "Regexp matching a REPL entry header at line start, capturing the entry name.")

(defun renodex--words-regexp (words)
  "Return a regexp matching one of WORDS as a whole word, capturing it."
  (concat "\\<\\(" (regexp-opt words) "\\)\\_>"))

(provide 'renodex-vars)
;;; renodex-vars.el ends here
