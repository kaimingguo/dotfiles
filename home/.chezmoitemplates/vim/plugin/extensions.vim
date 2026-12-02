" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

" Package configuration. This file runs before pack/*/start is loaded, so set
" options (g:...) here; anything that calls a plugin's autoload functions --
" 'colorscheme' included -- belongs in after/plugin/*.vim instead.
" Key mappings for these extensions live in plugin/mappings.vim.

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

" ------------------------------------------------------------------------------
" Netrw
" ------------------------------------------------------------------------------

" Disable the built-in netrw banner; the file explorer plugin takes over
let g:netrw_banner = 0
let g:netrw_liststyle = 3

" ------------------------------------------------------------------------------
" Completion
" ------------------------------------------------------------------------------

" Close the preview window once completion is done
augroup completion_preview
  autocmd!
  autocmd CompleteDone * if !pumvisible() | pclose | endif
augroup END

" ------------------------------------------------------------------------------
" Copilot
" ------------------------------------------------------------------------------

" Accept suggestions with <C-l> (see plugin/mappings.vim), leave <Tab> for the
" completion menu
let g:copilot_no_tab_map = v:true

" ------------------------------------------------------------------------------
" FZF
" ------------------------------------------------------------------------------

" A Vim started outside a shell (GUI, Dock, ...) misses the shell's fzf setup;
" fill in the shared defaults (~/.config/fzf/fzfrc) so :Files & co. behave
" the same as Ctrl-T in the shell.
if empty($FZF_DEFAULT_OPTS_FILE) && filereadable($HOME . '/.config/fzf/fzfrc')
  let $FZF_DEFAULT_OPTS_FILE = $HOME . '/.config/fzf/fzfrc'
endif
if empty($FZF_DEFAULT_COMMAND) && executable('fd')
  let $FZF_DEFAULT_COMMAND = 'fd --type f --hidden --follow --exclude .git'
endif

" Inside tmux open in a tmux popup, otherwise in a Vim popup window
if !has('gui_running') && !empty($TMUX)
  let g:fzf_layout = {'tmux': '90%,80%'}
else
  let g:fzf_layout = {'window': {'width': 0.9, 'height': 0.8}}
endif

" Open the selection in a tab/split instead of the current window
let g:fzf_action = {
      \ 'ctrl-t': 'tab split',
      \ 'ctrl-x': 'split',
      \ 'ctrl-v': 'vsplit',
      \ }

" Per-command query history: Ctrl-N/Ctrl-P walk it
let g:fzf_history_dir = get(g:, 'vim_cache_dir', $HOME . '/.cache/vim') . '/fzf-history'

" fzf.vim: preview on the right, or above when the window is narrow;
" Ctrl-/ toggles it
let g:fzf_vim = get(g:, 'fzf_vim', {})
let g:fzf_vim.preview_window = ['right,50%,<70(up,40%)', 'ctrl-/']

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
