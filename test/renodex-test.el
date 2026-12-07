;;; renodex-test.el --- ERT tests for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; Run with: emacs -Q --batch -L . -l test/renodex-test.el \
;;              -f ert-run-tests-batch-and-exit

;;; Code:

(require 'ert)
(require 'renodex)

(defun renodex-test--face-of (mode snippet target)
  "Return the face of TARGET in a temp buffer with SNIPPET in MODE."
  (with-temp-buffer
    (insert snippet)
    (funcall mode)
    (font-lock-ensure)
    (goto-char (point-min))
    (search-forward target)
    (get-char-property (- (point) (length target)) 'face)))

(defmacro renodex-test-deftest-face (name mode snippet target face)
  `(ert-deftest ,name ()
     (should (eq (renodex-test--face-of ',mode ,snippet ,target) ',face))))

;;; RESC font-lock

(renodex-test-deftest-face renodex-test-resc-command
  renodex-resc-mode "mach create\n" "mach" font-lock-keyword-face)

(renodex-test-deftest-face renodex-test-resc-alias
  renodex-resc-mode "s\n" "s" font-lock-keyword-face)

(renodex-test-deftest-face renodex-test-resc-root
  renodex-resc-mode "sysbus LoadELF $bin\n" "sysbus" font-lock-builtin-face)

(renodex-test-deftest-face renodex-test-resc-hash-comment
  renodex-resc-mode "# a comment\n" "a comment" font-lock-comment-face)

(renodex-test-deftest-face renodex-test-resc-colon-comment
  renodex-resc-mode ":name: Mi-V\n" ":name: Mi-V" font-lock-comment-face)

(renodex-test-deftest-face renodex-test-resc-colon-after-space
  renodex-resc-mode "start : run it\n" ": run it" font-lock-comment-face)

(renodex-test-deftest-face renodex-test-resc-url-not-comment
  renodex-resc-mode "$bin?=@https://dl.antmicro.com/x.elf\n"
  "@https://dl.antmicro.com/x.elf" font-lock-doc-face)

(renodex-test-deftest-face renodex-test-resc-variable
  renodex-resc-mode "$bin?=\"x\"\n" "$bin" font-lock-variable-name-face)

(renodex-test-deftest-face renodex-test-resc-multiline-string
  renodex-resc-mode "macro reset\n\"\"\"\n    sysbus LoadELF $bin\n\"\"\"\n"
  "sysbus LoadELF" font-lock-string-face)

(renodex-test-deftest-face renodex-test-resc-backtick
  renodex-resc-mode "sysbus LoadBinary $bin `sysbus GetSymbolAddress \"_end\"`\n"
  "`sysbus GetSymbolAddress" font-lock-preprocessor-face)

(renodex-test-deftest-face renodex-test-resc-hex
  renodex-resc-mode "cpu CyclesPerInstruction 0x000002\n"
  "0x000002" font-lock-constant-face)

(renodex-test-deftest-face renodex-test-resc-boolean
  renodex-resc-mode "cpu0 IsHalted true\n" "true" font-lock-constant-face)

(renodex-test-deftest-face renodex-test-resc-macro-name
  renodex-resc-mode "runMacro $reset\n" "$reset" font-lock-variable-name-face)

;;; REPL font-lock

(renodex-test-deftest-face renodex-test-repl-entry
  renodex-repl-mode "uart0: UART.MiV_CoreUART @ sysbus 0x80000000\n"
  "uart0" font-lock-function-name-face)

(renodex-test-deftest-face renodex-test-repl-type
  renodex-repl-mode "uart0: UART.MiV_CoreUART @ sysbus 0x80000000\n"
  "UART.MiV_CoreUART" font-lock-type-face)

(renodex-test-deftest-face renodex-test-repl-using
  renodex-repl-mode "using \"platforms/cpus/miv.repl\"\n"
  "using" font-lock-keyword-face)

(renodex-test-deftest-face renodex-test-repl-line-comment
  renodex-repl-mode "// hello\n" "hello" font-lock-comment-face)

(renodex-test-deftest-face renodex-test-repl-attribute
  renodex-repl-mode "uart: UART.X @ sysbus 0x0\n    clockFrequency: 66000000\n"
  "clockFrequency" font-lock-variable-name-face)

(renodex-test-deftest-face renodex-test-repl-registration
  renodex-repl-mode "uart: UART.X @ sysbus 0x0\n" "@" font-lock-preprocessor-face)

(renodex-test-deftest-face renodex-test-repl-irq
  renodex-repl-mode "timer: T @ sysbus 0x1000\n    -> plic@30\n"
  "->" font-lock-preprocessor-face)

(renodex-test-deftest-face renodex-test-repl-init-keyword
  renodex-repl-mode "p: P @ sysbus 0x0\n    init:\n        cpu PC\n"
  "init" font-lock-keyword-face)

(renodex-test-deftest-face renodex-test-repl-hex
  renodex-repl-mode "ddr: Memory.MappedMemory @ sysbus 0x80000000\n"
  "0x80000000" font-lock-constant-face)

;;; Process helpers

(ert-deftest renodex-test-command-line ()
  (should (equal (renodex--command nil)
                 (list renodex-program "--disable-gui" "-p"
                       "-P" (number-to-string renodex-port))))
  (should (equal (renodex--command "/tmp/x.resc")
                 (append (renodex--command nil) (list "/tmp/x.resc")))))

(ert-deftest renodex-test-prompt-regexp ()
  (should (string-match-p renodex-monitor-prompt-regexp "(monitor) "))
  (should (string-match-p renodex-monitor-prompt-regexp "(machine-0) "))
  (should (string-match-p renodex-monitor-prompt-regexp "(my-machine) "))
  (should-not (string-match-p renodex-monitor-prompt-regexp "[INFO] log line")))

(ert-deftest renodex-test-clean-output ()
  (let ((raw (concat (decode-coding-string
                      (unibyte-string 255 253 0 255 251 1 255 251 3 255 252 34)
                      'utf-8-unix)
                     "Renode, version 1.16.1\r\n\r\n(monitor) ")))
    (should (equal (renodex--clean-output raw)
                   "Renode, version 1.16.1\n\n(monitor) "))))

;;; REPL indentation

(ert-deftest renodex-test-repl-indent ()
  (with-temp-buffer
    (renodex-repl-mode)
    (insert "uart: UART.X @ sysbus 0x0\n")
    (indent-for-tab-command)
    (should (eq (current-indentation) 4))
    (insert "size: 0x1000\n")
    (indent-for-tab-command)
    (should (eq (current-indentation) 4))))

;;; Extras: parsing and keybindings

(ert-deftest renodex-test-parse-peripherals ()
  (let ((output "Available peripherals:\n\n  sysbus (SystemBus)\n  │   \n  ├── clint (CoreLevelInterruptor)\n  │       <0x44000000, 0x4400FFFF>\n  ├── uart (MiV_CoreUART)\n  │       <0x70001000, 0x70001017>\n  └── timer0 (MiV_CoreTimer)\n"))
    (should (equal (renodex--parse-peripherals output)
                   '(("clint" . "CoreLevelInterruptor")
                     ("uart" . "MiV_CoreUART")
                     ("timer0" . "MiV_CoreTimer"))))))

(ert-deftest renodex-test-parse-machines ()
  (let ((output "Current machine: machine-0\nAvailable machines:\n\t0: machine-0 [Mi-V]\n\t1: machine-1 \n"))
    (should (equal (renodex--parse-machines output)
                   '((0 . "machine-0") (1 . "machine-1"))))))

(ert-deftest renodex-test-extras-keymap ()
  (should (eq (lookup-key renodex-mode-map (kbd "C-c C-R u"))
              #'renodex-uart-terminal))
  (should (eq (lookup-key renodex-mode-map (kbd "C-c C-R d"))
              #'renodex-status)))

;;; Completion parsers and capf

(ert-deftest renodex-test-parse-help-table ()
  (let ((output "Available commands:\nName              | Description\n================================================================================\nhelp              : prints this help message or info about specified command.\nstart             : starts the emulation.\n"))
    (should (equal (renodex--parse-help-table output)
                   '(("help" . "prints this help message or info about specified command.")
                     ("start" . "starts the emulation."))))))

(ert-deftest renodex-test-parse-printenv ()
  (let ((output "Variables:\n\tString bin = @x.elf (@x.elf)\n\tString name = Mi-V (\"Mi-V\")\nMacros:\n\treset\n\t\tsysbus LoadELF $bin\n"))
    (should (equal (renodex--parse-printenv output)
                   '(("bin" "name") . ("reset"))))))

(ert-deftest renodex-test-parse-object-members ()
  (let ((output "The following methods are available:\n - Void AddLineHook (String contains, String pythonScript)\n - Void WriteWordUsingByte (Int64 address, UInt16 value)\nThe following properties are available:\n - UInt32 BaudRate\n"))
    (should (equal (renodex--parse-object-members output)
                   '(("AddLineHook" . "String contains, String pythonScript")
                     ("WriteWordUsingByte" . "Int64 address, UInt16 value")
                     ("BaudRate" . ""))))))

(ert-deftest renodex-test-capf-command-position ()
  (with-temp-buffer
    (renodex-resc-mode)
    (insert "st")
    (let ((result (renodex-completion-at-point)))
      (should result)
      (should (equal (nth 0 result) 1))
      (should (member "start" (nth 2 result)))
      (should (member "sysbus" (nth 2 result))))))

(ert-deftest renodex-test-capf-dollar ()
  (with-temp-buffer
    (renodex-resc-mode)
    (insert "$re")
    (let ((result (renodex-completion-at-point)))
      (should (equal (list (nth 0 result) (nth 1 result)) '(2 4))))))

(ert-deftest renodex-test-capf-at-path ()
  (let ((dir (make-temp-file "renodex-test" t)))
    (unwind-protect
        (with-temp-buffer
          (renodex-resc-mode)
          (setq default-directory (file-name-as-directory dir))
          (insert "include @scr")
          (write-region "" nil (expand-file-name "script.resc" dir))
          (renodex-refresh-completion-cache)
          (let ((result (renodex-completion-at-point)))
            (should (equal (nth 0 result) 10))
            (should (member "script.resc" (nth 2 result)))))
      (delete-directory dir t))))

(ert-deftest renodex-test-capf-repl-keywords ()
  (with-temp-buffer
    (renodex-repl-mode)
    (insert "uart0: UART.X @ sysbus 0x0\nus")
    (let ((result (renodex-completion-at-point)))
      (should (member "using" (nth 2 result)))
      (should (member "uart0" (nth 2 result))))))

(ert-deftest renodex-test-cache-expiry ()
  (let ((renodex-completion-cache-ttl 0)
        (calls 0))
    (renodex-refresh-completion-cache)
    (dotimes (_ 2)
      (renodex--cached 'test-key (lambda () (cl-incf calls) 'value)))
    (should (= calls 2))))

(ert-deftest renodex-test-describe-keymap ()
  (should (eq (lookup-key renodex-mode-map (kbd "C-c C-R h"))
              #'renodex-describe)))

(ert-deftest renodex-test-mode-wiring ()
  (with-temp-buffer
    (renodex-resc-mode)
    (should (memq #'renodex-completion-at-point completion-at-point-functions))
    (should (memq #'renodex-eldoc eldoc-documentation-functions))
    (should-not (and (boundp 'company-backends)
                     (memq 'company-capf company-backends)))
    (setq company-backends nil)
    (cl-letf (((symbol-function 'company-capf) #'ignore))
      (renodex--setup-completion)
      (should (memq 'company-capf company-backends)))))

(provide 'renodex-test)
;;; renodex-test.el ends here
