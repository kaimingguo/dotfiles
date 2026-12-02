# Architecture

How the pieces of these dotfiles fit together: how chezmoi turns the source
tree into a home directory, how each program loads its configuration, and
which settings are shared between programs.

## 1. From source tree to home directory

```
repository root
├── .chezmoiroot ──────────► "home": the chezmoi source state
└── home/
    ├── .chezmoi.toml.tmpl ─► chezmoi init ─► ~/.config/chezmoi/chezmoi.toml
    │                         (detects ephemeral / headless / runtime /
    │                          hostname / vimPackDir; nothing is prompted)
    ├── .chezmoidata/ ───────► identity data available to every template
    ├── .chezmoiignore ──────► per-OS filter (Unix files vs. Windows files)
    ├── .chezmoiexternals/ ──► git clones of Vim packages (refreshed every 12h)
    ├── .chezmoitemplates/ ──► shared content, never installed by itself
    └── everything else ─────► chezmoi apply ─► $HOME
```

`chezmoi apply` renders every `*.tmpl` with the machine data, maps names
(`dot_` → `.`, `executable_` → mode 0755, `symlink_` → symlink,
`create_` → written once, `exact_` → unmanaged files removed) and writes the
result into `$HOME`.

### Shared templates and stubs

Content needed in more than one target lives once in `.chezmoitemplates/` and
is pulled in by one-line stub templates:

```
.chezmoitemplates/vim/plugin/mappings.vim
        ▲                        ▲
        │ includeTemplate        │ includeTemplate
dot_vim/plugin/mappings.vim.tmpl   vimfiles/plugin/mappings.vim.tmpl
        │                        │
        ▼                        ▼
~/.vim/plugin/mappings.vim       ~/vimfiles/plugin/mappings.vim (Windows)
```

The same pattern produces `~/.config/starship.toml` and the Windows
`AppData/Local/starship.toml` from `.chezmoitemplates/starship.toml`.

### Platform split

`.chezmoiignore` selects what each machine gets:

| Target | macOS / Linux / WSL | Windows native | Windows MSYS2 |
| ------ | :-----------------: | :------------: | :-----------: |
| bash (`.bashrc`, `.profile`, `.bash_logout`), `.config/fzf/` | ✓ | ✓ (Git Bash) | ✓ |
| tcsh (`.cshrc`, `.login`, `.config/csh/`) | ✓ | — | — |
| `.tmux.conf`, `.gnupg/`, `.config/{ripgrep,pycodestyle,nvim}` | ✓ | — | — |
| `bin/` | all scripts | `vg`, `fzf-preview` | `vg`, `fzf-preview` |
| Vim | `~/.vim`, `~/.vimrc` | `~/vimfiles`, `~/_vimrc` | `~/vimfiles`, `~/_vimrc` |
| starship | `~/.config/starship.toml` | `AppData/Local/starship.toml` | — |

Machine tags change this further:

- **ephemeral** (containers, VMs, Codespaces): Vim gets only the basic
  configuration; the packages (`{{ .vimPackDir }}`, i.e. the externals) are
  ignored. `plugin/extensions.vim` defines a package's mappings, commands
  and autocommands only when it is installed (`s:HasPack()`), so nothing
  points at a missing plugin.
- **headless** (WSL, MSYS2, ephemeral) does not reduce anything: WSL and
  MSYS2 get the full set for their platform.

## 2. Layers

```
┌──────────────────────────────────────────────────────────────────────┐
│ Machine-local (not in the repo)                                      │
│   ~/.config/csh/login   ~/.vim_profile   ~/.vim_after                │
├──────────────────────────────────────────────────────────────────────┤
│ Programs                                                             │
│   tcsh    bash    Vim    tmux    starship    gpg-agent    ripgrep    │
├──────────────────────────────────────────────────────────────────────┤
│ Shared configuration                                                 │
│   ~/.config/fzf/fzfrc        fzf options for every program           │
│   ~/.config/ripgrep/config   rg defaults (RIPGREP_CONFIG_PATH)       │
│   ~/bin/*                    POSIX sh helpers usable from all of them│
├──────────────────────────────────────────────────────────────────────┤
│ External CLI tools (optional, detected at runtime)                   │
│   fzf  fd  rg  bat  eza/tree  starship  gpg  tmux  claude/codex/agy  │
└──────────────────────────────────────────────────────────────────────┘
```

Every optional tool is detected where it is used (`-X` in tcsh,
`command -v` in sh, `executable()` in Vim), so a machine missing some of them
still gets a working configuration.

## 3. Shell start-up

### tcsh (login shell)

```
~/.cshrc
└── ~/.config/csh/rc                  aliases, EDITOR/PAGER, history, key bindings
    └── ~/.config/csh/rc.d/*.csh      in name order:
        ├── 10-environments           MANPATH, RIPGREP_CONFIG_PATH        (interactive)
        ├── 20-paths                  $path                               (every shell)
        ├── 30-aliases                ls / cat / navigation               (interactive)
        ├── 40-completion             complete rules, $hosts              (interactive)
        ├── 51-fzf                    FZF_* env, ef/cdf/fh, key bindings  (interactive)
        ├── 52-gpgconf                GPG_TTY, SSH_AUTH_SOCK              (interactive)
        └── 53-starship               prompt                              (interactive)
~/.login                              login shells, after .cshrc
└── ~/.config/csh/login               machine-local settings and secrets
```

