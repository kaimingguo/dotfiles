# Architecture

This repository holds personal dotfiles managed with
[chezmoi](https://www.chezmoi.io/). chezmoi reads a *source state* (this
repository) and renders it into a *target state* (files under `$HOME`).
Nothing here is symlinked: `chezmoi apply` copies or renders each file.

## Repository layout

```
.
├── .chezmoiroot              # contains "home": the source state lives in home/
├── .chezmoiversion           # minimum chezmoi version (2.50.0)
├── .editorconfig
├── AGENTS.md                 # rules for coding agents
├── docs/                     # documentation (this file)
├── README.md
├── LICENSE
└── home/                     # chezmoi source state -> $HOME
    ├── .chezmoi.toml.tmpl    # config template: detects machine, sets data
    ├── .chezmoidata/         # static template data (YAML)
    ├── .chezmoiexternals/    # template: third-party repos to clone
    ├── .chezmoiignore        # template: targets skipped per profile/OS
    ├── .chezmoiscripts/      # scripts run by apply (Windows ~/.config link)
    ├── .chezmoitemplates/    # reusable template fragments and shared files
    ├── bin/                  # -> ~/bin (helper scripts)
    ├── dot_config/           # -> ~/.config (everywhere but native Windows)
    │   ├── csh/
    │   ├── fzf/
    │   ├── git/
    │   ├── ripgrep/
    │   └── pycodestyle
    ├── AppData/Local/        # -> ~/AppData/Local (native Windows only)
    │   ├── fzf/
    │   ├── git/
    │   └── ripgrep/
    ├── dot_pycodestyle.tmpl  # -> ~/.pycodestyle (native Windows only)
    ├── Documents/            # -> ~/Documents (native Windows, not OneDrive)
    │   ├── PowerShell/
    │   └── WindowsPowerShell/
    ├── dot_bashrc.tmpl       # -> ~/.bashrc
    ├── dot_bash_logout       # -> ~/.bash_logout
    ├── dot_profile.tmpl      # -> ~/.profile
    ├── dot_cshrc             # -> ~/.cshrc
    ├── dot_login             # -> ~/.login
    ├── dot_tmux.conf         # -> ~/.tmux.conf
    ├── dot_vim/              # -> ~/.vim (everywhere but native Windows)
    ├── vimfiles/             # -> ~/vimfiles (native Windows only)
    ├── symlink_dot_vimrc     # -> ~/.vimrc, link to .vim/init.vim
    ├── symlink__vimrc        # -> ~/_vimrc, link to vimfiles/init.vim
    └── private_dot_gnupg/    # -> ~/.gnupg (mode 0700)
```

Because of `.chezmoiroot`, only `home/` is ever deployed. Everything at
the repository root (`docs/`, `AGENTS.md`, `.vscode/`, `README.md`, ...)
is repository tooling and never reaches `$HOME`.

## Source naming

chezmoi encodes target attributes in source file names. The ones used
here:

| Source name            | Effect on the target                                   |
| ---------------------- | ------------------------------------------------------ |
| `dot_foo`              | `.foo`                                                 |
| `executable_foo`       | `foo`, mode `0755`                                     |
| `private_foo`          | `foo`, no group/other permissions                      |
| `create_foo`           | written only if the target does not exist yet          |
| `exact_dir/`           | target files not present in the source are **removed** |
| `symlink_foo`          | `foo` is a symlink; the file content is the link target |
| `foo.tmpl`             | rendered as a Go template; `.tmpl` is dropped          |

Prefixes combine in a fixed order, e.g. `create_private_login` is a
create-once file with mode `0600` named `login`, and
`private_dot_gnupg/` is the directory `.gnupg` with mode `0700`.

A file that renders to nothing is not created, and is removed if it
already exists. Templates use this to switch a whole file off on
machines where it does not apply.

## Machine data

Templates get their data from two places.

### Computed per machine: `home/.chezmoi.toml.tmpl`

Evaluated by `chezmoi init`; the result is stored in
`~/.config/chezmoi/chezmoi.toml`.

| Key          | Values                                           | How it is decided |
| ------------ | ------------------------------------------------ | ----------------- |
| `.runtime`   | `native`, `wsl`, `msys`, `jail`                  | Linux kernel release contains "microsoft"; Windows with `$MSYSTEM`; FreeBSD `security.jail.jailed` |
| `.ephemeral` | bool                                             | Codespaces, dev containers, container cgroup, or user `root`/`ubuntu`/`vagrant`/`vscode` |
| `.headless`  | bool                                             | true for every non-native runtime and every ephemeral machine |
| `.profile`   | `individual`, `business`, `composite`, `minimal` | prompted once on an interactive, non-ephemeral machine; default `minimal` |

An unknown profile makes `chezmoi init` fail.

### Static: `home/.chezmoidata/*.yaml`

| File            | Key         | Content |
| --------------- | ----------- | ------- |
| `profiles.yaml` | `.profiles` | feature flags per profile (see below) |
| `git.yaml`      | `.git`, `.gcm` | default branch, personal and work identities, work `includeIf` pattern, Git Credential Manager paths on Windows |
| `gpg.yaml`      | `.gpg`      | candidate `gpg.exe` paths on Windows |
| `ssh.yaml`      | `.ssh`      | candidate `ssh.exe` / `ssh-add.exe` paths on Windows |
| `vim-packs.yaml` | `.vimPacks` | Vim packages to clone, and whether each is loaded automatically |

### Profiles

A profile is a pair of feature flags. Templates look them up with
`{{ $features := index .profiles .profile }}`.

| Profile      | `personal` | `work` |
| ------------ | ---------- | ------ |
| `individual` | true       | false  |
| `business`   | false      | true   |
| `composite`  | true       | true   |
| `minimal`    | false      | false  |

### Template fragments: `home/.chezmoitemplates/`

- `git/user`: renders `[user]`, `[commit]` and `[tag]` for one identity.
  Signing is turned on only when `signingKey` is non-empty.
- `windows/executable`: takes `(dict "root" . "paths" <list>)` and
  returns the first path that exists, converted with `wslpath -u` under
  WSL. It returns an empty string on any machine that is neither Windows
  nor WSL, so callers must handle the empty case.
