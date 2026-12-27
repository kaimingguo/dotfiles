" -*- mode: vim; tab-width: 2; indent-tabs-mode: nil -*-
" vi:set filetype=vim tabstop=2 shiftwidth=2 expandtab:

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

    " Pick up files changed outside Vim, for example by an agent CLI in
    " another tmux pane or a :terminal window.  'autoread' reloads an
    " unmodified buffer, but only when Vim checks: on getting the focus
    " back (FocusGained, which needs tmux's focus-events), on entering a
    " window or buffer, and when idle.  Not in the command-line window,
    " where :checktime is not allowed.
    autocmd FocusGained,BufEnter,WinEnter,CursorHold *
          \ if getcmdwintype() ==# '' | checktime | endif
    autocmd FileChangedShellPost *
          \ echomsg 'Reloaded ' . expand('<afile>:~:.') . ': changed on disk'
  augroup END
endif

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption