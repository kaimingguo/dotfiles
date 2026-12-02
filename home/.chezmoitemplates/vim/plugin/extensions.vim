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

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
