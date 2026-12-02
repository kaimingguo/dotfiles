# dotfiles

[![GitHub last commit](https://img.shields.io/github/last-commit/kaimingguo/dotfiles?color=purple&style=for-the-badge)](https://github.com/kaimingguo/dotfiles/commits/main "Commit History")

My dotfiles, managed with [chezmoi](https://github.com/twpayne/chezmoi).

They work across macOS, Linux, WSL, Windows and MSYS2, and adapt themselves
per machine through chezmoi templates and a few detected feature tags
(`ephemeral`, `headless`, `runtime`).

## What's inside

| Area | Tool | Files |
| ---- | ---- | ----- |
| Shells | `tcsh`/`csh` (login shell) | `.cshrc`, `.login`, `.config/csh/` |
| | `bash` | `.bashrc`, `.profile`, `.bash_logout` |
| Terminal | `tmux` | `.tmux.conf` |
| Editor | `vim` (also used by `nvim`) | `.vim/`, `.vimrc`, `.config/nvim` → `.vim` |
| Fuzzy finder | [fzf](https://github.com/junegunn/fzf) in shells, Vim and tmux | `.config/fzf/`, `bin/fzf-*` |
| Prompt | [starship](https://starship.rs/) | `.config/starship.toml` |
| Security | GnuPG / gpg-agent (also as SSH agent) | `.gnupg/` |
| Tools | [ripgrep](https://github.com/BurntSushi/ripgrep), `pycodestyle` | `.config/ripgrep/config`, `.config/pycodestyle` |
| Scripts | `vg`, `fkill`, `fzf-preview`, `fzf-select`, `tmux-fzf-window` | `bin/` |

Recommended CLI tools (all optional, detected at runtime): `fzf`, `fd`, `rg`,
`bat`, `tree` or `eza`, `starship`, `gpg`.

## Installation

Install and apply in one command with the chezmoi one-line installer:

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply kaimingguo
```

If chezmoi is already installed:

```sh
chezmoi init --apply kaimingguo
```

`init` generates `~/.config/chezmoi/chezmoi.toml` from
`home/.chezmoi.toml.tmpl`; nothing is prompted, the machine type is detected.
Re-run `chezmoi init` whenever that template changes.

Machine-local settings and secrets (SDK paths, API tokens) go in
`~/.config/csh/login`, which chezmoi creates once from a commented template
and never overwrites.

## Daily use

```sh
chezmoi edit ~/.bashrc   # edit a managed file in the source directory
chezmoi diff             # preview pending changes
chezmoi apply            # apply changes to your home directory
chezmoi update           # pull latest from the repo and apply
```

## License

[BSD 3-Clause](LICENSE) © Kaiming Guo
