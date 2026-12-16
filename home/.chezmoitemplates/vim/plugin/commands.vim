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

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption