;;; renodex-monitor.el --- Monitor buffer for renodex -*- lexical-binding: t; -*-

;;; Commentary:

;; A comint buffer connected to the Renode Monitor over its telnet socket
;; (renode --disable-gui -P PORT).  Telnet IAC negotiation bytes are
;; stripped in the process filter; CR characters are removed so prompts
;; like "(monitor) " and "(machine-0) " are recognized by comint.

;;; Code:

(require 'comint)
(require 'renodex-vars)

(defvar renodex--monitor-process nil
  "The network process connected to the Renode Monitor, if any.")

(defvar renodex--command-history nil
  "Minibuffer history for `renodex-send-command'.")

(defconst renodex-monitor-prompt-regexp "^(\\(monitor\\|[^()\n]+\\)) $"
  "Regexp matching a Renode Monitor prompt.")

(defun renodex-monitor-process ()
  "Return the live Monitor process, or nil."
  (and renodex--monitor-process
       (process-live-p renodex--monitor-process)
       renodex--monitor-process))

(defun renodex--clean-output (string)
  "Strip telnet IAC bytes and CR characters from raw process output STRING."
  (let* ((raw (if (multibyte-string-p string)
                  (encode-coding-string string 'utf-8-unix)
                string))
         (raw (replace-regexp-in-string "\xff[\xfb\xfc\xfd\xfe]." "" raw))
         (raw (replace-regexp-in-string "\xff." "" raw))
         (text (decode-coding-string raw 'utf-8-unix)))
    (string-replace "\r" "" text)))

(defun renodex--monitor-filter (proc string)
  (let ((clean (renodex--clean-output string)))
    (unless (string-empty-p clean)
      (comint-output-filter proc clean))))

(defun renodex--monitor-sentinel (proc _event)
  (when (eq proc renodex--monitor-process)
    (setq renodex--monitor-process nil))
  (when (memq (process-status proc) '(exit signal))
    (message "Renode Monitor connection closed")))

(defun renodex-monitor-connect (&optional port)
  "Connect to the Renode Monitor on 127.0.0.1:PORT (default `renodex-port')."
  (interactive)
  (let* ((buffer (get-buffer-create "*renodex-monitor*"))
         (proc (open-network-stream "renodex-monitor" buffer "127.0.0.1"
                                    (or port renodex-port) :coding 'binary)))
    (setq renodex--monitor-process proc)
    (with-current-buffer buffer
      (unless (derived-mode-p 'renodex-monitor-mode)
        (renodex-monitor-mode))
      (let ((inhibit-read-only t))
        (erase-buffer))
      (set-process-filter proc #'renodex--monitor-filter)
      (set-process-sentinel proc #'renodex--monitor-sentinel)
      (set-marker (process-mark proc) (point-max)))
    proc))

(define-derived-mode renodex-monitor-mode comint-mode "Renodex monitor"
  "Comint mode for the Renode Monitor socket.

\\{renodex-mode-map}"
  :keymap renodex-mode-map
  (setq comint-prompt-regexp renodex-monitor-prompt-regexp)
  (setq comint-process-echoes t)
  (setq comint-scroll-to-bottom-on-input t)
  (setq comint-move-point-for-output t))

(defun renodex-monitor-send-string (string)
  "Send STRING as one Monitor command line."
  (let ((proc (renodex-monitor-process)))
    (unless proc
      (user-error "Not connected to a Renode Monitor; run M-x renodex-start"))
    (comint-send-string proc (concat string "\n"))))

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
