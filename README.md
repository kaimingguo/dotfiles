# dotfiles

[![GitHub last commit](https://img.shields.io/github/last-commit/kaimingguo/dotfiles?color=purple&style=for-the-badge)](https://github.com/kaimingguo/dotfiles/commits/main "Commit History")

My dotfiles, managed with [chezmoi](https://github.com/twpayne/chezmoi).

One source tree configures macOS, Linux, FreeBSD (including jails), WSL
and MSYS, and adapts to each machine through a profile.

## What's inside

| Area        | Files                                                        |
| ----------- | ------------------------------------------------------------ |
| tcsh / csh  | `~/.cshrc`, `~/.login`, `~/.config/csh/` (modular `rc.d` snippets) |
| bash / sh   | `~/.bashrc`, `~/.profile`, `~/.bash_logout`                  |
| Git         | `~/.config/git/config`, with separate personal and work identities and GPG signing |
| GnuPG       | `~/.gnupg/gpg-agent.conf` (native pinentry on macOS)         |
| fzf         | `~/.config/fzf/`, shared by bash and tcsh, plus helpers in `~/bin` (`vg`, `fkill`, `fzf-select`, `fzf-preview`, `tmux-fzf-window`) |
| Other tools | `~/.config/ripgrep/config`, `~/.config/pycodestyle`          |

## Install

Requires chezmoi 2.50.0 or newer.

```sh
chezmoi init --apply kaimingguo
```

To review the changes before anything is written:

```sh
chezmoi init kaimingguo
chezmoi diff
chezmoi apply
```

## Profiles

The first `chezmoi init` asks for a machine profile, which decides which
Git identities are installed:

| Profile      | Personal identity | Work identity |
| ------------ | ----------------- | ------------- |
| `individual` | yes               | no            |
| `business`   | no                | yes           |
| `composite`  | yes               | yes, for repositories under an `opt-*` directory |
| `minimal`    | no                | no            |

Containers, Codespaces and other throwaway machines are detected
automatically and get `minimal` without a prompt. To choose a profile
without the prompt:

```sh
chezmoi init --apply --promptChoice "Select machine profile=composite" kaimingguo
```

## Local settings

Machine-specific settings and secrets (SDK locations, API tokens) go in
`~/.config/csh/login`. chezmoi creates that file once from a commented
template and never overwrites it, and it is not tracked in this
repository.

## Daily use

```sh
chezmoi edit ~/.cshrc   # edit the source of a managed file
chezmoi diff            # preview pending changes
chezmoi apply           # apply them
chezmoi update          # pull the latest version and apply it
```

## Documentation

- [docs/architecture.md](docs/architecture.md): layout, template data,
  profiles and how each component is loaded.
- [AGENTS.md](AGENTS.md): rules for coding agents working in this
  repository.

## License

[BSD 3-Clause](LICENSE)
