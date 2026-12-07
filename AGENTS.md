# AGENTS.md

## Project Overview

This project is an Emacs Lisp package for working with [Renode](https://renode.io/).

The goal is to provide a well-integrated Emacs experience while following established Emacs Lisp conventions and keeping the implementation simple, maintainable, and idiomatic.

## Development Principles

- Prefer simple, idiomatic Emacs Lisp over unnecessary abstractions.
- Follow established Emacs conventions and naming practices.
- Use lexical binding in Emacs Lisp files.
- Keep functions small and focused.
- Prefer readable code over explanatory prose.
- Follow the existing project structure and coding style.
- Preserve compatibility with the project's declared minimum Emacs version.
- Prefer existing Emacs facilities over introducing external dependencies.
- Avoid adding dependencies unless they provide substantial value.
- Do not introduce unrelated changes or unnecessary refactoring.
- Do not over-engineer solutions.

## Command-Line Tools

Prefer modern, efficient command-line utilities over traditional alternatives when available.

Use:

- `rg` instead of `grep` for searching file contents.
- `fd` instead of `find` for locating files.
- `sd` instead of `sed` for straightforward text substitutions.
- `bat` instead of `cat` when inspecting files interactively.
- `eza` instead of `ls` when listing directories.
- `jq` for inspecting and manipulating JSON.
- `yq` for inspecting and manipulating YAML.

Examples:

```sh
# Search for definitions and references.
rg "renode-" .

# Find Emacs Lisp files.
fd -e el

# Find AGENTS.md files.
fd AGENTS.md

# Inspect a file.
bat -n renode.el

# Replace a straightforward string.
sd 'old-name' 'new-name' renode.el
```

Use standard POSIX utilities when the preferred tools are unavailable or unsuitable.

Do not assume these utilities are installed. Check availability when necessary.

## Comments and Docstrings

- Avoid comments by default. Code should be self-explanatory through good naming and straightforward structure.
- Only add comments when the code is ambiguous, non-obvious, or relies on a subtle implementation detail.
- Never add comments that merely restate what the code does.
- Avoid verbose, narrative, or redundant comments.
- Keep comments focused on explaining why, not what.
- Keep docstrings concise and informative.
- Do not turn docstrings into tutorials, lengthy explanations, or usage guides.
- Avoid embedding extensive code examples in docstrings.
- Prefer short examples only when they meaningfully clarify non-obvious usage.
- Public functions and customizable variables should still have useful docstrings, but keep them brief.
- Do not add comments or docstrings solely to make code appear more documented.

**General rule:** Prefer readable code over explanatory prose. Comments and docstrings should clarify something that cannot be made obvious through the implementation itself.

## Emacs Lisp Development

- Follow the conventions of Emacs Lisp and the Emacs Lisp manual.
- Use lexical binding in Emacs Lisp files.
- Use `defcustom` for user-configurable options.
- Use `defgroup` for package customization groups.
- Use `defvar`, `defconst`, and `defvar-local` appropriately.
- Use `define-minor-mode` or `define-derived-mode` where appropriate.
- Prefer `with-current-buffer`, `save-excursion`, and `unwind-protect` when managing buffer state.
- Avoid global state unless genuinely necessary.
- Ensure interactive commands have sensible behavior when invoked non-interactively.
- Provide useful error messages for invalid input and failed external processes.
- Avoid blocking Emacs unnecessarily when interacting with external processes.
- Use Emacs process APIs when asynchronous execution is appropriate.
- Follow the package's existing conventions for autoloads and feature provision.
- Avoid unnecessary dependencies and external processes.
- Handle process termination, errors, and buffer cleanup appropriately.

## Testing and Validation

- Run relevant tests after modifying code.
- Prefer ERT for Emacs Lisp unit tests.
- Run the project's existing test suite rather than inventing a parallel testing framework.
- Byte-compile modified Emacs Lisp files when appropriate.
- Check for compiler warnings and resolve meaningful ones.
- Validate changes using the minimum supported Emacs version when practical.
- Do not claim tests passed unless they were actually executed.
- If a test cannot be executed, explain why.

Useful commands may include:

```sh
# Run ERT tests.
emacs -Q --batch -l test/renode-test.el -f ert-run-tests-batch-and-exit

# Byte-compile a file.
emacs -Q --batch -f batch-byte-compile renode.el

# Check whitespace errors.
git diff --check
```

Adapt commands to the actual project structure.

## Git and Repository Safety

**Repository state must remain under the user's control.**

Do not perform operations that change Git repository state or interact with remote repositories.

Explicitly prohibited operations include:

- `git commit`
- `git commit --amend`
- `git merge`
- `git rebase`
- `git pull`
- `git fetch`
- `git checkout`
- `git switch`
- `git reset`
- `git cherry-pick`
- `git revert`
- `git stash`
- `git clean`
- `git push`
- `git tag`
- `git branch` when creating, deleting, or modifying branches
- Any equivalent operation through a GUI, script, wrapper, or other tool.

Additional restrictions:

- Do not create, amend, or delete commits.
- Do not rewrite Git history.
- Do not change branches or detach HEAD.
- Do not modify Git configuration.
- Do not modify Git hooks.
- Do not update submodules.
- Do not fetch, pull, push, or otherwise communicate with Git remotes.
- Do not run scripts that perform any of these operations indirectly.

Read-only Git commands are permitted when useful, including:

```sh
git status
git diff
git diff --stat
git diff --check
git log
git show
git branch --show-current
```

When in doubt, do not execute a Git command if its effects are unclear.

Never assume permission to perform a prohibited operation, even if it would normally be part of a development workflow.

Do not stage changes with `git add` unless explicitly requested.

## File and Workspace Safety

- Only modify files necessary to fulfill the task.
- Do not overwrite existing user changes.
- Inspect existing files before modifying them.
- Preserve unrelated modifications.
- Do not delete files unless explicitly requested.
- Do not modify generated files unless explicitly required.
- Do not modify configuration, dependency manifests, or lockfiles without a clear reason.
- Do not introduce temporary files into the repository unnecessarily.
- Never overwrite user data as a shortcut for resolving conflicts.
- Do not assume that untracked files are disposable.
- Avoid broad automated replacements that could affect unrelated files.

## Documentation

- Keep documentation accurate and concise.
- Document user-facing commands, customization options, and important behavior.
- Include practical examples where they improve usability.
- Update documentation when changing user-facing behavior.
- Avoid documenting implementation details that are likely to change.
- Avoid redundant documentation that simply repeats what the code or docstrings already explain.

## Communication

Before making substantial changes:

1. Inspect the existing project structure.
2. Read relevant source files and documentation.
3. Identify existing conventions and constraints.
4. Explain the intended approach when the task is non-trivial.

After making changes:

1. Summarize what changed.
2. List tests and validation commands actually executed.
3. Report any warnings, limitations, or outstanding issues.
4. Explicitly mention anything that could not be validated.

Do not claim to have performed actions that were not actually performed.

## General Rule

When instructions are ambiguous, prefer the least invasive approach.

Preserve user changes, keep the implementation focused, write self-explanatory code, and leave all repository state-changing Git operations to the user.
