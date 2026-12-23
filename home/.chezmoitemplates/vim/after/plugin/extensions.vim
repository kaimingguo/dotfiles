" -*- mode: vim; tabstop: 2; indent-tabs-mode: nil; -*-
" vi: set filetype=vim tabstop=2 shiftwidth=2 expandtab:

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

let s:packs = {}
for s:kind in ['opt', 'start']
  for s:dir in globpath(&packpath, 'pack/*/' . s:kind . '/*', 1, 1)
    let s:packs[fnamemodify(s:dir, ':t')] = s:kind
  endfor
endfor
unlet! s:kind s:dir

function! s:HasPack(name) abort
  return get(s:packs, a:name, '') ==# 'start'
endfunction

function! s:HasAnyPack(name) abort
  return has_key(s:packs, a:name)
endfunction

let g:lightline = {
      \ 'colorscheme': 'default',
      \ 'active': {
      \   'left': [
      \      ['mode', 'paste'],
      \      ['gitbranch', 'readonly', 'filename', 'modified'],
      \      ['lsp_progress'],
      \   ],
      \   'right': [
      \      ['lineinfo'],
      \      ['percent'],
      \      ['fileformat', 'fileencoding', 'filetype']
      \   ]
      \ },
      \ 'tabline': {
      \   'left': [ ['buffers'] ],
      \   'right': []
      \ },
      \ 'component_function': {
      \   'gitbranch': 'LightlineGitBranch',
      \   'filetype': 'LightlineFiletype',
      \   'fileformat': 'LightlineFileformat',
      \   'lsp_progress': 'LightlineLspProgress'
      \ },
      \ 'component_expand': {
      \   'buffers': 'lightline#bufferline#buffers'
      \ },
      \ 'component_type': {
      \   'buffers': 'tabsel'
      \ }
      \ }

" The tab line lists buffers (no tab pages are used); without
" lightline-bufferline it stays hidden.
if s:HasPack('lightline.vim') && s:HasPack('lightline-bufferline')
  set showtabline=2
endif

if s:HasPack('lightline.vim')
  function! LightlineGitBranch() abort
    return exists('*FugitiveHead') ? FugitiveHead() : ''
  endfunction

  function! LightlineFiletype() abort
    if winwidth(0) < 70 | return '' | endif
    if empty(&filetype) | return 'no ft' | endif
    return exists('*WebDevIconsGetFileTypeSymbol')
          \ ? WebDevIconsGetFileTypeSymbol() . ' ' . &filetype : &filetype
  endfunction

  function! LightlineFileformat() abort
    if winwidth(0) < 70 | return '' | endif
    return exists('*WebDevIconsGetFileTypeSymbol')
          \ ? WebDevIconsGetFileFormatSymbol() : &fileformat
  endfunction

  function! LightlineLspProgress() abort
    if !exists('g:lsp_loaded') | return '' | endif
    let l:progress = lsp#get_progress()
    if empty(l:progress) | return '' | endif
    let l:last = l:progress[-1]
    return l:last['server'] . ': ' . l:last['message']
  endfunction

  if has('autocmd')
    augroup auto_lightline
      autocmd!
      autocmd User lsp_progress_updated call lightline#update()
      autocmd BufWritePost,TextChanged,TextChangedI * call lightline#update()
    augroup END
  endif
endif

" ----------------------------------------------------------------------------
" Language servers: vim-lsp, vim-lsp-settings, asyncomplete
" ----------------------------------------------------------------------------

