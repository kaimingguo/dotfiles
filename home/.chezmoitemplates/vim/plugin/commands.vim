" -*- mode: vim; tab-width: 2; indent-tabs-mode: nil -*-
" vi:set filetype=vim tabstop=2 shiftwidth=2 expandtab:

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

command! Bclose call buffer#Close()

" Coding agents in a tmux pane, or a :terminal outside tmux (see
" autoload/agent.vim).
"   :Claude [args]         continue the latest conversation (or a new one)
"   :Claude new [args]     a new conversation
"   :Claude resume [args]  pick a conversation
" They open at g:agent_position; with ! at the other side.
command! -bang -nargs=* -complete=customlist,agent#Complete Claude
      \ call agent#Command('claude', <bang>0, <q-args>)
command! -bang -nargs=* -complete=customlist,agent#Complete Codex
      \ call agent#Command('codex', <bang>0, <q-args>)
" agy (Antigravity): `:Agy resume ID`, as agy has no conversation picker
command! -bang -nargs=* -complete=customlist,agent#Complete Agy
      \ call agent#Command('agy', <bang>0, <q-args>)

" Share the buffer, or a range of it, as a GitHub gist through the gh CLI
" (which keeps its token in the system keyring):
"   :Gist [description]         secret gist of the whole buffer
"   :'<,'>Gist [description]    secret gist of the selected lines
"   :Gist! [description]        the same, but public
" The gist URL is copied to the clipboard (or the unnamed register).
" Open or edit gists with gh itself: :r !gh gist view ID --raw, or
" gh gist edit ID in a shell.
function! s:Gist(line1, line2, public, description) abort
  let l:name = expand('%:t')
  let l:args = ['gh', 'gist', 'create',
        \ '--filename', empty(l:name) ? 'gistfile.txt' : l:name]
  if a:public
    call add(l:args, '--public')
  endif
  if !empty(a:description)
    call extend(l:args, ['--desc', a:description])
  endif
  call add(l:args, '-')

  " The trailing '' ends the last line with a newline.
  let l:out = system(join(map(l:args, 'shellescape(v:val)')),
        \ getline(a:line1, a:line2) + [''])
  let l:url = matchstr(l:out, '\vhttps://[^ \t\r\n]+')
  if v:shell_error || empty(l:url)
    echohl ErrorMsg | echomsg 'gh gist: ' . trim(l:out) | echohl None
    return
  endif
  call setreg(has('clipboard') ? '+' : '"', l:url)
  echomsg (a:public ? 'Public' : 'Secret') . ' gist: ' . l:url
endfunction

if executable('gh')
  command! -bang -range=% -nargs=* Gist
        \ call <SID>Gist(<line1>, <line2>, <bang>0, <q-args>)
endif

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption