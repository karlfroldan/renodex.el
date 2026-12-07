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
   | `C-c C-R u`   | `renodex-uart-terminal`   | open a UART terminal (see below)    |
   | `C-c C-R d`   | `renodex-status`          | open the status dashboard           |
   | `C-c C-R h`   | `renodex-describe`        | full Monitor `help` for symbol at point |

### Completion and help

In `.resc`, `.repl` and Monitor buffers, `completion-at-point` (`TAB`)
completes:

- Monitor commands, aliases and object roots (static, always available),
- live peripheral names, machine names and `$variables`/macros (queried from
  the running Monitor via `peripherals`/`mach`/`printenv`, cached for
  `renodex-completion-cache-ttl` seconds; `M-x renodex-refresh-completion-cache`
  to invalidate),
- methods and properties of an object after `sysbus.uart ` etc., with
  signatures as annotations,
- file paths after `@` (against the Monitor's `PATH`, the project root via
  built-in `project.el`, the buffer's directory and CWD).

If company-mode is installed, `company-capf` is added automatically
(no hard dependency). Eldoc shows the first line of `help <symbol>`;
`C-c C-R h` (`renodex-describe`) pops the full help text.

### UART terminal

`C-c C-R u` (`renodex-uart-terminal`) asks for a peripheral (completion is
built from the `peripherals` output), then sends
`emulation CreateServerSocketTerminal` + `connector Connect` to the Monitor
and opens a comint buffer `*renodex-uart-<name>*` connected to the socket.
Type into it to send bytes to the emulated UART; guest output appears in the
buffer.  `C-c C-R k` in that buffer (`renodex-uart-disconnect`) disconnects
and closes it.

### Status dashboard

`C-c C-R d` (`renodex-status`) opens `*renodex-status*` showing:

- machines (from `mach`) — click a machine to `mach set` it,
- current virtual/real time (`currentTime`),
- the `peripherals` tree — click a peripheral name to inspect it in the
  Monitor,
- `Save snapshot` / `Load snapshot` buttons (`emulation Save/Load @...`).

`g` refreshes; the buffer also auto-refreshes every
`renodex-status-refresh-interval` seconds (default 2, 0 disables).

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
- [ ] `C-c C-R d` opens the status dashboard: machines, time, peripherals
      tree with clickable names, snapshot buttons.
- [ ] `C-c C-R u`, pick `uart`: a `*renodex-uart-uart*` buffer opens; guest
      UART output appears there, typing sends bytes to the guest.
      `C-c C-R k` disconnects.
- [ ] In a `.resc` buffer, `TAB` on `ua` completes to `uart`; after
      `sysbus.uart ` it offers methods like `DumpHistoryBuffer`; after
      `include @platforms/cpus/mi` it completes `miv.repl`.  Eldoc shows
      command descriptions; `C-c C-R h` on `start` shows its full help.

## Tests

```sh
emacs -Q --batch -L . -l test/renodex-test.el -f ert-run-tests-batch-and-exit
```

## Notes and limitations

- The Monitor port is fixed (`renodex-port`, default 5555); `-P 0`
  auto-assignment is not usable because Renode logs the configured port,
  not the assigned one.
- Projectile/project.el and realgud integration are planned but not
  implemented yet.
