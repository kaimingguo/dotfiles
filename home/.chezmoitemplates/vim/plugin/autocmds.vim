" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

if has('autocmd')
  augroup auto_custom_settings
    " Clear the auto command group so we don't define it multiple time idea
    " from: http://learnvimscriptthehardway.stevelosh.com/chapters/14.html
    autocmd!

    " When editing a file, always jump to the last current position
    " this must be after the uncompress command
    autocmd BufReadPost * if expand('%:p') !~# '\m/\.git/' && line("'\"") > 1 && line("'\"") <= line("$") |
          \ execute "normal! g'\"" | endif

    " Leave paste mode when leaving insert mode
    autocmd InsertLeave * set nopaste
  augroup END

  " Files changed outside Vim (see autoload/diskchange.vim): reload unmodified
  " buffers; for modified ones warn, and make :w show a diff to merge.
  augroup auto_disk_change
    autocmd!
    autocmd FocusGained,BufEnter,CursorHold,CursorHoldI * call diskchange#Check()
    autocmd FileChangedShell * call diskchange#OnChange()
    autocmd BufWritePre * call diskchange#BeforeWrite()
    " Reloading (:e!) resolves the conflict in favour of the disk version
    autocmd BufReadPost * unlet! b:diskchange_conflict
  augroup END
endif

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
