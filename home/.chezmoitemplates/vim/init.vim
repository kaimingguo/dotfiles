" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM
scriptencoding utf-8

set encoding=utf-8

" ---------------------------------------------------------------------------
" Compatibility
" ---------------------------------------------------------------------------

" set 'nocompatible' to ward off unexpected things that your distro might
" have made, as well as sanely reset options when re-sourcing .vimrc
if has('vim_starting')
  " set compatiblity to vim only
  if &compatible | set nocompatible | endif
endif

" Load user-specific settings if file exists.
" This runs before ~/.vim/plugin/*.vim, so anything set here (g:rulers,
" g:clangd_args, g:copilot_node_command, g:lsp_format_on_save, ...) is picked
" up by the extension configs below.
if filereadable(expand('$HOME/.vim_profile'))
  execute 'source' fnameescape(expand('$HOME/.vim_profile'))
endif

" Initialize base requirements
let g:mapleader = get(g:, 'mapleader', "\<Space>")
let mapleader = g:mapleader

" ---------------------------------------------------------------------------
" Text Editor
" ---------------------------------------------------------------------------

" Encoding and file formats
set fileencoding=utf-8
set fileencodings=ucs-bom,utf-8,big5,cp936,latin1,cp950
if exists('+termencoding')
  set termencoding=utf-8
endif
set fileformats=unix,dos,mac

" File type detection and syntax
filetype plugin indent on
syntax enable

" Indentation.
" NOTE: 'cindent'/'smartindent' are deliberately NOT set globally -- they are
" C-specific, fight with the filetype indent scripts for python/yaml/vim, and
" 'smartindent' is superseded by them anyway. See after/ftplugin/c.vim.
set autoindent
set expandtab
set shiftwidth=4
set tabstop=8
set softtabstop=-1                    " follow 'shiftwidth'
set shiftround
set smarttab

nnoremap <silent> <leader>t2 :setlocal shiftwidth=2 softtabstop=-1<cr>
nnoremap <silent> <leader>t4 :setlocal shiftwidth=4 softtabstop=-1<cr>
nnoremap <silent> <leader>t8 :setlocal shiftwidth=8 softtabstop=-1<cr>

" Line display and navigation
set number
set norelativenumber
set scrolloff=8
set sidescrolloff=8
set wrap
if has('linebreak')
  set linebreak
  set breakindent
endif

" Color column for code style
if exists('+colorcolumn')
  let g:rulers = get(g:, 'rulers', [])
  silent execute 'set colorcolumn=' . join(g:rulers, ',')
endif

" Search configuration
set incsearch
set ignorecase
set smartcase
set hlsearch
set wrapscan

" Text editing behavior
set nojoinspaces
set backspace=indent,eol,start
set showmatch
set matchtime=2
set listchars=tab:>\ ,nbsp:~,extends:>,precedes:<,trail:.

" auto-formatting
set formatoptions=tcqrn1
if v:version > 703 || v:version == 703 && has('patch541')
  set formatoptions+=j " Delete comment characters when joining commented lines
endif

" ---------------------------------------------------------------------------
" Workbench
" ---------------------------------------------------------------------------

" GUI Settings
if has('gui_running')
  set guioptions=Mc!
  set guitablabel=%M\ %t

  " Cross-platform font configuration (with CJK support)
  if has('mac') || has('macunix')
    silent! set guifont=JetBrains\ Mono:h12,IBM\ Plex\ Mono:h12,PingFang\ TC:h12,Hack:h12
    set transparency=2
    set macmeta
  elseif has('win16') || has('win32')
    silent! set guifont=JetBrains_Mono:h12,IBM_Plex_Mono:h12,Microsoft_JhengHei:h12,Hack:h12
  elseif has('gui_gtk')
    silent! set guifont=JetBrains\ Mono \12,IBM\ Plex\ Mono \12,Noto\ Sans\ CJK\ TC\ 12,Hack\ 12
  elseif has('unix')
    silent! set guifont=Monospace \12,Noto\ Sans\ CJK\ TC\ 12
  endif
endif

" Terminal color support
if &term =~? '256color'
  if !has('gui_running') | set t_Co=256 | endif
  set t_ut=
endif

" True color support
if exists('+termguicolors') && $TERM_PROGRAM !=# 'Apple_Terminal' && $USER !=# 'root'
  let &t_8f = "\<esc>[38;2;%lu;%lu;%lum"
  let &t_8b = "\<esc>[48;2;%lu;%lu;%lum"
  set termguicolors
endif

" Cursor shape per mode (xterm-compatible terminals)
if !has('gui_running') && !has('nvim')
  let &t_SI = "\<esc>[5 q"
  let &t_SR = "\<esc>[4 q"
  let &t_EI = "\<esc>[1 q"
endif

" Buffer and tab behavior
set switchbuf=useopen,usetab,newtab
set showtabline=2
set laststatus=2
set cmdheight=1
set ruler
set noshowmode                        " the statusline already shows it

" Window spliting
set splitright
set splitbelow

" Visual and sound settings
set noerrorbells
set novisualbell
set t_vb=
if exists('+belloff') | set belloff=all | endif

" ---------------------------------------------------------------------------
" Features
" ---------------------------------------------------------------------------

set history=500

" Command line completion
set wildmenu
set wildmode=longest:full,full
if has('patch-8.2.4325') | set wildoptions+=pum | endif
let s:wild_ignore = [
      \ '*/.svn', '*/.git', '*/.hg',
      \ '*.o', '*.obj', '*.exe', '*.dll', '*.so', '*.dylib',
      \ '*.a', '*.lib', '*.d', '*.gch', '*.pch',
      \ '*.pyc', '*.pyo', '*.class', '*.jar',
      \ '*.swp', '*.swo', '*~',
      \ '*.png', '*.jpg', '*.jpeg', '*.gif', '*.bmp', '*.ico',
      \ '*/node_modules', '*/__pycache__',
      \ ]
