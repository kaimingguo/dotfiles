" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

command! Bclose call buffer#Close()

" Diff the buffer against the file on disk (merge with do/dp, then :w!)
command! DiffDisk call diskchange#Diff()

""
" Agent CLIs (see autoload/agentcli.vim).
" :Claude [args] opens at g:agentcli_position; :Claude! at the other side.
" Arguments are passed to the shell as typed.
command! -bang -nargs=* Claude
      \ call agentcli#Open('claude', agentcli#Position(<bang>0), <q-args>)
command! -bang -nargs=* Codex
      \ call agentcli#Open('codex', agentcli#Position(<bang>0), <q-args>)
command! -bang -nargs=* Agy
      \ call agentcli#Open('agy', agentcli#Position(<bang>0), <q-args>)

" Add the file (or the given line range) to the session, starting one if
" needed. :AiAdd uses the most recently used CLI.
command! -range=0 ClaudeAdd
      \ call agentcli#Add('claude', <range>, <line1>, <line2>)
command! -range=0 CodexAdd
      \ call agentcli#Add('codex', <range>, <line1>, <line2>)
command! -range=0 AiAdd
      \ call agentcli#Add('', <range>, <line1>, <line2>)

" Resume the most recent conversation; with ! pick one from a list.
" :AiResume uses the most recently used CLI.
command! -bang ClaudeResume call agentcli#Resume('claude', <bang>0)
command! -bang CodexResume call agentcli#Resume('codex', <bang>0)
command! -bang AiResume call agentcli#Resume('', <bang>0)
