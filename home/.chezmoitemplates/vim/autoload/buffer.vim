" -*- mode: vim; tab-width: 2; indent-tabs-mode: nil -*-
" vi:set filetype=vim tabstop=2 shiftwidth=2 expandtab:

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

""
" Delete the current buffer without closing its window: switch to the
" alternate (or next) buffer first, falling back to an empty one.
function! buffer#Close(...) abort
  let l:current_buf_num = bufnr('%')
  let l:alternate_buf_num = bufnr('#')

  if buflisted(l:alternate_buf_num)
    buffer #
  else
    bnext
  endif

  if bufnr('%') is# l:current_buf_num
    new
  endif

  if buflisted(l:current_buf_num)
    execute('bdelete! ' . l:current_buf_num)
  endif
endfunction

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption