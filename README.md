# dotfiles

[![GitHub last commit](https://img.shields.io/github/last-commit/kaimingguo/dotfiles?color=purple&style=for-the-badge)](https://github.com/kaimingguo/dotfiles/commits/main "Commit History")
[![License](https://img.shields.io/github/license/kaimingguo/dotfiles?color=blue&style=for-the-badge)](LICENSE "BSD 3-Clause License")
[![chezmoi](https://img.shields.io/badge/chezmoi-2.50.0%2B-teal?style=for-the-badge)](https://www.chezmoi.io/ "Requires chezmoi 2.50.0 or newer")
[![macOS](https://img.shields.io/badge/macOS-000000?style=for-the-badge&logo=apple)](https://github.com/kaimingguo/dotfiles/wiki/Host-macOS "macOS setup")
[![WSL](https://img.shields.io/badge/WSL-FCC624?style=for-the-badge&logo=linux&logoColor=black)](https://github.com/kaimingguo/dotfiles/wiki/Host-Windows "Windows setup (WSL)")
[![Debian](https://img.shields.io/badge/Debian-A81D33?style=for-the-badge&logo=debian)](https://github.com/kaimingguo/dotfiles/wiki/Host-Debian "Debian / Ubuntu setup")
[![FreeBSD](https://img.shields.io/badge/FreeBSD-AB2B28?style=for-the-badge&logo=freebsd)](https://github.com/kaimingguo/dotfiles/wiki/Host-FreeBSD "FreeBSD setup")
[![Windows](https://img.shields.io/badge/Windows-0078D6?style=for-the-badge)](https://github.com/kaimingguo/dotfiles/wiki/Host-Windows "Windows setup")

My dotfiles, managed with [chezmoi](https://github.com/twpayne/chezmoi).

One source tree configures macOS, Linux, FreeBSD (including jails), WSL,
MSYS and native Windows, and adapts to each machine through a profile.
Files that do not apply to a platform, such as the shell and tmux
configuration on native Windows, are skipped there.

## What's inside

| Area        | Files                                                        |
| ----------- | ------------------------------------------------------------ |
| tcsh / csh  | `~/.cshrc`, `~/.login`, `~/.config/csh/` (modular `rc.d` snippets) |
| bash / sh   | `~/.bashrc`, `~/.profile`, `~/.bash_logout`                  |
| Git         | `~/.config/git/config` (`~/AppData/Local/git/config` on native Windows, where `~/.config` is a link to `AppData/Local`), with separate personal and work identities and GPG signing |
| Vim         | `~/.vim/` and `~/.vimrc` (`~/vimfiles/` and `~/_vimrc` on native Windows), with plugins cloned as native packages |
| tmux        | `~/.tmux.conf`: vi keys, system clipboard, fzf popups        |
| PowerShell  | one profile for PowerShell 7 and Windows PowerShell 5.1 (on Windows only when Documents is not in OneDrive) |
| GnuPG       | `~/.gnupg/gpg-agent.conf` (native pinentry on macOS; not managed on Windows) |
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

Machine-specific settings and secrets stay out of this repository:

| File                  | Used for |
| --------------------- | -------- |
| `~/.config/csh/login` | tcsh: SDK locations, API tokens. Created once from a commented template and never overwritten. |
| `~/.vim_profile`      | Vim: settings read before the plugin files load |
| `~/.vim_after`        | Vim: settings read at the very end |
| `~/.bash_aliases`     | bash: extra aliases |

## Vim plugins

Plugins are listed in `home/.chezmoidata/vim-packs.yaml` and cloned by
chezmoi into Vim's package directory; `chezmoi apply` installs them and
refreshes them weekly.

Two AI assistants are installed, and at most one is loaded: llama.vim
when `llama-server` is on the `PATH`, otherwise GitHub Copilot. To
choose, add one line to `~/.vim_profile`:

```vim
let g:ai_assistant = 'copilot'   " or 'llama', or 'none'
```

Suggestions are accepted with `Ctrl-l` (whole suggestion) or `Ctrl-j`
(current line); `Tab` stays with the completion menu.

`:Claude`, `:Codex` and `:Agy` open Claude Code, Codex or agy beside
Vim: in a tmux pane when Vim runs inside tmux, otherwise in a
`:terminal` window, on the right (or at the bottom with
`let g:agent_position = 'bottom'`). They continue the latest
conversation; `:Claude new` starts a new one and `:Claude resume` picks
one. `<leader>aa` sends the current file, or the selected lines, to the
agent. Files the agent changes are reloaded when you return to Vim's
pane (tmux `focus-events`) or window. In tmux, Shift+Enter inserts a
newline in the agent's prompt and its notifications reach the
terminal (`extended-keys`, `allow-passthrough`).

`:Gist` shares the buffer, or the selected lines with `:'<,'>Gist`, as
a secret GitHub gist through the [GitHub CLI](https://cli.github.com/)
(`gh`, logged in with `gh auth login`); `:Gist!` makes it public, and
any text after the command becomes its description. The gist URL is
copied to the clipboard. The command exists only where `gh` is
installed.

Language servers run through vim-lsp, with completion as you type from
the server and the open buffers. Run `:LspInstallServer` in a file to
install its server; servers already on the `PATH` are used as they are.
See [docs/architecture.md](docs/architecture.md) for the key bindings.

Snippets come from [vim-vsnip](https://github.com/hrsh7th/vim-vsnip)
with the [friendly-snippets](https://github.com/rafamadriz/friendly-snippets)
collection: they appear in the completion menu, and completing a
function from a language server fills in its parameters. `Ctrl-f`
expands a snippet or jumps to the next placeholder, `Ctrl-b` jumps
back.

`gcc` / `gc{motion}` toggle comments, `%` jumps between matching
keywords such as `if` / `endif`, and yanked text is briefly
highlighted: these use the `comment`, `matchit` and `hlyank` packages
that come with Vim (with
[vim-commentary](https://github.com/tpope/vim-commentary) on Vim older
than 9.1).

[vim-surround](https://github.com/tpope/vim-surround) adds, changes
and deletes surrounding quotes, brackets and tags (`ysiw"`, `cs"'`,
`ds(`), and [vim-repeat](https://github.com/tpope/vim-repeat) lets `.`
repeat them.

Git is covered by [vim-fugitive](https://github.com/tpope/vim-fugitive)
(`<leader>gs` status, `<leader>gb` blame, `<leader>gd` diff) and
[vim-gitgutter](https://github.com/airblade/vim-gitgutter) (changed
lines in the sign column; `]c` / `[c` jump between hunks, `<leader>ga`
stages one).

[fzf.vim](https://github.com/junegunn/fzf.vim) picks files (`Ctrl-p`),
buffers (`<leader>b`) and `rg` matches (`<leader>fg`) with fzf, using
the same fzf settings as the shells; it needs `fzf` on the `PATH`.
`<leader>ft` picks a symbol of the current file, an outline for files
without a language server; it needs
[Universal Ctags](https://ctags.io/) (`universal-ctags` in most
package managers).

[Vimwiki](https://github.com/vimwiki/vimwiki) is included for notes and
a diary: `<leader>ww` opens the wiki (`~/vimwiki` unless
`g:vimwiki_list` is set in `~/.vim_profile`).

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
