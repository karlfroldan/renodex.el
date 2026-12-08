# renodex

Emacs major modes for the [Renode](https://renode.io/) simulation framework:

- `renodex-resc-mode` — syntax highlighting for Renode Monitor scripts
  (`.resc`): commands, `$variables`, `@paths`, backtick substitution,
  `"""` macro blocks, `#`/`:` comments, numbers, ranges, booleans,
- `renodex-repl-mode` — syntax highlighting and 4-space indentation for
  platform description files (`.repl`): entries, types, `@` registrations,
  `->` interrupt wiring, `init`/`preinit`/`reset` blocks, `//` and `/* */`
  comments,
- completion-at-point for Monitor commands, `$variables` and `@`-paths in
  `.resc`, and REPL keywords/entry names in `.repl` — works with built-in
  `completion-at-point` and with company-mode (via `company-capf`) when
  installed. No running Renode or LSP needed.

Requires Emacs 29.1+.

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
automatically via `auto-mode-alist`.

In either mode, `completion-at-point` (`TAB`) completes:

- Monitor commands, aliases and object roots (`emulation`, `machine`,
  `sysbus`, `connector`) — static list, always available,
- `$variables`/macros mentioned in the current buffer, after `$`,
- file paths after `@`, against the buffer's directory, the project root
  (via built-in `project.el`) and CWD — cached for
  `renodex-completion-cache-ttl` seconds (`M-x renodex-refresh-completion-cache`
  to invalidate),
- in `.repl`: reserved keywords (`using`, `init`, ...) and entry names
  defined in the buffer.

If company-mode is installed, `company-capf` is added to `company-backends`
automatically (soft dependency — nothing breaks without it).

## Manual test checklist

- [ ] Open `renode/scripts/single-node/miv.resc` — commands, `$vars`,
      `@paths`, `#`/`:` comments and `"""` macros are highlighted.
- [ ] Open `renode/platforms/cpus/miv.repl` — entries, types, `@`/`->`,
      numbers and comments are highlighted; `TAB` indents by 4.
- [ ] In the `.resc` buffer, `TAB` on `st` completes to `start`; on `$b`
      to `$bin`; after `include @` it offers files from the project.

## Tests

```sh
emacs -Q --batch -L . -l test/renodex-test.el -f ert-run-tests-batch-and-exit
```
