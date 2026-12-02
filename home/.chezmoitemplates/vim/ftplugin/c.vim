" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

" Shared by the c and cpp filetypes. $VIMRUNTIME/ftplugin/cpp.vim also
" sources every ftplugin/c.vim, so guard against loading twice per buffer.
if exists('b:did_user_c_ftplugin')
  finish
endif
let b:did_user_c_ftplugin = 1

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

" Quickly switch the buffer-local indent width.
nnoremap <buffer> <silent> <leader>t2 :setlocal shiftwidth=2 softtabstop=-1<cr>
nnoremap <buffer> <silent> <leader>t4 :setlocal shiftwidth=4 softtabstop=-1<cr>
nnoremap <buffer> <silent> <leader>t8 :setlocal shiftwidth=8 softtabstop=-1<cr>

let b:undo_ftplugin = (exists('b:undo_ftplugin') ? b:undo_ftplugin . ' | ' : '')
      \ . 'silent! execute "nunmap <buffer> <leader>t2"'
      \ . ' | silent! execute "nunmap <buffer> <leader>t4"'
      \ . ' | silent! execute "nunmap <buffer> <leader>t8"'
      \ . ' | unlet! b:did_user_c_ftplugin'

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
