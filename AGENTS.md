# AGENTS.md

Personal dotfiles managed with [chezmoi](https://www.chezmoi.io/).
Read [docs/architecture.md](docs/architecture.md) before changing
anything: it explains the layout, the template data, the profiles and
how each component is loaded.

## Essentials

- The chezmoi source state is `home/` (see `.chezmoiroot`). Files at the
  repository root are tooling and are never deployed.
- Edit the **source** under `home/`, never the deployed copy in `$HOME`.
  A target path maps to a source path through chezmoi's name prefixes:
  `~/.config/csh/rc.d/20-paths.csh` is
  `home/dot_config/csh/exact_rc.d/20-paths.csh`.
- Files ending in `.tmpl` are Go templates. Keep template actions valid
  and use whitespace trimming (`{{-` / `-}}`) the way the surrounding
  file does, so rendered output has no stray blank lines.
- Requires chezmoi 2.50.0 or newer (`.chezmoiversion`).

## Rules

- Do not run `chezmoi apply`, `chezmoi init` or `chezmoi update` unless
  asked. They rewrite the user's home directory. Use `chezmoi diff`,
  `chezmoi cat` and `chezmoi execute-template` to check your work.
- Never commit secrets, tokens or machine-specific paths. Those belong
  in `~/.config/csh/login`, which is created once from
  `home/dot_config/csh/create_private_login` and is not tracked.
- `exact_` directories delete target files that are missing from the
  source. Do not add or drop the `exact_` prefix without being asked.
- Every configuration must work on macOS, Linux, FreeBSD, WSL, MSYS and
  native Windows (or be skipped there through `home/.chezmoiignore`),
  and with any of the four profiles. Guard platform- or profile-specific
  parts with `.chezmoi.os`, `.runtime` or the profile feature flags, and
  guard optional tools with an existence check.
- Put reusable values in `home/.chezmoidata/*.yaml` and reusable
  template logic in `home/.chezmoitemplates/` instead of repeating them.
- The fzf setup exists twice, for bash (`dot_config/fzf/fzf.bash`) and
  for tcsh (`dot_config/csh/exact_rc.d/51-fzf.csh.tmpl`). Change both
  together.
- The Vim configuration lives in `home/.chezmoitemplates/vim/`. The
  files under `home/dot_vim/` and `home/vimfiles/` are one-line
  `includeTemplate` stubs: do not put content in them. A new Vim file
  needs the real file in `.chezmoitemplates/vim/` plus a `.tmpl` stub at
  the same relative path in both stub trees.
- Tool configuration under `~/.config` works the same way: the real file
  is in `home/.chezmoitemplates/` (`git/config`, `fzf/config`,
  `ripgrep/config`, `pycodestyle`), with a stub in `home/dot_config/`
  and, when native Windows needs it, in `home/AppData/Local/` (or
  directly in `home/` when the Windows program reads it from the home
  directory, like `dot_pycodestyle.tmpl`). On native
  Windows `~/.config` is a link to `AppData/Local` that chezmoi must not
  manage, so never add a `symlink_dot_config` (it collides with
  `dot_config/`) and never make `AppData` an `exact_` directory.
- The PowerShell profile is `home/.chezmoitemplates/powershell/profile.ps1`.
  It must stay ASCII (Windows PowerShell 5.1 reads it as ANSI) and work
  in both editions. Its Windows stubs live under `home/Documents/`, which
  `.chezmoiignore` skips when Documents is redirected to OneDrive.
- Third-party Vim plugins are declared in
  `home/.chezmoidata/vim-packs.yaml` and cloned as chezmoi externals.
  Do not vendor plugin code into the repository. Plugins that must not
  load together (the AI assistants), plugins whose settings are read
  while loading (vimwiki) and plugins that need an external tool
  (vim-gitgutter needs `git`, fzf.vim needs `fzf`) are `dir: opt` and
  are loaded with `:packadd`.
- Configuration of third-party Vim packages goes in
  `after/plugin/extensions.vim`, guarded by its `s:HasPack()` /
  `s:HasAnyPack()` helpers so Vim still starts cleanly when a package
  is missing. A variable that an `opt` package reads while loading must
  be set before its `:packadd`.
- AI suggestions are accepted with `Ctrl-l` and `Ctrl-j` in insert
  mode, and snippets expand and jump with `Ctrl-f` / `Ctrl-b`. Do not
  map `<Tab>` for either: it belongs to the completion menu.
- Vim's bundled optional packages (`comment`, `matchit`, `hlyank`) are
  loaded from `after/plugin/extensions.vim` with `s:HasAnyPack()`, so
  an older Vim without them still starts cleanly.
- LSP key mappings are buffer-local, set from the `lsp_buffer_enabled`
  event in `after/plugin/extensions.vim`. Keep them out of
  `plugin/mappings.vim`. `notimeout` is set, so never add a mapping that
  is a prefix of another one (for example `<leader>c` next to
  `<leader>ca`).
- A file that only applies to some platforms or profiles must also be
  listed in `home/.chezmoiignore`.
- Scripts in `home/bin/` are POSIX `sh`: no bashisms.

## Shell conventions

- csh/tcsh files: tabs, width 8, with the Emacs/Vim modeline used by
  the existing files. Interactive-only snippets start with
  `onintr -` and `if (! $?prompt ) goto end`, and finish with an `end:`
  label followed by `onintr`.
- New csh snippets go in `home/dot_config/csh/exact_rc.d/` as
  `NN-name.csh`, where `NN` sets the load order (`10` environment, `20`
  paths, `30` aliases, `40` completion, `5x` tool integrations).
- Test for commands with `-X name` in tcsh and `command -v name` in
  POSIX shells, without forking a subshell on every start-up.
- Vim script and `dot_tmux.conf`: two spaces, no tabs, with the
  modeline used by the existing files. Vim plugin files save and
  restore `cpo` the way the existing ones do.
- Follow `.editorconfig`: LF line endings, UTF-8, no trailing
  whitespace.

## Checking a change

```sh
chezmoi diff                              # effect on $HOME, nothing written
chezmoi execute-template < FILE.tmpl      # render one template
tcsh -fn FILE.csh                         # parse a csh snippet
sh -n home/bin/executable_NAME            # parse a helper script
chezmoi cat ~/.vim/init.vim               # render one target
chezmoi managed                           # targets on this machine
```

Render a templated shell file before parsing it:

```sh
chezmoi execute-template < FILE.csh.tmpl | tcsh -fn /dev/stdin
```

## Commits

Write commit messages in English, following
[.github/instructions/commit-message-instructions.md](.github/instructions/commit-message-instructions.md):
a capitalized imperative summary of 72 characters or less, then an
optional body wrapped at 72 characters, then an optional footer of
`Token: value` trailers (`Fixes: #123`, `Co-Authored-By: ...`), each
part separated by a blank line. Do not use Conventional Commits
prefixes (`feat:`, `fix:`, ...). Commit only when asked.
