;;; renodex-monitor.el --- Monitor buffer for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; A comint buffer connected to the Renode Monitor over its telnet socket
;; (renode --disable-gui -P PORT).  Telnet IAC negotiation bytes are
;; stripped in the process filter; CR characters are removed so prompts
;; like "(monitor) " and "(machine-0) " are recognized by comint.
;;
;; `renodex-monitor-eval' sends a command and returns its output, which is
;; how the extras (UART terminal, status dashboard) query the Monitor.

;;; Code:

(require 'comint)
(require 'renodex-vars)

(defvar renodex--monitor-process nil
  "The network process connected to the Renode Monitor, if any.")

(defvar renodex--command-history nil
  "Minibuffer history for `renodex-send-command'.")

(defvar renodex--eval-waiting nil
  "Non-nil while `renodex-monitor-eval' waits for the next prompt.")

(defvar renodex--eval-start nil
  "Buffer position where the current `renodex-monitor-eval' started.")

(defconst renodex-monitor-prompt-core-regexp
  "(\\(monitor\\|[^()\n]+\\)) "
  "Regexp matching a Renode Monitor prompt without line anchors.")

(defconst renodex-monitor-prompt-regexp
  (concat "^" renodex-monitor-prompt-core-regexp "$")
  "Regexp matching a Renode Monitor prompt at the start of a line.")

(defun renodex-monitor-process ()
  "Return the live Monitor process, or nil."
  (and renodex--monitor-process
       (process-live-p renodex--monitor-process)
       renodex--monitor-process))

(defun renodex--require-monitor ()
  "Return the live Monitor process, signaling an error if not connected."
  (or (renodex-monitor-process)
      (user-error "Not connected to a Renode Monitor; run M-x renodex-start")))

(defun renodex--parse-matches (regexp output)
  "Parse OUTPUT with REGEXP into an alist of (group 1 . group 2)."
  (with-temp-buffer
    (insert output)
    (goto-char (point-min))
    (let ((result nil))
      (while (re-search-forward regexp nil t)
        (push (cons (match-string 1) (match-string 2)) result))
      (nreverse result))))

(defun renodex--comint-setup ()
  "Common comint settings for renodex socket buffers."
  (setq comint-process-echoes t)
  (setq comint-scroll-to-bottom-on-input t))

(defun renodex--clean-output (string)
  "Strip telnet IAC sequences and CR characters from decoded output STRING.
The socket uses utf-8 coding, so undecodable IAC bytes arrive as raw-byte
characters and are matched with the [\x80-\xff] ranges."
  (string-replace
   "\r" ""
   (replace-regexp-in-string
    "[\x80-\xff]." ""
    (replace-regexp-in-string "[\x80-\xff][\xfb-\xfe]." "" string))))

(defun renodex--socket-filter (proc string)
  "Process filter for Renode socket connections: clean output, insert it
via comint, and wake up `renodex-monitor-eval' when a prompt arrives."
  (let ((clean (renodex--clean-output string)))
    (unless (string-empty-p clean)
      (comint-output-filter proc clean)))
  (when (and renodex--eval-waiting renodex--eval-start
             (eq proc renodex--monitor-process)
             (buffer-live-p (process-buffer proc)))
    (with-current-buffer (process-buffer proc)
      (save-excursion
        (goto-char (process-mark proc))
        (when (re-search-backward
               renodex-monitor-prompt-regexp
               renodex--eval-start t)
          (when (string-match-p
                 "\\`[ \t\n]*\\'"
                 (buffer-substring-no-properties
                  (line-end-position) (process-mark proc)))
            (setq renodex--eval-waiting nil)))))))

