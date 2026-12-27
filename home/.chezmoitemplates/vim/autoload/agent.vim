" -*- mode: vim; tab-width: 2; indent-tabs-mode: nil -*-
" vi:set filetype=vim tabstop=2 shiftwidth=2 expandtab:

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

""
" Coding agents (Claude Code, Codex, agy) beside the editor.
"
" Inside tmux an agent opens in a new tmux pane next to Vim's pane;
" elsewhere in a Vim :terminal window.  Settings, read on every call so
" ~/.vim_profile or ~/.vim_after may set them:
"   g:agent_position       'right' (default) or 'bottom'
"   g:agent_size           percentage of the screen, default 40
"   g:agent_startup_delay  ms to wait for a newly started agent before a
"                          file reference is typed into it, default 3000

" The session each agent last opened: {'tmux': pane id} or {'buf': bufnr}
let s:sessions = get(s:, 'sessions', {})
" The agent used most recently; agent#Add() and agent#Resume() default to it
let s:last = get(s:, 'last', 'claude')

" Arguments that continue the latest conversation in the current
" directory, or let the user pick one.  agy has no picker: its --resume
" needs a conversation ID (`agy conversations list` shows them).
let s:session_args = {
      \ 'claude': {'continue': '--continue', 'resume': '--resume'},
      \ 'codex': {'continue': 'resume --last', 'resume': 'resume'},
      \ 'agy': {'continue': '--continue', 'resume': '--resume',
      \         'resume_needs_id': 1},
      \ }

function! s:Error(msg) abort
  echohl ErrorMsg | echomsg a:msg | echohl None
endfunction

function! s:Size() abort
  return get(g:, 'agent_size', 40)
endfunction

function! s:InTmux() abort
  return !empty($TMUX) && executable('tmux')
endfunction

function! s:Tmux(args) abort
  let l:out = system(join(map(['tmux'] + a:args, 'shellescape(v:val)')))
  return [v:shell_error, trim(l:out)]
endfunction

" A Vim window at the right or the bottom edge, g:agent_size big.
function! s:SplitCommand(right) abort
  let l:size = (a:right ? &columns : &lines) * s:Size() / 100
  return 'botright ' . (a:right ? 'vertical ' : '') . l:size
endfunction

""
" g:agent_position, or with a:bang the other side.
function! agent#Position(bang) abort
  let l:default = get(g:, 'agent_position', 'right') ==# 'bottom'
        \ ? 'bottom' : 'right'
  return a:bang ? (l:default ==# 'right' ? 'bottom' : 'right') : l:default
endfunction

""
" Completion for :Claude and :Codex: the session word comes first.
function! agent#Complete(arglead, cmdline, cursorpos) abort
  if a:cmdline[: a:cursorpos - 1] =~# '\v^\S+\s+\S*$'
    return filter(['new', 'resume'], 'v:val =~# "^" . a:arglead')
  endif
  return []
endfunction

""
" :Claude / :Codex.  a:args starts with an optional session word:
"   (none)   continue the latest conversation in the current directory,
"            or start a new one when there is none
"   new      start a new conversation
"   resume   pick a conversation from a list
" The rest goes to the agent as typed, so quoting works:
"   :Claude new --model opus
function! agent#Command(name, bang, args) abort
  let l:word = matchstr(a:args, '\v^\s*\zs\S+')
  let l:rest = matchstr(a:args, '\v^\s*\S+\s*\zs.*')
  let l:pos = agent#Position(a:bang)
  if l:word ==# 'new'
    return agent#Open(a:name, l:pos, l:rest)
  elseif l:word ==# 'resume'
    if get(s:session_args[a:name], 'resume_needs_id') && empty(l:rest)
      call s:Error(a:name . ' resume needs a conversation ID; '
            \ . 'list them with: ' . a:name . ' conversations list')
      return 0
    endif
    return agent#Open(a:name, l:pos,
          \ s:Join(s:session_args[a:name].resume, l:rest))
  endif
  return agent#Continue(a:name, l:pos, a:args)
endfunction

function! s:Join(...) abort
  return join(filter(copy(a:000), '!empty(v:val)'))
endfunction

""
" Continue the latest conversation; when there is none the agent exits
" with an error, and a new conversation is started instead.
function! agent#Continue(name, position, args) abort
  let l:exe = shellescape(a:name)
  return s:Start(a:name, a:position,
        \ s:Join(l:exe, s:session_args[a:name].continue, a:args)
        \ . ' || ' . s:Join(l:exe, a:args))
endfunction

""
" Start agent a:name at a:position ('right' or 'bottom') with a:args.
" Returns 1 if the agent was started.
function! agent#Open(name, position, args) abort
  return s:Start(a:name, a:position, s:Join(shellescape(a:name), a:args))
endfunction

