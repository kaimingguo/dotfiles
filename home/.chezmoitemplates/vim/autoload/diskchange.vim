" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

" Handle files changed outside Vim (see plugin/autocmds.vim):
"   - buffer unmodified: reload it silently
"   - buffer modified:   keep the buffer, warn, and on :w open a diff against
"                        the file on disk instead of overwriting it; merge with
"                        do/dp (or edit), then :w! to save
"   - :DiffDisk          open that diff at any time

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

function! s:Warn(msg) abort
  echohl WarningMsg
  echomsg a:msg
  echohl None
endfunction

" Check all buffers for changes on disk, except where :checktime is not
" allowed or would get in the way (command line, cmdwin, terminal).
function! diskchange#Check() abort
  if mode() =~# '^[cr!t]' || getcmdwintype() !=# ''
    return
  endif
  silent! checktime
endfunction

" FileChangedShell: decide what to do instead of Vim's prompt
function! diskchange#OnChange() abort
  let l:buf = str2nr(expand('<abuf>'))
  let l:name = fnamemodify(expand('<afile>'), ':~:.')

  if v:fcs_reason ==# 'deleted'
    let v:fcs_choice = ''
    call setbufvar(l:buf, 'diskchange_conflict', 1)
    call s:Warn(printf('"%s" was deleted on disk; :w recreates it', l:name))
  elseif v:fcs_reason ==# 'conflict' || getbufvar(l:buf, '&modified')
    let v:fcs_choice = ''
    call setbufvar(l:buf, 'diskchange_conflict', 1)
    call s:Warn(printf('"%s" changed on disk and has unsaved changes; '
          \ . ':w opens a diff to merge (:w! overwrites)', l:name))
  else
    let v:fcs_choice = 'reload'
  endif
endfunction

" BufWritePre: refuse a plain :w over a file that changed on disk since the
" buffer diverged from it; show the diff instead.
function! diskchange#BeforeWrite() abort
  if !get(b:, 'diskchange_conflict', 0)
    return
  endif
  if v:cmdbang || !filereadable(expand('<afile>:p'))
    " :w! (after merging), or the file is gone: write and forget the conflict
    unlet b:diskchange_conflict
    return
  endif
  call diskchange#Diff()
  throw 'diskchange: file changed on disk -- merge in the diff (do/dp), then :w! (and confirm with y) to save'
endfunction

" Diff the current buffer against the file on disk in a read-only split
function! diskchange#Diff() abort
  let l:file = expand('%:p')
  if empty(l:file) || !filereadable(l:file)
    call s:Warn('No file on disk to compare with')
    return
  endif

  " Reuse an open [disk] view of this file
  let l:name = '[disk] ' . fnamemodify(l:file, ':~:.')
  let l:existing = bufnr('^' . escape(l:name, '\[]*?~.') . '$')
  if l:existing != -1
    execute 'bwipeout' l:existing
  endif

  let l:filetype = &filetype
  diffthis
  vertical leftabove new
  setlocal buftype=nofile bufhidden=wipe noswapfile
  call setline(1, readfile(l:file))
  let &l:filetype = l:filetype
  execute 'silent file' fnameescape(l:name)
  setlocal nomodifiable readonly
  diffthis
  " Closing the disk view ends the diff
  autocmd BufWipeout <buffer> diffoff!
  wincmd p
endfunction

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
