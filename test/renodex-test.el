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

;;; Regression: a comment must not swallow following lines

(ert-deftest renodex-test-resc-comment-does-not-leak ()
  (dolist (snippet '("# c\nmach create\n"
                     ":name: x\nmach create\n"
                     "start # note\nmach create\n"))
    (with-temp-buffer
      (renodex-resc-mode)
      (insert snippet)
      (font-lock-ensure)
      (goto-char (point-min))
      (search-forward "mach")
      (should (eq (get-char-property (match-beginning 0) 'face)
                  'font-lock-keyword-face))
      (should-not (nth 4 (syntax-ppss (match-beginning 0)))))))

(ert-deftest renodex-test-repl-comment-does-not-leak ()
  (dolist (snippet '("// c\nuart: UART.X @ sysbus 0x0\n"
                     "/* c */\nuart: UART.X @ sysbus 0x0\n"
                     "uart: UART.X @ sysbus 0x0\n    // c\n    size: 0x10\n"))
    (with-temp-buffer
      (renodex-repl-mode)
      (insert snippet)
      (font-lock-ensure)
      (goto-char (point-min))
      (search-forward-regexp "uart\\|size")
      (should-not (eq (get-char-property (match-beginning 0) 'face)
                      'font-lock-comment-face))
      (should-not (nth 4 (syntax-ppss (match-beginning 0)))))))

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

;;; Completion (capf)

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
    (insert "$bin?=\"x\"\n$re")
    (let ((result (renodex-completion-at-point)))
      (should (equal (list (nth 0 result) (nth 1 result)) '(12 14)))
      (should (member "bin" (nth 2 result)))
      (should (member "re" (nth 2 result))))))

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

(ert-deftest renodex-test-mode-wiring ()
  (with-temp-buffer
    (renodex-resc-mode)
    (should (memq #'renodex-completion-at-point completion-at-point-functions))
    (should-not (and (boundp 'company-backends)
                     (memq 'company-capf company-backends)))
    (setq company-backends nil)
    (cl-letf (((symbol-function 'company-capf) #'ignore))
      (renodex--setup-completion)
      (should (memq 'company-capf company-backends)))))

(provide 'renodex-test)
;;; renodex-test.el ends here