(defun renodex--socket-sentinel (proc _event)
  (when (eq proc renodex--monitor-process)
    (setq renodex--monitor-process nil))
  (when (memq (process-status proc) '(exit signal))
    (message "Renode socket connection closed")))

(defun renodex--open-socket-comint (name buffer port mode)
  "Open a comint buffer BUFFER connected to 127.0.0.1:PORT and enable MODE.
NAME is the process name.  Return the network process."
  (let* ((buf (get-buffer-create buffer))
         (proc (open-network-stream name buf "127.0.0.1" port
                                    :coding 'utf-8-unix)))
    (with-current-buffer buf
      (unless (derived-mode-p mode)
        (funcall mode))
      (let ((inhibit-read-only t))
        (erase-buffer))
      (set-process-filter proc #'renodex--socket-filter)
      (set-process-sentinel proc #'renodex--socket-sentinel)
      (set-marker (process-mark proc) (point-max)))
    proc))

(defun renodex-monitor-connect (&optional port)
  "Connect to the Renode Monitor on 127.0.0.1:PORT (default `renodex-port')."
  (interactive)
  (setq renodex--monitor-process
        (renodex--open-socket-comint "renodex-monitor" "*renodex-monitor*"
                                     (or port renodex-port)
                                     'renodex-monitor-mode)))

(define-derived-mode renodex-monitor-mode comint-mode "Renodex monitor"
  "Comint mode for the Renode Monitor socket.

\\{renodex-mode-map}"
  :keymap renodex-mode-map
  (setq comint-prompt-regexp renodex-monitor-prompt-regexp)
  (setq comint-move-point-for-output t)
  (renodex--comint-setup))

(defun renodex-monitor-send-string (string)
  "Send STRING as one Monitor command line."
  (comint-send-string (renodex--require-monitor) (concat string "\n")))

(defun renodex-monitor-eval (command &optional timeout)
  "Send COMMAND to the Monitor and return its output as a string.
The echoed command line and the trailing prompt are stripped.
TIMEOUT (default 5 seconds) bounds the wait for the next prompt."
  (let ((proc (renodex--require-monitor)))
    (with-current-buffer (process-buffer proc)
      (let ((renodex--eval-waiting t)
            (renodex--eval-start (marker-position (process-mark proc))))
        (renodex-monitor-send-string command)
        (with-timeout ((or timeout 5.0)
                       (setq renodex--eval-waiting nil)
                       (error "renodex: timeout waiting for Monitor response to %S"
                              command))
          (while renodex--eval-waiting
            (sit-for 0.05)))
        (let ((raw (buffer-substring-no-properties renodex--eval-start
                                                   (process-mark proc))))
          (string-trim
           (replace-regexp-in-string
            (concat renodex-monitor-prompt-core-regexp "[ \t\n]*\\'")
            ""
            (replace-regexp-in-string
             (concat "\\`" renodex-monitor-prompt-core-regexp)
             ""
             (replace-regexp-in-string
              (concat "\\(?:^\\|\n\\)" (regexp-quote command) "[ \t]*\n?")
              "" raw)))))))))

(defun renodex-send-command (command)
  "Send COMMAND to the Renode Monitor."
  (interactive
   (list (read-string "Monitor command: " nil 'renodex--command-history)))
  (renodex-monitor-send-string command))

(defun renodex-send-region (beg end)
  "Send the region BEG..END to the Renode Monitor."
  (interactive "r")
  (renodex-monitor-send-string
   (string-trim (buffer-substring-no-properties beg end))))

(defun renodex-send-buffer ()
  "Send the whole current buffer to the Renode Monitor."
  (interactive)
  (renodex-send-region (point-min) (point-max)))

(defun renodex-include-script (&optional file)
  "Send `include @FILE' to the Monitor.
FILE defaults to the current buffer's file."
  (interactive)
  (let ((path (expand-file-name (or file buffer-file-name))))
    (renodex-monitor-send-string (concat "include @" path))))

(defun renodex-show-monitor ()
  "Switch to the Renode Monitor buffer."
  (interactive)
  (pop-to-buffer "*renodex-monitor*"))

(defun renodex-start-emulation ()
  "Send `start' to the Renode Monitor."
  (interactive)
  (renodex-monitor-send-string "start"))

(defun renodex-pause-emulation ()
  "Send `pause' to the Renode Monitor."
  (interactive)
  (renodex-monitor-send-string "pause"))

(provide 'renodex-monitor)
;;; renodex-monitor.el ends here