" Run shell command a:cmd for agent a:name in a tmux pane or a terminal.
function! s:Start(name, position, cmd) abort
  if !executable(a:name)
    call s:Error(a:name . ': command not found')
    return 0
  endif

  let l:right = a:position !=# 'bottom'
  let l:cmd = a:cmd
  let l:cwd = getcwd()
  let s:last = a:name

  if s:InTmux()
    " Split the pane Vim runs in, even when another pane has the focus
    let [l:err, l:out] = s:Tmux(['split-window', l:right ? '-h' : '-v',
          \ '-l', s:Size() . '%', '-c', l:cwd, '-P', '-F', '#{pane_id}']
          \ + (empty($TMUX_PANE) ? [] : ['-t', $TMUX_PANE])
          \ + [l:cmd] + s:TmuxPaneSetup(a:name))
    if l:err
      call s:Error('tmux: ' . l:out)
      return 0
    endif
    let s:sessions[a:name] = {'tmux': l:out}
    return 1
  endif

  if !has('terminal')
    call s:Error('This Vim has no :terminal support')
    return 0
  endif

  execute s:SplitCommand(l:right) . 'new'
  let l:buf = term_start([&shell, &shellcmdflag, l:cmd],
        \ {'curwin': 1, 'cwd': l:cwd, 'term_finish': 'close',
        \  'term_name': a:name})
  " The global terminal mappings turn <Esc> into Normal mode and <C-c>
  " into <Esc>; the agent needs both keys (<Esc> interrupts it).  Leave
  " Terminal mode with <C-\><C-n>, change window with <C-w>.
  tnoremap <buffer> <Esc> <Esc>
  tnoremap <buffer> <C-c> <C-c>
  let s:sessions[a:name] = {'buf': l:buf}
  return 1
endfunction

" tmux commands that run right after split-window, on the new pane (a
" command sequence targets the pane it created).  They name the pane in
" the pane borders of its window (the agent may replace the title with
" its own), and keep the pane open when the agent exits with an error so
" the message stays readable: with failed-key (tmux 3.8) any key then
" closes it, with failed (3.3) prefix x does.  Set in the same sequence,
" because an agent that fails at once would otherwise be gone first.
function! s:TmuxPaneSetup(name) abort
  if !exists('s:tmux_version')
    let s:tmux_version = str2float(matchstr(
          \ s:Tmux(['display-message', '-p', '#{version}'])[1], '\d\+\.\d\+'))
  endif
  let l:cmds = [';', 'select-pane', '-T', a:name]
  if s:tmux_version >= 2.3
    let l:cmds += [';', 'set-option', '-w', 'pane-border-status', 'top']
  endif
  if s:tmux_version >= 3.8
    let l:cmds += [';', 'set-option', '-p', 'remain-on-exit', 'failed-key']
  elseif s:tmux_version >= 3.3
    let l:cmds += [';', 'set-option', '-p', 'remain-on-exit', 'failed']
  endif
  return l:cmds
endfunction

" Is the session agent a:name last opened still running?
function! s:Alive(name) abort
  let l:s = get(s:sessions, a:name, {})
  if has_key(l:s, 'tmux')
    " A pane kept open after its agent failed exists but is dead
    let [l:err, l:dead] = s:InTmux()
          \ ? s:Tmux(['display-message', '-p', '-t', l:s.tmux, '#{pane_dead}'])
          \ : [1, '']
    return !l:err && l:dead !=# '1'
  elseif has_key(l:s, 'buf')
    return bufexists(l:s.buf) && term_getstatus(l:s.buf) =~# 'running'
  endif
  return 0
endfunction

" Type a:text into the agent's input (without <CR>) and focus it.
function! s:Send(name, text) abort
  if !s:Alive(a:name)
    call s:Error(a:name . ': session has exited')
    return
  endif
  let l:s = s:sessions[a:name]
  if has_key(l:s, 'tmux')
    call s:Tmux(['send-keys', '-t', l:s.tmux, '-l', '--', a:text])
    call s:Tmux(['select-pane', '-t', l:s.tmux])
    return
  endif

  " Show the terminal again if its window was closed
  let l:win = bufwinid(l:s.buf)
  if l:win == -1
    execute s:SplitCommand(agent#Position(0) ==# 'right')
          \ . 'sbuffer ' . l:s.buf
  else
    call win_gotoid(l:win)
  endif
  call term_sendkeys(l:s.buf, a:text)
  if term_getstatus(l:s.buf) =~# 'normal'
    call feedkeys('i', 'n')
  endif
endfunction

""
" Send @file, or @file#L10-20 for a range, to agent a:name (the last one
" used when empty), starting it first if it is not running.
function! agent#Add(name, range, line1, line2) abort
  let l:name = empty(a:name) ? s:last : a:name
  let s:last = l:name
  let l:file = expand('%:p')
  if empty(l:file) || !empty(&buftype)
    call s:Error('No file in the current buffer')
    return
  endif
  let l:ref = '@' . fnamemodify(l:file, ':.')
  if a:range > 0
    let l:ref .= '#L' . a:line1 . (a:line1 == a:line2 ? '' : '-' . a:line2)
  endif
  let l:ref .= ' '

  if s:Alive(l:name)
    call s:Send(l:name, l:ref)
  elseif agent#Continue(l:name, agent#Position(0), '')
    call timer_start(get(g:, 'agent_startup_delay', 3000),
          \ {-> s:Send(l:name, l:ref)})
  endif
endfunction

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
