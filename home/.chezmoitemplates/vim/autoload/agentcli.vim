" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

" Open an agent CLI (claude, codex, hermes, agy) beside the editor and send it
" references to the current file or a line range.
"
" Inside tmux it opens in a new tmux pane; otherwise in a :terminal window.
"
" Options (set them in ~/.vim_profile):
"   g:agentcli_position       'right' (default) or 'bottom'
"   g:agentcli_size           percentage of the screen (default 40)
"   g:agentcli_startup_delay  ms to wait for a freshly started CLI before
"                             typing a reference into it (default 3000)

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

let s:clis = ['claude', 'codex', 'hermes', 'agy']
let s:positions = ['right', 'bottom']

" Arguments for resuming the last conversation, or picking one from a list
let s:resume_args = {
      \ 'claude': {'last': '--continue', 'pick': '--resume'},
      \ 'codex': {'last': 'resume --last', 'pick': 'resume'},
      \ }

" The session each CLI last opened:
"   {'tmux': pane id, 'cwd': ...}
"   {'buf': bufnr, 'cwd': ...}                 (Vim :terminal)
"   {'buf': bufnr, 'job': job id, 'cwd': ...}  (Neovim :terminal)
let s:sessions = get(s:, 'sessions', {})
" The CLI used most recently; :AiAdd and :AiResume act on it
let s:last_cli = get(s:, 'last_cli', 'claude')

function! s:Error(msg) abort
  echohl ErrorMsg
  echomsg 'agentcli: ' . a:msg
  echohl None
endfunction

function! s:Size() abort
  return get(g:, 'agentcli_size', 40)
endfunction

function! s:InTmux() abort
  return !empty($TMUX) && executable('tmux')
endfunction

function! s:Tmux(args) abort
  let l:out = system(join(map(['tmux'] + a:args, 'shellescape(v:val)')))
  return [v:shell_error, trim(l:out)]
endfunction

" Split a Vim window of g:agentcli_size percent at the edge for position
function! s:SplitCommand(position) abort
  let l:right = a:position is# 'right'
  let l:size = (l:right ? &columns : &lines) * s:Size() / 100
  return 'botright ' . (l:right ? 'vertical ' : '') . l:size
endfunction

