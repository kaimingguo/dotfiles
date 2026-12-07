# shellcheck shell=bash
# fzf for bash: key bindings (Ctrl-T, Ctrl-R, Alt-C), ** completion and the
# shared settings. Keep the commands in sync with
# ~/.config/csh/rc.d/51-fzf.csh.

command -v fzf >/dev/null 2>&1 || return 0

if [ -r "$HOME/.config/fzf/config" ]; then
  export FZF_DEFAULT_OPTS_FILE="$HOME/.config/fzf/config"
fi

# File/directory lists: fd, else rg, else fzf's built-in walker
if command -v fd >/dev/null 2>&1; then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
  export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
  _fzf_compgen_path() { fd --hidden --follow --exclude .git . "$1"; }
  _fzf_compgen_dir() { fd --type d --hidden --follow --exclude .git . "$1"; }
elif command -v rg >/dev/null 2>&1; then
  export FZF_DEFAULT_COMMAND='rg --files --hidden --glob !.git'
fi
if [ -n "${FZF_DEFAULT_COMMAND:-}" ]; then
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi

# Previews (fzf-preview lives in ~/bin: bat/tree aware)
export FZF_CTRL_T_OPTS="--preview 'fzf-preview {}'"
export FZF_ALT_C_OPTS="--preview 'fzf-preview {}'"
export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window down,3,hidden,wrap"

# Key bindings and completion: fzf 0.48+ prints them itself; older versions
# ship them as files.
if fzf --bash >/dev/null 2>&1; then
  eval "$(fzf --bash)"
else
  for _fzf_dir in /opt/local/share/fzf/shell /usr/share/doc/fzf/examples \
    /usr/share/fzf /usr/local/opt/fzf/shell /opt/homebrew/opt/fzf/shell; do
    if [ -r "$_fzf_dir/key-bindings.bash" ]; then
      . "$_fzf_dir/key-bindings.bash"
      [ -r "$_fzf_dir/completion.bash" ] && . "$_fzf_dir/completion.bash"
      break
    fi
  done
  unset _fzf_dir
fi