`20-paths` is the only module that runs for non-interactive shells (scripts,
`ssh host cmd`), so it avoids forking: values that need a subprocess
(`GOPATH`, `PYTHONUSERBASE`) are exported once and inherited by child shells.

`rc.d/` is an `exact_` directory, so its contents always match the
repository.

### bash

```
~/.profile                 login: PATH (~/bin, ~/.local/bin), sources ~/.bashrc
~/.bashrc                  interactive: history, prompt, completion, Cargo
└── ~/.config/fzf/fzf.bash FZF_* env + `fzf --bash` bindings and ** completion
```

## 4. fzf: one configuration, four front ends

```
                   ~/.config/fzf/fzfrc  (FZF_DEFAULT_OPTS_FILE)
                   --with-shell='sh -c', layout, preview keys
                                │
        ┌──────────────┬────────┴───────┬──────────────────┐
        ▼              ▼                ▼                  ▼
      tcsh           bash              Vim               tmux
   51-fzf.csh      fzf.bash       extensions.vim     .tmux.conf popups
   FZF_* env       FZF_* env      (falls back to     prefix F, prefix G
   ef cdf fh       fzf --bash      fzfrc/fd when
   ^T ^R M-c       ^T ^R M-c **    not started       │
        │              │           from a shell)     │
        └──────┬───────┘                │            │
               ▼                        ▼            ▼
   ~/bin/fzf-select ─┐            fzf.vim       ~/bin/tmux-fzf-window
   ~/bin/fzf-preview ◄┴── previews  :Files :Rg …  ~/bin/vg
   ~/bin/fkill, ~/bin/vg
```

- **Why `--with-shell`**: fzf runs preview/reload/execute commands with
  `$SHELL`, which is tcsh; all snippets are POSIX sh.
- **Why `fzf-select` exists**: tcsh cannot insert a command's output into the
  line being edited. Its `Ctrl-T` inserts `` "`fzf-select file`" `` (run on
  Enter) and its `Ctrl-R` appends the pick to history for recall with Up.
- The file/dir commands (`fd`, falling back to `rg --files`, then fzf's own
  walker) are defined identically in `51-fzf.csh` and `fzf.bash`; both
  export them, so a bash started from tcsh (or the reverse) agrees.

## 5. Vim

```
~/.vimrc ──► ~/.vim/init.vim            (~/.config/nvim ──► ~/.vim)
             ├── ~/.vim_profile          machine-local, before plugins
             ├── options                 editing, UI, completion, cache/undo dir
             └── ~/.vim_after            machine-local, last
~/.vim/plugin/                          sourced after the vimrc
             ├── mappings.vim            core key mappings
             ├── commands.vim            :Bclose :DiffDisk :Claude …
             ├── autocmds.vim            last position, disk-change handling
             └── extensions.vim          one section per package (netrw, Copilot, fzf):
                                         its options, mappings, commands, autocommands
~/.vim/pack/*/start/                    copilot.vim, fzf, fzf.vim (chezmoi externals)
~/.vim/autoload/                        loaded on first use
             ├── buffer.vim              buffer#Close()
             ├── agentcli.vim            agent CLIs in a tmux pane or :terminal
             └── diskchange.vim          reload / conflict diff for files changed on disk
```

Rules that keep this working:

- `plugin/*.vim` runs **before** `pack/*/start` is on `'runtimepath'`, so it
  may only set variables and define mappings/commands; anything that calls a
  package's functions belongs in `after/plugin/`.
- Behaviour lives in `autoload/` functions; `plugin/` files only wire
  commands, mappings and autocommands to them, keeping start-up cheap.

### Integration points

| Feature | Talks to |
| ------- | -------- |
| `agentcli` (`:Claude`, `:AiAdd`, …) | tmux (`split-window`, `send-keys`) when `$TMUX` is set, otherwise `:terminal` |
| fzf.vim | tmux popup when inside tmux; `fzfrc`; `rg` (with `~/.config/ripgrep/config`) |
| `diskchange` | `FileChangedShell`, `BufWritePre`; opens a diff split on conflict |
| Copilot | `<C-l>` in insert mode; `<Tab>` left to the completion menu |

## 6. tmux

`~/.tmux.conf` sets terminal/colour options, vi keys, mouse, clipboard
(OSC 52 plus the native tool found at start), SSH-aware pane borders and
status line, and the fzf popups (`prefix F`, `prefix G`, tmux 3.2+).
Programs inside tmux detect it through `$TMUX`: fzf.vim and `agentcli` then
use popups and panes instead of Vim windows.

## 7. Security-related pieces

- `~/.gnupg` is `private_` (mode 0700); `gpg-agent.conf` selects
  `pinentry-mac` on macOS when installed.
- `52-gpgconf.csh` always resets `GPG_TTY` to the current terminal (an
  inherited value points elsewhere, e.g. inside tmux) and routes SSH through
  gpg-agent only when no other agent owns `SSH_AUTH_SOCK`.
- Secrets and machine-specific values never go into the repository: they
  belong in `~/.config/csh/login` (created once from a commented template,
  never overwritten), `~/.vim_profile` or `~/.vim_after`.
