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
    ├── .chezmoiignore        # template: targets skipped per profile
    ├── .chezmoitemplates/    # reusable template fragments
    ├── bin/                  # -> ~/bin (helper scripts)
    ├── dot_config/           # -> ~/.config
    │   ├── csh/
    │   ├── fzf/
    │   ├── git/
    │   ├── ripgrep/
    │   └── pycodestyle
    ├── dot_bashrc.tmpl       # -> ~/.bashrc
    ├── dot_bash_logout       # -> ~/.bash_logout
    ├── dot_profile.tmpl      # -> ~/.profile
    ├── dot_cshrc             # -> ~/.cshrc
    ├── dot_login             # -> ~/.login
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

## Components

### Git: `dot_config/git/`

`config.tmpl` renders `~/.config/git/config`:

| Profile      | Main identity | Work identity |
| ------------ | ------------- | ------------- |
| `individual` | personal      | none |
| `composite`  | personal      | `config-work`, included for repositories matching `gitdir/i:**/opt-*/` |
| `business`   | work          | none (work is the main identity) |
| `minimal`    | none          | none |

`config-work.tmpl` has content only for `composite`. For the other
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
- `.cshrc` runs before `.login`. In a login shell, variables exported
  from `~/.config/csh/login` (for example `ANDROID_HOME`) are therefore
  not yet set when `20-paths.csh` runs; they only take effect in shells
  started from that login shell.
- `20-paths.csh` runs for non-interactive shells as well. Keep it free
  of output and avoid forking where possible. The other snippets start
  with `if (! $?prompt ) goto end` and do nothing in scripts.
- Use `-X name` (tcsh) to test whether a command is on the path; it
  does not fork.
- `!` is history-expanded even inside single quotes; write `\!`.

### fzf: `dot_config/fzf/` and `bin/`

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

### GnuPG: `private_dot_gnupg/`

`gpg-agent.conf.tmpl` renders `~/.gnupg/gpg-agent.conf`. On macOS, when
`pinentry-mac` is on the `PATH` at apply time, it sets
`pinentry-program` to that binary so passphrase prompts use the native
dialog. On every other machine it renders empty and no file is written,
leaving gpg-agent on its defaults.

The path is resolved when chezmoi applies, not when gpg-agent starts.
After installing `pinentry-mac`, run `chezmoi apply` and restart the
agent with `gpgconf --kill gpg-agent`.

The shells do the rest of the agent setup: `52-gpg-agents.csh.tmpl`
exports `GPG_TTY`, routes SSH authentication through gpg-agent and
refreshes the agent's tty.

### Other tools

- `dot_config/ripgrep/config`: ripgrep defaults, loaded through
  `RIPGREP_CONFIG_PATH`. `--sort` must stay out of it because it breaks
  streaming for live grep.
- `dot_config/pycodestyle`: Python style settings.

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
