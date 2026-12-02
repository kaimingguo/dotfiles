# AGENTS.md

Guidance for coding agents (and humans) working on this repository: personal
dotfiles managed with [chezmoi](https://www.chezmoi.io/). User-facing
documentation is in [`README.md`](README.md); keep it in sync with any change
of tools, file layout or installation steps.
How the pieces fit together (load order, shared settings, integration
points) is described in [`docs/architecture.md`](docs/architecture.md);
update it when that changes.

## Layout

- chezmoi source state is under `home/` (`.chezmoiroot`); the repository root
  holds only project files.
- Shared content lives in `home/.chezmoitemplates/` and is included by
  one-line stubs: `{{ includeTemplate "vim/plugin/foo.vim" . }}`.
- **Every new Vim file needs three files**: the template under
  `home/.chezmoitemplates/vim/…` plus a `.tmpl` stub under both
  `home/dot_vim/…` and `home/vimfiles/…`.
- `home/dot_config/csh/exact_rc.d/` is an `exact_` directory: chezmoi deletes
  unmanaged files there. Never tell users to drop local files into it; local
  settings go in `~/.config/csh/login` (a `create_` file, never overwritten).
- Shell-agnostic helpers are POSIX `sh` scripts in `home/bin/`
  (`executable_` prefix) so tcsh, bash and tmux can all use them.

## Conventions

- Match the existing file headers (Emacs/Vim modelines) and indentation:
  - Vim script: 2 spaces; wrap scripts in the `cpo` save/restore block with
    the `vint` comments; functions are `abort`; use `l:`/`s:` scopes.
  - csh: tabs; interactive-only `rc.d` modules start with `onintr -` and
    `if (! $?prompt ) goto end` and end with the `end:` label.
  - sh scripts: tabs, `#!/bin/sh`, POSIX only, a usage comment at the top.
- Vim file roles: options in `init.vim`; core mappings, commands and
  autocommands in `plugin/mappings.vim`, `plugin/commands.vim` and
  `plugin/autocmds.vim`; functions in `autoload/`.
- **Everything for a package** (pack/*) -- options, mappings, commands,
  autocommands -- lives in its own section of `plugin/extensions.vim`
  (header `" ` + 78 dashes), so settings and bindings cannot drift apart.
  Mappings/commands/autocommands go inside `if s:HasPack('name')`:
  ephemeral machines have no packages.
- Detect optional tools at runtime (`-X cmd` in tcsh, `command -v` in sh,
  `executable()` in Vim); never assume they are installed.
- Never commit secrets or machine-specific values; use templates/data or
  `~/.config/csh/login`.
- Commit messages: imperative summary in the existing style
  ("Add …", "Refactor …", "Update …").

## Pitfalls (each has bitten this repo)

- **tcsh `!`**: history-expanded even inside single quotes and backquotes in
  sourced files; one bad expansion breaks shell start-up with
  `…: Event not found.` Use `\!`, or avoid `!` in embedded awk/sed
  (`"\041"`). Grep for `!` after editing any csh file.
- **tcsh command tests**: use `-X cmd`, not `` `where cmd` ``.
- **fzf and `$SHELL`**: the login shell is tcsh; fzf runs child commands with
  `$SHELL` unless `--with-shell='sh -c'` (set in `~/.config/fzf/fzfrc`).
  Scripts that start fzf should not rely on the user's shell either.
- **Vim `expand()` and `'wildignore'`**: `expand()` filters through
  `'wildignore'` and returns `""` for matching or non-existent paths; build
  paths by string concatenation (`$HOME . '/…'`).
- **chezmoi config template**: after changing `home/.chezmoi.toml.tmpl`,
  `chezmoi init` must be re-run.
- **Go templates**: `:=` inside an `if` block declares a new variable; use
  `=` to assign to an outer one.

## Verifying changes

Never run `chezmoi apply` against the real home directory to test. Instead:

```sh
# Render a single template
chezmoi execute-template < home/path/to/file.tmpl

# Render the whole tree into a scratch home (skip network externals)
chezmoi archive --exclude=externals -o /tmp/dotfiles.tar
mkdir -p /tmp/fakehome && tar -x -C /tmp/fakehome -f /tmp/dotfiles.tar

# Interactive tcsh / bash against it; check for start-up errors.
# Link ~/.ssh in as well: some start-up code only runs when files exist.
env -i HOME=/tmp/fakehome TERM=xterm-256color PATH=/usr/bin:/bin:/opt/local/bin tcsh -i </dev/null
env -i HOME=/tmp/fakehome TERM=xterm-256color PATH=/usr/bin:/bin:/opt/local/bin bash -i </dev/null

# Vim: load the config headless
vim -Nu home/.chezmoitemplates/vim/init.vim -es \
  --cmd 'set rtp^=home/.chezmoitemplates/vim' -c 'runtime! plugin/*.vim' -c 'qa!'
```

Key bindings (fzf, tmux) are best checked by driving a separate tmux server
(`tmux -S /tmp/test.sock …`, `send-keys`, `capture-pane`), never the user's
own session. YAML files must pass `yamllint` (`.yamllint`).