" NOTE: do not add directory globs like '*/.cache/*' or '*/build/*' here.
" 'wildignore' also filters expand(), so any such pattern silently turns
" expand('$HOME/.cache/vim') and friends into an empty string.  Use a
" file-explorer/fuzzy-finder exclude list for build trees instead.
if exists('g:wild_ignore')
  call extend(s:wild_ignore, g:wild_ignore)
endif
silent execute 'set wildignore+=' . join(uniq(sort(s:wild_ignore)), ',')
unlet s:wild_ignore

" Insert-mode completion.
" 'noinsert'/'noselect' keep asyncomplete from mangling the typed text;
" 'popup' shows the documentation in a floating window instead of a preview
" split.
set completeopt=menuone,noinsert,noselect
if has('patch-8.1.1880')
  set completeopt+=popup
  set completepopup=height:12,width:70,border:off,align:menu
else
  set completeopt+=preview
endif
set pumheight=15
set shortmess+=c                      " no "match 1 of N" spam from completion
set shortmess+=I

" Signs share the number column so the text never shifts when a diagnostic
" appears (see plugin/lsp.vim for the per-buffer part).
if has('patch-8.1.1564')
  set signcolumn=number
else
  set signcolumn=no
endif

" File handling
set autoread
set autowrite
set lazyredraw
set magic
set synmaxcol=500                     " long generated C++ lines kill syntax
if exists('&ttyfast') | set ttyfast | endif

" Backup and swap files
set nobackup
set noswapfile
set nowritebackup

" Cache directory, shared by undofile, the LSP logs and the language server
" installs.  Override from ~/.vim_profile with: let g:vim_cache_dir = '...'
"
" NOTE: string-concatenate the environment variables instead of
" expand('$VAR/...') -- expand() collapses the whole string to "" when $VAR is
" undefined, which silently produced undodir=/undo.
if empty(get(g:, 'vim_cache_dir', ''))
  if exists('*stdpath')
    let g:vim_cache_dir = stdpath('cache')
  elseif !empty($XDG_CACHE_HOME)
    let g:vim_cache_dir = $XDG_CACHE_HOME . '/vim'
  elseif (has('win32') || has('win64')) && !empty($LOCALAPPDATA)
    let g:vim_cache_dir = $LOCALAPPDATA . '/Temp/vim'
  elseif has('win32unix') && !empty($TEMP)
    let g:vim_cache_dir = $TEMP . '/vim'
  elseif !empty($HOME)
    let g:vim_cache_dir = $HOME . '/.cache/vim'
  else
    " Vim derives '~' itself even where $HOME is unset (Windows, some
    " daemons).  Expand '~' on its own: expand() applies 'wildignore', so
    " expanding a full path that does not exist yet can come back empty.
    let g:vim_cache_dir = expand('~') . '/.cache/vim'
  endif
endif
let g:vim_cache_dir = substitute(
      \ fnamemodify(g:vim_cache_dir, ':p'), '[\\/]\+$', '', '')

if has('persistent_undo') && !empty(g:vim_cache_dir)
  let &undodir = g:vim_cache_dir . '/undo'
  if !isdirectory(&undodir)
    silent! call mkdir(&undodir, 'p', 0700)
  endif
  " Only turn undofile on once we actually have somewhere to put the files,
  " otherwise every :write throws E166.
  if isdirectory(&undodir)
    set undofile
  else
    set noundofile
  endif
else
  set noundofile
endif

" Timing
set notimeout
set ttimeout
set ttimeoutlen=100
set updatetime=300

" Buffer management
set hidden
set confirm

" Regular expressions
set regexpengine=0

" Mouse support
set mouse=a
set mousehide

" Clipboard integration
if has('clipboard')
  if has('unnamedplus')
    set clipboard=unnamed,unnamedplus
  else
    set clipboard=unnamed
  endif
endif

" Terminal mouse support
if has('mouse_sgr') | set ttymouse=sgr | endif

" Diff options
" Apple's /usr/bin/vim reports patch-8.1.0360 but is built without the
" internal xdiff library, so these options raise E474 there; probe instead.
if has('patch-8.1.0360')
  try
    set diffopt+=internal,algorithm:patience,indent-heuristic
  catch /^Vim\%((\a\+)\)\=:E474/
  endtry
endif
set diffopt+=iwhite

" Tags: search upward from the file, then the current directory
set tags=./tags;,tags

" Grep configuration
if executable('rg')
  set grepprg=rg\ --no-heading\ --vimgrep\ --hidden\ --smart-case
  set grepformat=%f:%l:%c:%m
elseif executable('ag')
  set grepprg=ag\ --nogroup\ --nocolor\ --vimgrep
  set grepformat=%f:%l:%c:%m
endif

" ---------------------------------------------------------------------------
" Extensions
" ---------------------------------------------------------------------------

" Package configuration lives in plugin/*.vim (runs before pack/*/start) and
" after/plugin/*.vim (runs after).  Nothing that touches a plugin's autoload
" functions -- 'colorscheme' included -- may live in this file, because
" pack/*/start is not on 'runtimepath' yet while the vimrc is sourced.

" Disable the built-in netrw banner; the file explorer plugin takes over
let g:netrw_banner = 0
let g:netrw_liststyle = 3

" ---------------------------------------------------------------------------
" Finalization
" ---------------------------------------------------------------------------

" Load end user-specific settings if file exists
if filereadable(expand('$HOME/.vim_after'))
  execute 'source' fnameescape(expand('$HOME/.vim_after'))
endif