" The position from g:agentcli_position, or the other side when bang is set.
" :Claude opens at the default side; :Claude! at the other one.
function! agentcli#Position(bang) abort
  let l:default = get(g:, 'agentcli_position', 'right') is# 'bottom' ? 'bottom' : 'right'
  return a:bang ? (l:default is# 'right' ? 'bottom' : 'right') : l:default
endfunction

function! s:OpenTmux(cmd, position) abort
  " Split the pane Vim runs in, even if another pane has focus
  let [l:err, l:out] = s:Tmux(['split-window',
        \ a:position is# 'right' ? '-h' : '-v',
        \ '-l', s:Size() . '%', '-c', getcwd(), '-P', '-F', '#{pane_id}']
        \ + (empty($TMUX_PANE) ? [] : ['-t', $TMUX_PANE])
        \ + [a:cmd])
  if l:err
    call s:Error('tmux: ' . l:out)
    return {}
  endif
  return {'tmux': l:out}
endfunction

function! s:OpenTerminal(cli, cmd, position) abort
  if !has('nvim') && !has('terminal')
    call s:Error('this Vim has no :terminal support')
    return {}
  endif

  let l:argv = [&shell, &shellcmdflag, a:cmd]
  execute s:SplitCommand(a:position) . 'new'

  if has('nvim')
    let l:job = has('nvim-0.11')
          \ ? jobstart(l:argv, {'term': v:true})
          \ : termopen(l:argv)
    if l:job <= 0
      bwipeout!
      call s:Error('failed to start ' . a:cli)
      return {}
    endif
    startinsert
    return {'buf': bufnr('%'), 'job': l:job}
  endif

  " The placeholder buffer from :new is replaced by the terminal
  setlocal bufhidden=wipe
  let l:buf = term_start(l:argv, {'curwin': 1, 'cwd': getcwd(),
        \ 'term_finish': 'close', 'term_name': a:cli})
  if l:buf == 0
    close
    call s:Error('failed to start ' . a:cli)
    return {}
  endif
  return {'buf': l:buf}
endfunction

" Open an agent CLI beside the editor.
"   cli:      'claude' | 'codex' | 'hermes' | 'agy'
"   position: 'right' | 'bottom'
"   args:     a string passed to the shell as typed (so quoting works:
"             :Claude -p "a b"), or a list of arguments to escape
" Returns 1 if the CLI was started.
function! agentcli#Open(cli, position, args) abort
  if index(s:clis, a:cli) < 0
    call s:Error('unsupported CLI "' . a:cli . '" (expected ' . join(s:clis, ', ') . ')')
    return 0
  endif
  if index(s:positions, a:position) < 0
    call s:Error('unsupported position "' . a:position . '" (expected ' . join(s:positions, ', ') . ')')
    return 0
  endif
  if !executable(a:cli)
    call s:Error(a:cli . ': command not found')
    return 0
  endif

  let l:args = type(a:args) == v:t_list
        \ ? join(map(copy(a:args), 'shellescape(v:val)'))
        \ : a:args
  let l:cmd = shellescape(a:cli) . (empty(l:args) ? '' : ' ' . l:args)
  let s:last_cli = a:cli

  let l:session = s:InTmux()
        \ ? s:OpenTmux(l:cmd, a:position)
        \ : s:OpenTerminal(a:cli, l:cmd, a:position)
  if empty(l:session)
    return 0
  endif
  let l:session.cwd = getcwd()
  let s:sessions[a:cli] = l:session
  return 1
endfunction

" Is the session this CLI last opened still running?
function! s:Alive(cli) abort
  let l:s = get(s:sessions, a:cli, {})
  if has_key(l:s, 'tmux')
    return s:InTmux() && !s:Tmux(['display-message', '-p', '-t', l:s.tmux, ''])[0]
  elseif has_key(l:s, 'job')
    return bufexists(l:s.buf) && jobwait([l:s.job], 0)[0] == -1
  elseif has_key(l:s, 'buf')
    return bufexists(l:s.buf) && term_getstatus(l:s.buf) =~# 'running'
  endif
  return 0
endfunction

" Type text into the CLI's input box (without Enter) and move focus there.
" Returns 1 on success.
function! agentcli#Send(cli, text) abort
  if !s:Alive(a:cli)
    call s:Error(a:cli . ': no running session')
    return 0
  endif
  let l:s = s:sessions[a:cli]
  if has_key(l:s, 'tmux')
    call s:Tmux(['send-keys', '-t', l:s.tmux, '-l', '--', a:text])
    call s:Tmux(['select-window', '-t', l:s.tmux])
    call s:Tmux(['select-pane', '-t', l:s.tmux])
    return 1
  endif

  " Show the terminal again if its window was closed
  let l:win = bufwinid(l:s.buf)
  if l:win == -1
    execute s:SplitCommand(agentcli#Position(0)) . 'sbuffer' l:s.buf
  else
    call win_gotoid(l:win)
  endif

  if has_key(l:s, 'job')
    call chansend(l:s.job, a:text)
    startinsert
  else
    call term_sendkeys(l:s.buf, a:text)
    if term_getstatus(l:s.buf) =~# 'normal'
      call feedkeys('i', 'n')
    endif
  endif
  return 1
endfunction

" Send @file or @file#L10-20 to cli's session (the most recently used CLI when
" cli is empty), starting one and waiting g:agentcli_startup_delay ms if none
" is running.
"   range: <range> from a -range command (0 means the whole file)
function! agentcli#Add(cli, range, line1, line2) abort
  let l:cli = empty(a:cli) ? s:last_cli : a:cli
  let s:last_cli = l:cli
  let l:file = expand('%:p')
  if empty(l:file) || !empty(&buftype)
    call s:Error('no file in the current buffer')
    return
  endif

  let l:running = s:Alive(l:cli)
  if !l:running && !agentcli#Open(l:cli, agentcli#Position(0), '')
    return
  endif

  " Relative to the directory the session was started in
  let l:prefix = substitute(s:sessions[l:cli].cwd, '/\=$', '/', '')
  if stridx(l:file, l:prefix) == 0
    let l:file = strpart(l:file, len(l:prefix))
  endif
  let l:ref = '@' . l:file
  if a:range > 0
    let l:ref .= '#L' . a:line1 . (a:line1 == a:line2 ? '' : '-' . a:line2)
  endif
  let l:ref .= ' '

  if l:running
    call agentcli#Send(l:cli, l:ref)
  else
    call timer_start(get(g:, 'agentcli_startup_delay', 3000),
          \ {-> agentcli#Send(l:cli, l:ref)})
  endif
endfunction

" Resume cli's most recent conversation, or pick one from a list with bang
" (the most recently used CLI when cli is empty).
function! agentcli#Resume(cli, bang) abort
  let l:cli = empty(a:cli) ? s:last_cli : a:cli
  if !has_key(s:resume_args, l:cli)
    call s:Error(l:cli . ': resume is not supported')
    return 0
  endif
  return agentcli#Open(l:cli, agentcli#Position(0),
        \ s:resume_args[l:cli][a:bang ? 'pick' : 'last'])
endfunction

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