" Install a server for the current file type with :LspInstallServer
" (vim-lsp-settings); :LspStatus shows what is running.
if s:HasPack('vim-lsp')
  let g:lsp_use_native_client = 1           " Vim's own channel, when supported
  let g:lsp_diagnostics_echo_cursor = 1     " message of the diagnostic under the cursor
  let g:lsp_diagnostics_virtual_text_enabled = 0
  let g:lsp_preview_float = 1
  let g:lsp_documentation_float_docked = 1
  let g:lsp_format_sync_timeout = 1000
  let g:lsp_inlay_hints_enabled = 0
  let g:lsp_semantic_enabled = 0
  let g:lsp_code_actions_use_popup_menu = 1
  let g:lsp_work_done_progress_enabled = 1  " feeds lightline's lsp_progress

  " Buffer-local, and only where a server is attached; elsewhere the keys
  " keep their usual meaning.
  function! s:OnLspBufferEnabled() abort
    setlocal omnifunc=lsp#complete
    setlocal signcolumn=yes
    if exists('+tagfunc') | setlocal tagfunc=lsp#tagfunc | endif
    nmap <buffer> gd <Plug>(lsp-definition)
    nmap <buffer> gr <Plug>(lsp-references)
    nmap <buffer> gi <Plug>(lsp-implementation)
    nmap <buffer> gt <Plug>(lsp-type-definition)
    nmap <buffer> gs <Plug>(lsp-document-symbol-search)
    nmap <buffer> gS <Plug>(lsp-workspace-symbol-search)
    nmap <buffer> K <Plug>(lsp-hover)
    nmap <buffer> [g <Plug>(lsp-previous-diagnostic)
    nmap <buffer> ]g <Plug>(lsp-next-diagnostic)
    nmap <buffer> <leader>rn <Plug>(lsp-rename)
    nmap <buffer> <leader>ca <Plug>(lsp-code-action-float)
    nmap <buffer> <leader>cf <Plug>(lsp-document-format)
    xmap <buffer> <leader>cf <Plug>(lsp-document-range-format)
  endfunction

  augroup lsp_install
    autocmd!
    autocmd User lsp_buffer_enabled call s:OnLspBufferEnabled()
  augroup END
endif

" Completion menu: <Tab>/<S-Tab> move through it, <CR> or <C-y> accepts,
" <C-e> closes it.  Outside the menu the keys do what they normally do.
inoremap <expr> <Tab> pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

if s:HasPack('asyncomplete.vim')
  " Keep the 'completeopt' from init.vim ('popup' for documentation); the
  " menu must not insert or select anything on its own while typing.
  let g:asyncomplete_auto_completeopt = 0
  set completeopt+=noinsert,noselect

  inoremap <expr> <CR> pumvisible() ? asyncomplete#close_popup() : "\<CR>"
  inoremap <expr> <C-y> pumvisible() ? asyncomplete#close_popup() : "\<C-y>"
  inoremap <expr> <C-e> pumvisible() ? asyncomplete#cancel_popup() : "\<C-e>"

  if s:HasPack('asyncomplete-buffer.vim')
    function! s:RegisterBufferSource() abort
      call asyncomplete#register_source(
            \ asyncomplete#sources#buffer#get_source_options({
            \   'name': 'buffer',
            \   'allowlist': ['*'],
            \   'completor': function('asyncomplete#sources#buffer#completor'),
            \   'config': {'max_buffer_size': 5000000},
            \ }))
    endfunction

    augroup asyncomplete_buffer
      autocmd!
      autocmd User asyncomplete_setup call s:RegisterBufferSource()
    augroup END
  endif
endif

" ----------------------------------------------------------------------------
" Packages bundled with Vim ($VIMRUNTIME/pack/dist/opt)
" ----------------------------------------------------------------------------

" gc{motion} / gcc toggle comments: the bundled package (Vim 9.1+), or
" vim-commentary, which works the same, on an older Vim.
if s:HasAnyPack('comment')
  packadd comment
elseif s:HasAnyPack('vim-commentary')
  packadd vim-commentary
endif

" % also jumps between if/else/endif, HTML tags and the like.
if s:HasAnyPack('matchit')
  packadd matchit
endif

" Briefly highlight the text just yanked (g:hlyank_duration, in ms).
if s:HasAnyPack('hlyank')
  packadd hlyank
endif

" ----------------------------------------------------------------------------
" Snippets: vim-vsnip, vim-vsnip-integ, friendly-snippets
" ----------------------------------------------------------------------------

" Snippets appear in the completion menu; accepting one (or an LSP item
" with placeholders) expands it.  <C-f> expands the word before the
" cursor or jumps to the next placeholder, <C-b> to the previous one.
" Elsewhere both keys keep their meaning.  Your own snippets live in
" ~/.vsnip; :VsnipOpen edits the ones for the current file type.
if s:HasPack('vim-vsnip')
  imap <expr> <C-f> vsnip#available(1) ? '<Plug>(vsnip-expand-or-jump)' : '<C-f>'
  smap <expr> <C-f> vsnip#available(1) ? '<Plug>(vsnip-expand-or-jump)' : '<C-f>'
  imap <expr> <C-b> vsnip#jumpable(-1) ? '<Plug>(vsnip-jump-prev)' : '<C-b>'
  smap <expr> <C-b> vsnip#jumpable(-1) ? '<Plug>(vsnip-jump-prev)' : '<C-b>'
endif

" ----------------------------------------------------------------------------
" Git: vim-fugitive, vim-gitgutter
" ----------------------------------------------------------------------------

