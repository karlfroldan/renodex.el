;;; renodex-extras.el --- UART terminals and status dashboard for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; `renodex-uart-terminal' exports a peripheral (typically a UART) over a
;; TCP socket via `emulation CreateServerSocketTerminal' +
;; `connector Connect' and opens a comint buffer for it.
;;
;; `renodex-status' shows machines, virtual time and the peripherals tree
;; of the running emulation, with buttons to switch machines, inspect
;; peripherals and save/load snapshots.

;;; Code:

(require 'comint)
(require 'renodex-vars)
(require 'renodex-monitor)

(defcustom renodex-status-refresh-interval 2
  "Seconds between automatic refreshes of the status buffer.
0 disables auto-refresh; `g' always refreshes manually."
  :group 'renodex
  :type 'number)

(defun renodex--free-port ()
  "Return a currently free TCP port on 127.0.0.1."
  (let ((probe (make-network-process :name "renodex-port-probe"
                                     :server t :service 0 :host "127.0.0.1")))
    (prog1 (process-contact probe :service)
      (delete-process probe))))

(defconst renodex--peripheral-line-regexp
  "[├└]── \\([0-9A-Za-z_.-]+\\) (\\([^)]*\\))"
  "Regexp matching a peripheral line in `peripherals' output.")

(defun renodex--parse-peripherals (output)
  "Parse `peripherals' OUTPUT into an alist of (NAME . TYPE)."
  (let ((result nil))
    (with-temp-buffer
      (insert output)
      (goto-char (point-min))
      (while (re-search-forward renodex--peripheral-line-regexp nil t)
        (push (cons (match-string 1) (match-string 2)) result)))
    (nreverse result)))

(defun renodex--peripheral-names ()
  "Return an alist of (NAME . TYPE) for the current machine."
  (renodex--parse-peripherals (renodex-monitor-eval "peripherals")))

(defvar-local renodex--uart-peripheral nil
  "Peripheral connected to the UART buffer, if any.")

(defvar-local renodex--uart-terminal nil
  "Name of the socket terminal connected to the UART buffer, if any.")

(define-derived-mode renodex-uart-mode comint-mode "Renodex UART"
  "Comint mode for a Renode peripheral exported over a socket."
  (setq comint-prompt-regexp "\\`\\'")
  (setq comint-process-echoes t)
  (setq comint-scroll-to-bottom-on-input t)
  (let ((map (make-sparse-keymap)))
    (set-keymap-parent map renodex-mode-map)
    (define-key map (kbd "C-c C-R k") #'renodex-uart-disconnect)
    (use-local-map map)))

(defun renodex-uart-terminal (peripheral)
  "Export PERIPHERAL over a local socket and open a terminal for it.
Sends `emulation CreateServerSocketTerminal' and `connector Connect' to
the Monitor, then connects a comint buffer to the socket."
  (interactive
   (list (completing-read "Peripheral: " (renodex--peripheral-names) nil t)))
  (let* ((port (renodex--free-port))
         (terminal (format "renodex-uart-%s" peripheral))
         (buffer (format "*renodex-uart-%s*" peripheral))
         (proc (progn
                 (renodex-monitor-eval
                  (format "emulation CreateServerSocketTerminal %d \"%s\""
                          port terminal))
                 (renodex-monitor-eval
                  (format "connector Connect %s %s" peripheral terminal))
                 (renodex--open-socket-comint terminal buffer port
                                              'renodex-uart-mode))))
    (with-current-buffer buffer
      (setq renodex--uart-peripheral peripheral
            renodex--uart-terminal terminal))
    (pop-to-buffer buffer)
    proc))

(defun renodex-uart-disconnect ()
  "Disconnect the peripheral of the current UART buffer and close it."
  (interactive)
  (when (and (renodex-monitor-process)
             renodex--uart-peripheral renodex--uart-terminal)
    (renodex-monitor-eval
     (format "connector Disconnect %s %s"
             renodex--uart-peripheral renodex--uart-terminal)))
  (when-let ((proc (get-buffer-process (current-buffer))))
    (delete-process proc))
  (kill-buffer))

;;; Status dashboard

(defconst renodex--machine-line-regexp
  "^\t\\([0-9]+\\): \\(.+?\\)\\(?: \\[[^]]*\\]\\)?[ \t]*$"
  "Regexp matching a machine line in `mach' output.")

(defun renodex--parse-machines (output)
  "Parse `mach' OUTPUT into an alist of (INDEX . NAME)."
  (let ((result nil))
    (with-temp-buffer
      (insert output)
      (goto-char (point-min))
      (while (re-search-forward renodex--machine-line-regexp nil t)
        (push (cons (string-to-number (match-string 1)) (match-string 2))
              result)))
    (nreverse result)))

(defvar-local renodex--status-timer nil
  "Auto-refresh timer of the status buffer, if any.")

(define-derived-mode renodex-status-mode special-mode "Renodex status"
  "Major mode for the renodex status dashboard."
  (setq buffer-read-only t)
  (define-key renodex-status-mode-map "g" #'renodex-status-refresh)
  (when renodex--status-timer
    (cancel-timer renodex--status-timer))
  (when (> renodex-status-refresh-interval 0)
    (setq renodex--status-timer
          (run-at-time renodex-status-refresh-interval
                       renodex-status-refresh-interval
                       #'renodex-status-refresh-timer)))
  (add-hook 'kill-buffer-hook
            (lambda ()
              (when renodex--status-timer
                (cancel-timer renodex--status-timer)))
            nil t))

(defun renodex-status-refresh-timer ()
  "Refresh the status buffer if it is still alive."
  (when (buffer-live-p (get-buffer "*renodex-status*"))
    (renodex-status-refresh)))

(defun renodex--insert-peripheral-buttons (output)
  "Insert `peripherals' OUTPUT, turning each peripheral name into a button."
  (with-temp-buffer
    (insert output)
    (goto-char (point-min))
    (while (re-search-forward renodex--peripheral-line-regexp nil t)
      (let ((name (match-string 1))
            (beg (match-beginning 1))
            (end (match-end 1)))
        (goto-char beg)
        (delete-region beg end)
        (insert-button name
                       'action (lambda (_button)
                                 (renodex-monitor-eval name)
                                 (renodex-show-monitor))
                       'follow-link t)))
    (buffer-string)))

(defun renodex-status-refresh ()
  "Refresh the contents of the status buffer."
  (interactive)
  (let ((mach (renodex-monitor-eval "mach"))
        (time (renodex-monitor-eval "currentTime"))
        (peripherals (renodex-monitor-eval "peripherals")))
    (with-current-buffer (get-buffer-create "*renodex-status*")
      (unless (derived-mode-p 'renodex-status-mode)
        (renodex-status-mode))
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert (propertize "Renodex status" 'face 'bold) "  (g to refresh)\n\n")
        (insert (propertize "Machines" 'face 'bold) "\n")
        (dolist (machine (renodex--parse-machines mach))
          (insert-button (format "%d: %s" (car machine) (cdr machine))
                         'action (lambda (_button)
                                   (renodex-monitor-eval
                                    (format "mach set %d" (car machine)))
                                   (renodex-status-refresh))
                         'follow-link t)
          (insert "\n"))
        (when (string-match "Current machine: \\(.+\\)" mach)
          (insert "Current machine: " (match-string 1 mach) "\n"))
        (insert "\n")
        (insert (propertize "Time" 'face 'bold) "\n" time "\n\n")
        (insert (propertize "Peripherals" 'face 'bold)
                "  (click a name to inspect it)\n")
        (insert (renodex--insert-peripheral-buttons peripherals))
        (insert "\n")
        (insert-button "Save snapshot"
                       'action (lambda (_button)
                                 (renodex-monitor-eval
                                  (format "emulation Save @%s"
                                          (expand-file-name
                                           (read-file-name "Save snapshot to: ")))))
                       'follow-link t)
        (insert "  ")
        (insert-button "Load snapshot"
                       'action (lambda (_button)
                                 (renodex-monitor-eval
                                  (format "emulation Load @%s"
                                          (expand-file-name
                                           (read-file-name "Load snapshot: "
                                                           nil nil t)))))
                       'follow-link t)
        (insert "\n")))))

(defun renodex-status ()
  "Open the renodex status dashboard."
  (interactive)
  (renodex-status-refresh)
  (pop-to-buffer "*renodex-status*"))

(provide 'renodex-extras)
;;; renodex-extras.el ends here
