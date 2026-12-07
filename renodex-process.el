;;; renodex-process.el --- Running Renode from Emacs -*- lexical-binding: t; -*-

;;; Commentary:

;; Starts Renode headless (`renode --disable-gui -p -P PORT'): the smart
;; log goes to the *renodex-log* buffer and, once the Monitor socket is
;; announced in the log, renodex connects to it in *renodex-monitor*.

;;; Code:

(require 'renodex-vars)
(require 'renodex-monitor)

(defvar renodex--process nil
  "The Renode process, if running.")

(defvar renodex--monitor-connected nil
  "Non-nil once the Monitor socket has been announced in the log.")

(defun renodex--command (script)
  "Build the Renode command line, optionally loading SCRIPT."
  (append (list renodex-program "--disable-gui" "-p"
                "-P" (number-to-string renodex-port))
          renodex-extra-args
          (when script (list script))))

(defun renodex-running-p ()
  "Return non-nil if a Renode process started by renodex is alive."
  (and renodex--process (process-live-p renodex--process)))

(define-derived-mode renodex-log-mode fundamental-mode "Renodex log"
  "Major mode for the Renode log buffer."
  (font-lock-add-keywords
   nil
   '(("\\[ERROR\\]" 0 font-lock-warning-face)
     ("\\[WARNING\\]" 0 font-lock-warning-face)
     ("\\[\\(?:INFO\\|DEBUG\\|VERBOSE\\|NOISE\\)\\]" 0 font-lock-doc-face)))
  (font-lock-mode 1))

(defun renodex--log-filter (proc string)
  (when (buffer-live-p (process-buffer proc))
    (with-current-buffer (process-buffer proc)
      (let ((inhibit-read-only t)
            (text (replace-regexp-in-string "\e\\[[0-9;?]*[a-zA-Z=]\\|\e." "" string)))
        (save-excursion
          (goto-char (process-mark proc))
          (insert text)
          (set-marker (process-mark proc) (point))))
      (unless renodex--monitor-connected
        (when (and (process-live-p proc)
                   (save-excursion
                     (goto-char (max (point-min) (- (point-max) 256)))
                     (search-forward "Monitor available in telnet mode on port"
                                     nil t)))
          (setq renodex--monitor-connected t)
          (run-at-time 0.2 nil
                       (lambda ()
                         (when (renodex-running-p)
                           (renodex-monitor-connect)))))))))

(defun renodex--sentinel (proc event)
  (when (and (eq proc renodex--process) (memq (process-status proc) '(exit signal)))
    (setq renodex--process nil
          renodex--monitor-connected nil)
    (message "Renode finished: %s" (string-trim event))))

;;;###autoload
(defun renodex-start (&optional script)
  "Start Renode headless and connect to its Monitor.
SCRIPT, if non-nil, is a .resc file passed to Renode on the command line.
Interactively, use the current buffer's file in a .resc buffer, or a
prefix argument to pick a file."
  (interactive
   (list (cond ((and current-prefix-arg)
                (read-file-name "Renode script: " nil nil t "resc"))
               ((derived-mode-p 'renodex-resc-mode 'renodex-repl-mode)
                buffer-file-name))))
  (when (renodex-running-p)
    (user-error "Renode is already running; quit it first with M-x renodex-quit"))
  (let* ((log-buffer (get-buffer-create "*renodex-log*"))
         (proc (make-process
                :name "renodex"
                :buffer log-buffer
                :command (renodex--command (when script (expand-file-name script)))
                :coding 'utf-8-unix
                :noquery t)))
    (setq renodex--process proc
          renodex--monitor-connected nil)
    (set-process-filter proc #'renodex--log-filter)
    (set-process-sentinel proc #'renodex--sentinel)
    (with-current-buffer log-buffer
      (let ((inhibit-read-only t))
        (erase-buffer))
      (renodex-log-mode))
    (message "Starting Renode (Monitor on port %d)..." renodex-port)
    proc))

(defun renodex-quit ()
  "Quit Renode: send `quit' to the Monitor, then kill the process if needed."
  (interactive)
  (if (renodex-monitor-process)
      (renodex-monitor-send-string "quit")
    (when (renodex-running-p)
      (delete-process renodex--process))))

(provide 'renodex-process)
;;; renodex-process.el ends here