- `vim/`: the whole Vim configuration (`init.vim`, `autoload/`,
  `plugin/`). It lives here because it is deployed to two different
  target directories; see [Vim](#vim-dot_vim-vimfiles-and-chezmoitemplatesvim).
- `git/config`, `git/config-work`, `fzf/config`, `ripgrep/config` and
  `pycodestyle`: the tool configuration, for the same reason; see
  [`~/.config` and `AppData/Local`](#config-and-appdatalocal).
  Everything in this directory is parsed as a Go template, so a plain
  file kept here must not contain `{{`.

### Skipped targets: `home/.chezmoiignore`

The source tree holds files for every platform; `.chezmoiignore` is a
template that removes the ones that do not apply to this machine.

| Condition                         | Targets skipped |
| --------------------------------- | --------------- |
| profile `individual`              | `~/.config/git/config-work` |
| Windows (native or MSYS)          | `~/.cshrc`, `~/.login`, `~/.config/csh/`, `~/.gnupg/` |
| native Windows                    | `~/bin/`, `~/.profile`, `~/.bashrc`, `~/.bash_logout`, `~/.tmux.conf`, `~/.vim/`, `~/.vimrc`, all of `~/.config/` |
| everything except native Windows  | `~/vimfiles/`, `~/_vimrc`, `~/AppData/`, `~/.pycodestyle`, the `link-config.ps1` script |
| Documents is not `~/Documents` (OneDrive), or not native Windows | `~/Documents/` |
| Windows, or `pwsh` not installed  | `~/.config/powershell/` |

When a new file only makes sense on some platforms, add it here as
well.

## Components

### `~/.config` and `AppData/Local`

On native Windows `~/.config` is a link to `%LOCALAPPDATA%`
(`~/AppData/Local`), so that programs following the XDG layout (Git,
chezmoi itself) and Windows programs share one directory. chezmoi cannot
manage files below a link: it would replace the link with a real
directory, and with it lose its own configuration and state in
`~/.config/chezmoi`. The configuration is therefore deployed the same way
as Vim's:

- The real content is in `home/.chezmoitemplates/` (`git/config`,
  `git/config-work`, `fzf/config`, `ripgrep/config`, `pycodestyle`).
- `home/dot_config/` and `home/AppData/Local/` hold one-line stubs,
  `{{ includeTemplate "<path>" . }}`, at the same relative path.
  `pycodestyle` is the exception on native Windows: it is read from
  `~/.pycodestyle` there, so its stub is `home/dot_pycodestyle.tmpl`
  instead of one under `AppData/Local/`.
- `.chezmoiignore` skips all of `~/.config` on native Windows and all of
  `~/AppData` everywhere else.
- `.chezmoiscripts/run_before_link-config.ps1.tmpl` runs before every
  apply on native Windows and creates the link when it is missing: a
  symbolic link, or a junction when the shell may not create symbolic
  links. It never deletes anything; a real `~/.config` directory is
  reported and left for you to move.

`AppData/Local/` only has stubs for what native Windows uses; csh and
bash files exist only under `dot_config/`. Neither directory is `exact_`:
chezmoi must never delete what it does not manage in `AppData/Local`.

To add a tool configuration, put the file in `.chezmoitemplates/` and a
stub in `dot_config/`, plus one in `AppData/Local/` if native Windows
needs it.

A machine whose profile was initialized from Git Bash or MSYS2 has
`.runtime` `msys` and still gets `~/.config`; do not combine that with
the link.

### Git: `.chezmoitemplates/git/`

`git/config` renders `~/.config/git/config` (`~/AppData/Local/git/config`
on native Windows):

| Profile      | Main identity | Work identity |
| ------------ | ------------- | ------------- |
| `individual` | personal      | none |
| `composite`  | personal      | `config-work`, included for repositories matching `gitdir/i:**/opt-*/` |
| `business`   | work          | none (work is the main identity) |
| `minimal`    | none          | none |

`git/config-work` has content only for `composite`. For the other
profiles it renders empty, and chezmoi does not create empty files;
`.chezmoiignore` additionally skips it for `individual`.

On Windows and WSL the template also points Git at the Windows `gpg.exe`
and, for non-native runtimes, at Git Credential Manager.

### POSIX shells: `dot_profile.tmpl`, `dot_bashrc.tmpl`, `dot_bash_logout`

Debian-style defaults with a few additions: a `gpg` alias to the Windows
binary under MSYS and WSL, the WSL SSH agent bridge
(`~/.local/bin/wsl2-ssh-agent`), Cargo, NVM, and the fzf integration
from `~/.config/fzf/fzf.bash`. `~/.profile` adds `~/bin` and
`~/.local/bin` to `PATH`.

Under MSYS, `~/.profile` also exports `XDG_CONFIG_HOME`,
`XDG_DATA_HOME` and `XDG_CACHE_HOME` as Windows-style paths inside the
MSYS home (via `cygpath -m`). Native Windows programs started from the
shell would otherwise resolve those directories from `%USERPROFILE%`.

### csh / tcsh: `dot_cshrc`, `dot_login`, `dot_config/csh/`

tcsh is the login shell on the main machines. The files in `$HOME` are
thin loaders; the real configuration lives under `~/.config/csh/`.

```
every shell:   /etc/csh.cshrc -> ~/.cshrc -> ~/.config/csh/rc
                                              -> ~/.config/csh/rc.d/*.csh
login shells:  ... then /etc/csh.login -> ~/.login -> ~/.config/csh/login
```

| Source file                       | Purpose |
| --------------------------------- | ------- |
| `rc`                              | base aliases, `EDITOR`/`PAGER`, prompt, history, key bindings, then sources `rc.d/*.csh` in lexical order |
| `exact_rc.d/10-environments.csh`  | `MANPATH`, root-only privacy settings, `RIPGREP_CONFIG_PATH` |
| `exact_rc.d/20-paths.csh`         | `PATH` entries for Android, .NET, Flutter, Java, Go, Python user base, Cargo, `~/bin`, `~/.local/bin` |
| `exact_rc.d/30-aliases.csh.tmpl`  | navigation aliases, `eza`/`exa`/`ls`, `bat`, `fd`; OS-specific parts |
| `exact_rc.d/40-completion.csh`    | tcsh `complete` rules |
| `exact_rc.d/51-fzf.csh.tmpl`      | fzf environment, aliases (`ef`, `cdf`, `fh`) and key bindings |
| `exact_rc.d/52-gpg-agents.csh.tmpl` | WSL SSH agent bridge, `GPG_TTY`, SSH through gpg-agent |
| `fzf-history.csh`                 | history picker sourced by the `fh` alias and Ctrl-R |
| `create_private_login`            | seed for `~/.config/csh/login` |

Things to know before editing:

- `rc.d` is an `exact_` directory. A snippet that exists in
  `~/.config/csh/rc.d/` but not in the source is deleted on the next
  apply. Add new snippets to the source, not to the target.
- Numeric prefixes set the order: `10` environment, `20` paths, `30`
  aliases, `40` completion, `5x` tool integrations.
- `~/.config/csh/login` is the place for machine-local and secret
  settings (SDK locations, API tokens). It is created once from
  `create_private_login` with mode `0600` and never overwritten, so
  later edits to the seed do not reach existing machines.
- `.cshrc` runs before `.login`, so in a login shell the variables
  exported from `~/.config/csh/login` (for example `ANDROID_HOME` or
  `JAVA_HOME`) are not yet set when `20-paths.csh` first runs.
  `dot_login` therefore sources `20-paths.csh` again right after
  `~/.config/csh/login`. The snippet skips directories already on the
  `path` and moves `~/bin` and `~/.local/bin` back to the front, so the
  second run only adds what is new.
- `20-paths.csh` runs for non-interactive shells as well. Keep it free
  of output and avoid forking where possible. The other snippets start
  with `if (! $?prompt ) goto end` and do nothing in scripts.
- Use `-X name` (tcsh) to test whether a command is on the path; it
  does not fork.
- `!` is history-expanded even inside single quotes; write `\!`.

### fzf: `.chezmoitemplates/fzf/`, `dot_config/fzf/` and `bin/`

`fzf/config` holds the options shared by every consumer and is loaded
through `FZF_DEFAULT_OPTS_FILE`. It sets `--with-shell='sh -c'` because
the login shell is tcsh and fzf's preview and reload snippets are POSIX.

Each shell has its own integration, and the two must be kept in sync:

- bash: `dot_config/fzf/fzf.bash`
- tcsh: `dot_config/csh/exact_rc.d/51-fzf.csh.tmpl`

tcsh cannot insert a command's output into the line being edited, so its
bindings go through helper scripts instead of fzf's own shell
integration.

| Script (`home/bin/executable_*`) | Purpose |
| -------------------------------- | ------- |
| `fzf-select`                     | pick files, a directory or a history entry with the same commands and options as the key bindings |
| `fzf-preview`                    | preview a file or directory (`eza`/`tree`/`ls`, `bat`/`head`, `file`) |
| `vg`                             | live ripgrep search, open the match in vim |
| `fkill`                          | pick processes and kill them |
| `tmux-fzf-window`                | switch to any tmux window |

All helper scripts are POSIX `sh`, so they work from either shell.

### PowerShell: `.chezmoitemplates/powershell/`

`powershell/profile.ps1` is one profile for PowerShell 7 and Windows
PowerShell 5.1. It must stay ASCII, because Windows PowerShell reads a
file without a byte order mark as ANSI.

| Platform | Deployed to |
| -------- | ----------- |
| native Windows, Documents not redirected | `~/Documents/PowerShell/` and `~/Documents/WindowsPowerShell/`, as `Microsoft.PowerShell_profile.ps1` |
| native Windows, Documents in OneDrive | nothing |
| Linux, macOS with `pwsh` | `~/.config/powershell/Microsoft.PowerShell_profile.ps1` |
| MSYS, WSL without `pwsh` | nothing |

On Windows PowerShell reads its profile only from the Documents folder,
and OneDrive moves that folder into the OneDrive folder when it backs
Documents up. chezmoi targets have a fixed path, and a file in a synced
folder would be written both by chezmoi and by OneDrive from other
machines. `.chezmoiignore` therefore reads the Documents location from
the registry (`HKCU\...\User Shell Folders`, value `Personal`) and
manages `~/Documents` only when it is `%USERPROFILE%\Documents`. On a
machine whose Documents is in OneDrive the profile is left to OneDrive.

Settings that do not belong in the repository go in
`private-profile.ps1` next to `$PROFILE`; the profile loads it when it
exists. `powershell.config.json` and the `Modules` and `Scripts`
folders are not managed.

### GnuPG: `private_dot_gnupg/`

`~/.gnupg` is not managed on Windows, where Gpg4win keeps its own
configuration. `gpg-agent.conf.tmpl` renders `~/.gnupg/gpg-agent.conf`. On macOS it sets
`pinentry-program` to `pinentry-mac` so passphrase prompts use the
native dialog. The binary is looked up on the `PATH` at apply time,
then at the paths listed under `gpg.pinentryMac.darwin` in
`.chezmoidata/gpg.yaml`: MacPorts installs it inside
`/Applications/MacPorts/pinentry-mac.app`, which is not on the
`PATH`. On every other machine it renders empty and no file is written,
leaving gpg-agent on its defaults.

`enable-ssh-support` is added on macOS when the machine's chezmoi data
sets `gpgSshSupport = true` (under `[data]` in
`~/.config/chezmoi/chezmoi.toml`), for SSH keys kept on a YubiKey. The
shells route SSH through gpg-agent only when `SSH_AUTH_SOCK` is unset,
and macOS sets it to the system agent, so such a machine also sets
`SSH_AUTH_SOCK` in `~/.config/csh/login`.

The path is resolved when chezmoi applies, not when gpg-agent starts.
After installing `pinentry-mac`, run `chezmoi apply` and restart the
agent with `gpgconf --kill gpg-agent`.

The shells do the rest of the agent setup: `52-gpg-agents.csh.tmpl`
exports `GPG_TTY`, routes SSH authentication through gpg-agent and
refreshes the agent's tty.

### Vim: `dot_vim/`, `vimfiles/` and `.chezmoitemplates/vim/`

Vim looks for its files in `~/.vim` and `~/.vimrc` on Unix-like systems
(including WSL and MSYS) and in `~/vimfiles` and `~/_vimrc` on native
Windows. To serve both from one copy:

- The real content is in `home/.chezmoitemplates/vim/`.
- Every file under `home/dot_vim/` and `home/vimfiles/` is a one-line
  stub, `{{ includeTemplate "vim/<path>" . }}`.
- `.chezmoiignore` keeps only one of the two trees per machine.
- `~/.vimrc` (or `~/_vimrc`) is a symlink to `init.vim` in that tree.

| File (`.chezmoitemplates/vim/`) | Purpose |
| ------------------------------- | ------- |
| `init.vim`                      | options: editing, display, completion, undo/cache directory, clipboard, grep |
| `after/plugin/extensions.vim`   | configuration of the third-party packages (lightline, LSP and completion, snippets, Git, fzf, vimwiki, AI assistant selection) and loading of the bundled ones |
| `plugin/mappings.vim`           | key mappings (leader is Space) |
| `plugin/commands.vim`           | user commands (`:Bclose`, `:Claude`, `:Codex`, `:Gist` through `gh`) |
| `plugin/autocmds.vim`           | autocommands |
| `autoload/buffer.vim`           | `:Bclose` |
| `autoload/agent.vim`            | coding agents in a tmux pane or a terminal window |

To change Vim behaviour, edit the file under `.chezmoitemplates/vim/`.
To add a file, add it there **and** add a stub with the same relative
path, ending in `.tmpl`, to both `dot_vim/` and `vimfiles/`.

Machine-local settings stay out of the repository: `init.vim` sources
`~/.vim_profile` before the plugin files load and `~/.vim_after` at the
end, when they exist.

#### Packages: `.chezmoiexternals/vim-pack.toml.tmpl`

Third-party Vim plugins are not vendored. They are listed in
`.chezmoidata/vim-packs.yaml` and cloned by chezmoi as `git-repo`
externals into Vim's native package directory,
`<packdir>/<owner>/{start,opt}/<name>`, refreshed weekly. Every machine
gets every package.

A package entry has:

- `repo`: `owner/name` on GitHub.
- `dir` (optional): `start` (the default) is loaded automatically;
  `opt` is only loaded on demand with `:packadd`.

chezmoi does not delete externals that drop out of the list or move
between `start/` and `opt/`. Delete the stale directory under `pack/`
by hand, otherwise Vim keeps loading it.

#### Language servers and completion

| Package                   | Role |
| ------------------------- | ---- |
| `vim-lsp`                 | LSP client |
| `async.vim`               | job helpers used by the LSP packages |
| `vim-lsp-settings`        | server configurations; `:LspInstallServer` installs the server for the current file type |
| `asyncomplete.vim`        | completion menu that opens while typing |
| `asyncomplete-lsp.vim`    | completion source: the language server |
| `asyncomplete-buffer.vim` | completion source: words from open buffers |

A server is used when vim-lsp-settings finds it, either installed with
`:LspInstallServer` (under `~/.local/share/vim-lsp-settings/servers`)
or already on the `PATH` (for example `clangd`, `rust-analyzer`).
`:LspStatus` shows what is running.

These keys are buffer-local and exist only in buffers with a running
server; elsewhere they keep their normal Vim meaning:

| Key                 | Action |
| ------------------- | ------ |
| `gd` `gr` `gi` `gt` | definition, references, implementation, type definition |
| `gs` `gS`           | document / workspace symbols |
| `K`                 | hover documentation |
| `[g` `]g`           | previous / next diagnostic |
| `<leader>rn`        | rename |
| `<leader>ca`        | code action |
| `<leader>cf`        | format the buffer, or the selection in visual mode |

In the completion menu, `Tab` / `Shift-Tab` move through the entries,
`Enter` or `Ctrl-y` accepts and `Ctrl-e` closes it. The menu never
inserts or selects an entry on its own (`noinsert,noselect` are added to
`completeopt`).

#### Snippets: `vim-vsnip`, `vim-vsnip-integ`, `friendly-snippets`

| Package             | Role |
| ------------------- | ---- |
| `vim-vsnip`         | expands snippets and moves between their placeholders |
| `vim-vsnip-integ`   | lists snippets in the asyncomplete menu, and tells the language servers that snippets are supported, so completing a function inserts its parameters as placeholders |
| `friendly-snippets` | the snippet collection (VS Code format, many languages) |

Accepting a snippet or an LSP item with placeholders in the completion
menu expands it. `Tab` belongs to the menu and `Ctrl-l` / `Ctrl-j` to
the AI assistant, so snippets use two other insert- and select-mode
keys; where no snippet applies, both keep their usual meaning:

| Key      | Action |
| -------- | ------ |
| `Ctrl-f` | expand the snippet before the cursor, or jump to the next placeholder |
| `Ctrl-b` | jump to the previous placeholder |

Your own snippets live in `~/.vsnip`, one JSON file per file type;
`:VsnipOpen` edits the one for the current buffer.

#### Bundled packages: `comment`, `matchit`, `hlyank`

Three optional packages that ship with Vim (`$VIMRUNTIME/pack/dist/opt`)
are loaded from `after/plugin/extensions.vim` when the Vim has them:

| Package   | Adds |
| --------- | ---- |
| `comment` | `gc{motion}`, `gcc` (line) and `gC` (to the end of the line) toggle comments; `ic` / `ac` text objects in comments |
| `matchit` | `%` also jumps between `if` / `else` / `endif`, HTML tags and similar pairs |
| `hlyank`  | briefly highlights the text just yanked (`g:hlyank_duration`, in ms) |

`comment` exists since Vim 9.1. An older Vim loads `vim-commentary`
instead, an `opt` package with the same `gc` / `gcc` keys.

#### Indentation: `vim-sleuth`

`init.vim` sets the global defaults (spaces, `shiftwidth=4`). In each
buffer vim-sleuth then sets `expandtab`, `shiftwidth` and `tabstop` from,
in order: a modeline, the nearest `.editorconfig`, the file's own
indentation, and other files of the same type in the same or parent
directories. `<leader>i2`, `<leader>i4` and `<leader>i8` still override
it for the current buffer.

vim-sleuth also applies most other `.editorconfig` keys (`charset`,
`end_of_line`, `insert_final_newline`, `max_line_length`), so no
EditorConfig plugin is installed. The one key it ignores is
`trim_trailing_whitespace`.

#### Surroundings: `vim-surround` and `vim-repeat`

vim-surround works on the quotes, brackets and tags around text, with
no configuration:

| Key                | Example | Result |
| ------------------ | ------- | ------ |
| `ys{motion}{char}` | `ysiw"` on `word` | `"word"` |
| `cs{old}{new}`     | `cs"'` on `"word"` | `'word'` |
| `ds{char}`         | `ds(` on `(word)` | `word` |
| `S{char}` (visual) | `S<p>` on a selection | `<p>…</p>` |

An opening bracket adds inner spaces (`ysiw(` gives `( word )`), a
closing one does not. vim-repeat makes `.` repeat these edits. Neither
clashes with the `yg` / `yv` mappings in `plugin/mappings.vim`.

#### Git: `vim-fugitive` and `vim-gitgutter`

The two do different jobs and are both installed:

- vim-fugitive runs Git inside Vim: `:Git` (an interactive status
  window for staging and committing), `:Git blame`, `:Gdiffsplit`,
  `:Gclog` and any other `:Git <command>`. It also gives lightline its
  branch name (`FugitiveHead()`).
- vim-gitgutter marks added, changed and removed lines in the sign
  column and acts on one hunk at a time: preview, stage, undo, jump.

vim-gitgutter is an `opt` package, loaded only when `git` is on the
`PATH` (otherwise it warns at every start). With it, `signcolumn=yes`
is set so the text does not shift as signs come and go. Its own keys
are turned off (`g:gitgutter_map_keys = 0`): they include `<leader>hp`,
`<leader>hs` and `<leader>hu`, which with `notimeout` would make
`<leader>h` wait for another key. All Git keys use `<leader>g` instead:

| Key                  | Action |
| -------------------- | ------ |
| `<leader>gs`         | `:Git` status window (`-` stages, `cc` commits, `g?` lists keys) |
| `<leader>gd`         | `:Gdiffsplit`, the file against the index |
| `<leader>gb`         | `:Git blame` |
| `<leader>gl`         | `:0Gclog`, the history of the current file in the quickfix list |
| `]c` `[c`            | next / previous hunk (in diff mode, next / previous change as usual) |
| `<leader>gp`         | preview the hunk under the cursor |
| `<leader>ga`         | stage the hunk, or the selected lines in visual mode |
| `<leader>gu`         | undo the hunk |
| `ic` `ac`            | text objects for a hunk (`dic`, `vac`) |

#### Fuzzy finder: `fzf.vim`

fzf.vim needs the base Vim plugin of `junegunn/fzf` (`fzf#run`) and the
`fzf` binary. Both packages are `opt` and are loaded only when `fzf` is
on the `PATH`; the binary itself comes from the system package manager,
not from the cloned repository.

fzf reads the same settings as in the shells: `$FZF_DEFAULT_OPTS_FILE`
(`~/.config/fzf/config`) and, for `:Files`, `$FZF_DEFAULT_COMMAND`
(`fd` or `rg`), both exported by the shell configuration. Inside tmux
the picker opens as a tmux popup, elsewhere as a Vim popup window.
`ctrl-t` (open in a tab page) is removed from `g:fzf_action`, leaving
`ctrl-x` / `ctrl-v` for a split; `:Buffers` jumps to a window that
already shows the buffer.

| Key           | Command    | Picks |
| ------------- | ---------- | ----- |
| `Ctrl-p`      | `:Files`   | a file under the current directory |
| `<leader>b`   | `:Buffers` | an open buffer |
| `<leader>fg`  | `:Rg`      | a line matching an `rg` search in the project |
| `<leader>fl`  | `:BLines`  | a line in the current buffer |
| `<leader>fh`  | `:History` | a recently opened file |
| `<leader>ft`  | buffer tags | a symbol (function, class, heading, ...) of the current file, from Universal Ctags |

The other fzf.vim commands (`:GFiles`, `:Commits`, `:Maps`, `:Helptags`,
...) have no key.

`<leader>ft` is the outline for files without a language server (with
one, `gs` lists the same from the server). It needs
[Universal Ctags](https://ctags.io/): `port install universal-ctags`,
`brew install universal-ctags`, `apt install universal-ctags`,
`pkg install universal-ctags`, `winget install UniversalCtags.Ctags`.
Exuberant Ctags (unmaintained since 2009) and the BSD `ctags` of macOS
are not used: on first use the key looks for `uctags` (the FreeBSD
name), then `ctags`, and takes the first whose `--version` says
Universal Ctags. It calls `fzf#vim#buffer_tags()` with that program
because `:BTags` always runs a plain `ctags`. The command has no `2>`
redirection (it uses `--quiet` instead), since Vim may run it through
tcsh. Project-wide `:Tags` has no key: it writes a `tags` file into
the project, which no global gitignore covers here.

To change every match of a search, send the matches to the quickfix
list and edit them there: in `:Rg`, `Alt-a` selects all and `Enter`
fills the quickfix list, then

```vim
:cdo s/old/new/ | update
```

#### Vimwiki

`vimwiki` is an `opt` package because it reads its settings while
loading. `after/plugin/extensions.vim` adjusts them and then runs
`:packadd vimwiki`, so anything set in `~/.vim_profile` (which runs
earlier) is honoured, for example:

```vim
let g:vimwiki_list = [{'path': '~/notes', 'syntax': 'markdown', 'ext': 'md'}]
```

Without `g:vimwiki_list` the wiki is `~/vimwiki` in vimwiki syntax.
Two defaults are changed:

- Table mappings are off, so `Tab` / `Shift-Tab` keep driving the
  completion menu in wiki buffers. Format tables with `:VimwikiTable`
  commands instead.
- `<leader>wt` and `<leader>w<leader>t`, which open the index or the
  diary note in a new tab page, are removed. Use `<leader>ww` and
  `<leader>w<leader>w`.

#### AI assistant

`copilot.vim` and `llama.vim` both show inline suggestions and cannot
be active together, so both are `opt` packages and `after/plugin/extensions.vim` loads at
most one, chosen by `g:ai_assistant`:

| Value     | Loads         | Requirements |
| --------- | ------------- | ------------ |
| `llama`   | `llama.vim`   | Vim 9.1; a llama.cpp server (local or remote, see `g:llama_config`) |
| `copilot` | `copilot.vim` | Vim 9.0.0185; Node.js |
| `none`    | nothing       | |

The default is `llama` when `llama-server` is on the `PATH` and
`copilot` otherwise. Set `g:ai_assistant` in `~/.vim_profile` to choose
explicitly. If the chosen assistant cannot be used, `llama` falls back
to `copilot` and `copilot` to `none`; afterwards `g:ai_assistant` names
the one that was actually loaded.

Before loading `llama.vim`, the file asks the server for `/health`
(with `curl`, on the host of `g:llama_config.endpoint_fim`, by default
`http://127.0.0.1:8012`). If nothing answers, Vim shows a warning and
loads no assistant: it does not fall back to `copilot`, so a stopped
local server never sends the buffer to a remote service. Set
`g:ai_llama_health_check = 0` in `~/.vim_profile` to skip the check.

`<Tab>` is left to the completion menu so the assistants do not fight
LSP completion. Both use the same insert-mode keys instead:

| Key      | Action |
| -------- | ------ |
| `Ctrl-l` | accept the whole suggestion |
| `Ctrl-j` | accept the current line |

#### Coding agents: `autoload/agent.vim`

`:Claude`, `:Codex` and `:Agy` run Claude Code, Codex or agy
(Antigravity) beside the editor. This
is the repository's own code, not a package. Inside tmux the agent gets
a new tmux pane split from Vim's pane; outside tmux it runs in a Vim
`:terminal` window. Either way it starts in Vim's current directory.

| Command               | Runs |
| --------------------- | ---- |
| `:Claude [args]`      | `claude --continue`: the latest conversation in this directory, or a new one when there is none |
| `:Claude new [args]`  | `claude`: a new conversation |
| `:Claude resume [args]` | `claude --resume`: pick a conversation |
| `:Codex ...`          | the same with `codex resume --last`, `codex` and `codex resume` |
| `:Agy ...`            | the same with `agy --continue` and `agy`; `:Agy resume ID` runs `agy --resume ID` (agy has no picker; `agy conversations list` shows the IDs) |

Further arguments go to the agent as typed (`:Claude new --model opus`).
"No conversation" is detected only by the exit status: when
`--continue` fails, a new conversation starts in the same pane.

Placement, from `~/.vim_profile` or `~/.vim_after`:

| Variable               | Default | Meaning |
| ---------------------- | ------- | ------- |
| `g:agent_position`     | `right` | `right` or `bottom`; `:Claude!` uses the other side |
| `g:agent_size`         | `40`    | percentage of the screen width (right) or height (bottom) |
| `g:agent_startup_delay` | `3000` | ms to wait for a new agent before typing a file reference |

| Key                  | Action |
| -------------------- | ------ |
| `<leader>ac` `<leader>aC` | `:Claude`, `:Claude new` |
| `<leader>ax` `<leader>aX` | `:Codex`, `:Codex new` |
| `<leader>ag` `<leader>aG` | `:Agy`, `:Agy new` |
| `<leader>aa`         | type `@file` (or `@file#L10-20` for the selected lines in visual mode) into the agent used last, starting it if needed |

In the `:terminal` window `Esc` and `Ctrl-c` go to the agent (`Esc`
interrupts Claude Code), overriding the global terminal mappings; leave
Terminal mode with `Ctrl-\ Ctrl-n` and change window with `Ctrl-w`.

In tmux the agent's pane is titled with the agent's name, shown in the
pane borders of its window (`pane-border-status top`; the agent may
change the title itself). If the agent exits with an error, the pane
stays open with its message (`remain-on-exit failed-key` on tmux 3.8,
where any key closes it; `failed` on 3.3, closed with `prefix x`).
These options are set in the same tmux command sequence as the split,
so an agent that fails at once is still caught, and `<leader>aa`
starts a new agent instead of typing into a dead pane.

Files an agent changes are reloaded in Vim (`plugin/autocmds.vim`):
`'autoread'` reloads an unmodified buffer whenever Vim runs
`:checktime`, which it does on `FocusGained`, `BufEnter`, `WinEnter`
and `CursorHold`, and a message names the reloaded file. Inside tmux,
`FocusGained` comes from tmux's `focus-events` (see below), so going
back to Vim's pane is enough; with a `:terminal` agent, entering Vim's
window is. A buffer with unsaved changes is not reloaded: Vim asks.

### tmux: `dot_tmux.conf`

One static file, not a template; it adapts at run time with `if-shell`
and `%if`. Notable parts:

- Prefix stays `Ctrl-b`; windows and panes are numbered from 1; vi keys
  in copy mode; mouse on.
- `focus-events` is on: programs in a pane learn when the pane gains or
  loses the focus. Vim uses it to reload files an agent in another
  pane has changed (see "Coding agents").
- On tmux 3.2 or newer `extended-keys` is on, with the `extkeys`
  feature for `xterm*` terminals, so Shift+Enter reaches the agent CLIs
  as its own key (a newline instead of sending the prompt). It assumes
  the outer terminal's `TERM` starts with `xterm`. Run Claude Code's
  `/terminal-setup` outside tmux.
- `allow-passthrough` lets the agents' notification and progress escape
  sequences through to the outer terminal: `all` (also from hidden
  panes) on tmux 3.4 or newer, `on` on 3.3. It also lets anything in a
  pane, a remote shell included, send escape sequences to the outer
  terminal.
- Bells are dropped (`bell-action none`), so an agent that signals with
  a bell leaves no mark on its window.
- `prefix |` and `prefix -` split in the current pane's directory;
  `prefix h/j/k/l` select panes and `prefix H/J/K/L` resize them.
- Copy goes to the system clipboard through OSC 52 and, when available,
  a native tool (`pbcopy` and the like).
- On tmux 3.2 or newer, `prefix F` and `prefix G` open the
  `tmux-fzf-window` and `vg` helpers from `~/bin` in a popup.
- The active pane border turns red while the pane is running `ssh`.

### Other tools

- `.chezmoitemplates/ripgrep/config`: ripgrep defaults, loaded through
  `RIPGREP_CONFIG_PATH`. `--sort` must stay out of it because it breaks
  streaming for live grep.
- `.chezmoitemplates/pycodestyle`: Python style settings, deployed as
  `~/.config/pycodestyle`, or on native Windows as `~/.pycodestyle` (the
  only place pycodestyle looks there). MSYS uses `~/.config/pycodestyle`
  with its own Python.

## Working with the source state

```sh
chezmoi diff                       # what apply would change in $HOME
chezmoi apply --dry-run --verbose  # same, as an apply rehearsal
chezmoi cat ~/.config/git/config   # render one target
chezmoi execute-template < FILE    # render one template to stdout
chezmoi data                       # data visible to templates
chezmoi apply                      # write the target state
```

To add a file, create it under `home/` with the right name prefixes, or
run `chezmoi add PATH` and then adjust the name (for example add
`.tmpl`).

Syntax checks that do not touch `$HOME`:

```sh
tcsh -fn FILE.csh                  # parse a csh snippet without running it
sh -n home/bin/executable_NAME     # parse a helper script
shellcheck home/bin/executable_*   # if shellcheck is installed
```

Templated shell files must be rendered first, e.g.
`chezmoi execute-template < FILE.csh.tmpl | tcsh -fn /dev/stdin`.
