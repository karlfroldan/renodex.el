# renodex

Emacs integration for the [Renode](https://renode.io/) simulation framework:

- major modes with highlighting for Renode scripts (`.resc`) and platform
  description files (`.repl`),
- launch Renode headless from Emacs and drive its Monitor (the CLI) from a
  comint buffer,
- send commands, whole buffers or the current script to a running simulation.

Requires Emacs 29.1+ and a `renode` executable on `PATH`.

## Install

With straight.el:

```elisp
(straight-use-package
 '(renodex :type git :host github :repo "karlfroldan/renodex.el"))
```

or manually, by cloning this repository and adding it to your `load-path`:

```elisp
(add-to-list 'load-path "/path/to/renodex.el")
(require 'renodex)
```

## Usage

Open a `.resc` or `.repl` file — the corresponding major mode is enabled
automatically.

1. `M-x renodex-start` — starts `renode --disable-gui -p -P <port>`
   (see `renodex-program`, `renodex-port`, `renodex-extra-args`).
   The Renode log appears in `*renodex-log*`; once the Monitor socket is
   up, Emacs connects and shows `*renodex-monitor*`.
   In a `.resc` buffer, `renodex-start` passes the current file to Renode;
   with `C-u`, pick any script.
2. In the `*renodex-monitor*` buffer, type Monitor commands and press
   `RET` (prompts look like `(monitor) ` / `(machine-0) `).
3. From a `.resc`/`.repl` buffer, or anywhere the keymap is active
   (prefix `C-c C-R`):

   | Key           | Command                   | Action                              |
   |---------------|---------------------------|-------------------------------------|
   | `C-c C-R s`   | `renodex-start`           | start Renode                        |
   | `C-c C-R i`   | `renodex-include-script`  | send `include @<current file>`      |
   | `C-c C-R r`   | `renodex-send-region`     | send selected lines to the Monitor  |
   | `C-c C-R b`   | `renodex-send-buffer`     | send the whole buffer to the Monitor|
   | `C-c C-R m`   | `renodex-send-command`    | send an arbitrary Monitor command   |
   | `C-c C-R v`   | `renodex-show-monitor`    | switch to the Monitor buffer        |
   | `C-c C-R x`   | `renodex-start-emulation` | send `start`                        |
   | `C-c C-R p`   | `renodex-pause-emulation` | send `pause`                        |
   | `C-c C-R q`   | `renodex-quit`            | send `quit` and clean up            |

### Example session

```elisp
;; in a buffer visiting demo.resc:
M-x renodex-start          ; loads demo.resc, opens *renodex-monitor*
C-c C-R x                  ; start the emulation
C-c C-R p                  ; pause
C-c C-R q                  ; quit
```

## Manual test checklist

- [ ] Open `renode/scripts/single-node/miv.resc` — commands, `$vars`,
      `@paths`, `#`/`:` comments and `"""` macros are highlighted.
- [ ] Open `renode/platforms/cpus/miv.repl` — entries, types, `@`/`->`,
      numbers and comments are highlighted; `TAB` indents by 4.
- [ ] `M-x renodex-start` — `*renodex-log*` shows Renode booting and
      `*renodex-monitor*` shows the `(monitor) ` prompt.
- [ ] In the Monitor, `help start` prints usage; `mach create` changes
      the prompt to `(machine-0) `.
- [ ] From the `.resc` buffer, `C-c C-R i` loads the script, `C-c C-R x`
      starts the emulation, `C-c C-R q` quits Renode.

## Tests

```sh
emacs -Q --batch -L . -l test/renodex-test.el -f ert-run-tests-batch-and-exit
```

## Notes and limitations

- The Monitor port is fixed (`renodex-port`, default 5555); `-P 0`
  auto-assignment is not usable because Renode logs the configured port,
  not the assigned one.
- Projectile/project.el and realgud integration, UART terminals and a
  status dashboard are planned but not implemented yet.