" All under <leader>g: gitgutter's own <leader>h* keys would clash with
" <leader>h (plugin/mappings.vim), since 'notimeout' is set.
if s:HasPack('vim-fugitive')
  nnoremap <silent> <leader>gs :Git<cr>
  nnoremap <silent> <leader>gd :Gdiffsplit<cr>
  nnoremap <silent> <leader>gb :Git blame<cr>
  nnoremap <silent> <leader>gl :0Gclog<cr>
endif

" gitgutter warns at start-up when git is missing, so it is an opt
" package loaded only where git exists.
if s:HasAnyPack('vim-gitgutter') && executable('git')
  let g:gitgutter_map_keys = 0
  packadd vim-gitgutter

  " A fixed sign column, so the text does not shift as hunks come and go.
  set signcolumn=yes

  " In diff mode ]c / [c keep their usual meaning.
  nmap ]c <Plug>(GitGutterNextHunk)
  nmap [c <Plug>(GitGutterPrevHunk)
  nmap <leader>gp <Plug>(GitGutterPreviewHunk)
  nmap <leader>ga <Plug>(GitGutterStageHunk)
  xmap <leader>ga <Plug>(GitGutterStageHunk)
  nmap <leader>gu <Plug>(GitGutterUndoHunk)
  omap ic <Plug>(GitGutterTextObjectInnerPending)
  omap ac <Plug>(GitGutterTextObjectOuterPending)
  xmap ic <Plug>(GitGutterTextObjectInnerVisual)
  xmap ac <Plug>(GitGutterTextObjectOuterVisual)
endif

" ----------------------------------------------------------------------------
" fzf.vim
" ----------------------------------------------------------------------------

" fzf reads the options shared with the shells ($FZF_DEFAULT_OPTS_FILE)
" and lists files with $FZF_DEFAULT_COMMAND (fd or rg) when the shell set
" them.  The plugins need the fzf binary, so they are opt packages.
if s:HasAnyPack('fzf') && s:HasAnyPack('fzf.vim') && executable('fzf')
  " Buffers only: no ctrl-t (open in a tab page).
  let g:fzf_action = get(g:, 'fzf_action',
        \ {'ctrl-x': 'split', 'ctrl-v': 'vsplit'})
  " :Buffers jumps to a window that already shows the buffer.
  let g:fzf_vim = extend({'buffers_jump': 1}, get(g:, 'fzf_vim', {}))
  packadd fzf
  packadd fzf.vim

  nnoremap <silent> <C-p> :Files<cr>
  nnoremap <silent> <leader>b :Buffers<cr>
  nnoremap <silent> <leader>fg :Rg<cr>
  nnoremap <silent> <leader>fl :BLines<cr>
  nnoremap <silent> <leader>fh :History<cr>

  " The current file's symbols (functions, classes, headings, ...) from
  " Universal Ctags, for files without a language server (with one, gs
  " does the same).  fzf.vim's :BTags runs a plain `ctags`, which is
  " BSD ctags on macOS and has another name on FreeBSD (uctags), so the
  " program is looked up here on first use: no start-up cost.
  function! s:UniversalCtags() abort
    if !exists('s:ctags')
      let s:ctags = ''
      for l:name in ['uctags', 'ctags']
        if executable(l:name)
              \ && system(shellescape(l:name) . ' --version') =~# 'Universal Ctags'
          let s:ctags = l:name
          break
        endif
      endfor
    endif
    return s:ctags
  endfunction

  function! s:BufferTags() abort
    let l:ctags = s:UniversalCtags()
    if empty(l:ctags)
      echohl ErrorMsg
      echomsg 'Universal Ctags not found (ctags --version must say so)'
      echohl None
      return
    endif
    " --sort=no keeps the order of the file.  No 2> redirection: Vim may
    " run the command with tcsh, which reads `2>` as an argument plus a
    " redirection of the output.  The tag commands are only used when a
    " spec follows them, so pass the one :BTags uses.
    call fzf#vim#buffer_tags('',
          \ [printf('%s --quiet -f - --sort=no --excmd=number %s',
          \   shellescape(l:ctags), fzf#shellescape(expand('%')))],
          \ fzf#vim#with_preview({'placeholder': '{2}:{3..}'}))
  endfunction

  nnoremap <silent> <leader>ft :call <SID>BufferTags()<cr>
endif

" ----------------------------------------------------------------------------
" Vimwiki
" ----------------------------------------------------------------------------

" Wikis live in ~/vimwiki unless ~/.vim_profile sets g:vimwiki_list, e.g.
"   let g:vimwiki_list = [{'path': '~/notes', 'syntax': 'markdown', 'ext': 'md'}]
" Vimwiki reads its settings while loading, so it is an opt package and
" everything it needs is set before the :packadd below.
if s:HasAnyPack('vimwiki')
  " Its table mappings would take <Tab>/<S-Tab> from the completion menu.
  let g:vimwiki_key_mappings = extend({'table_mappings': 0},
        \ get(g:, 'vimwiki_key_mappings', {}))
  packadd vimwiki

  " Buffers only: drop the global mappings that open a tab page
  " (<leader>wt index, <leader>w<leader>t diary note).
  silent! nunmap <leader>wt
  silent! nunmap <leader>w<leader>t
endif

" ----------------------------------------------------------------------------
" AI assistant
" ----------------------------------------------------------------------------

" copilot.vim and llama.vim are both installed as optional packages and at
" most one is loaded.  The default is llama.vim when llama-server is on the
" PATH and Copilot otherwise.  To choose, set in ~/.vim_profile:
"   let g:ai_assistant = 'copilot'
"   let g:ai_assistant = 'llama'     (the server may also be remote, see
"                                     g:llama_config for the endpoint)
"   let g:ai_assistant = 'none'
" Afterwards g:ai_assistant names the one that was actually loaded.
"
" llama.vim is only loaded when its server answers on /health; otherwise a
" warning is shown and no assistant is loaded.  Start the server and restart
" Vim, or skip the check with
"   let g:ai_llama_health_check = 0
"
" <Tab> is left to the completion menu (LSP).  Suggestions are accepted with
"   <C-l>  the whole suggestion
"   <C-j>  the current line
let g:ai_assistant = get(g:, 'ai_assistant',
      \ executable('llama-server') ? 'llama' : 'copilot')

function! s:CopilotNode() abort
  let l:node = get(g:, 'copilot_node_command', 'node')
  return type(l:node) == type([]) ? get(l:node, 0, '') : l:node
endfunction

" llama.vim needs Vim 9.1; fall back to Copilot when it cannot be used
if g:ai_assistant ==# 'llama'
      \ && !(v:version >= 901 && s:HasAnyPack('llama.vim'))
  let g:ai_assistant = 'copilot'
endif

" copilot.vim needs Vim 9.0.0185 and Node.js
if g:ai_assistant ==# 'copilot'
      \ && !(has('patch-9.0.0185') && executable(s:CopilotNode())
      \      && s:HasAnyPack('copilot.vim'))
  let g:ai_assistant = 'none'
endif

" Ask the server that llama.vim would talk to for its health.  Any HTTP
" answer counts: llama-server replies 503 while it is still loading a model.
function! s:LlamaServerRunning() abort
  if !get(g:, 'ai_llama_health_check', 1) | return 1 | endif
  if !executable('curl') | return 0 | endif
  let l:endpoint = get(get(g:, 'llama_config', {}), 'endpoint_fim',
        \ 'http://127.0.0.1:8012/infill')
  let l:url = substitute(l:endpoint, '\v^(\a+://[^/]+).*$', '\1', '') . '/health'
  try
    call system('curl --silent --connect-timeout 1 --max-time 2 '
          \ . shellescape(l:url))
    return v:shell_error == 0
  catch
    return 0
  endtry
endfunction

" Do not fall back to Copilot here: a local server that is merely stopped
" must not silently send the buffer to a remote service instead.
if g:ai_assistant ==# 'llama' && !s:LlamaServerRunning()
  echohl WarningMsg
  echomsg 'llama.vim not loaded: llama-server is not answering'
  echohl None
  let g:ai_assistant = 'none'
endif

" The settings must exist before :packadd sources the plugin.
if g:ai_assistant ==# 'llama'
  " Settings from ~/.vim_profile win.  Cycling (off unless n_cmpl > 1) loses
  " its default keys: <C-l> is taken and <C-h> is backspace.
  let g:llama_config = extend({
        \ 'keymap_fim_accept_full': '<C-l>',
        \ 'keymap_fim_accept_line': '<C-j>',
        \ 'keymap_fim_next': '',
        \ 'keymap_fim_prev': '',
        \ }, get(g:, 'llama_config', {}))
  packadd llama.vim
elseif g:ai_assistant ==# 'copilot'
  let g:copilot_no_tab_map = v:true
  imap <silent><script><expr> <C-l> copilot#Accept("")
  imap <C-j> <Plug>(copilot-accept-line)
  packadd copilot.vim
else
  let g:ai_assistant = 'none'
endif

delfunction s:CopilotNode
delfunction s:LlamaServerRunning

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption
