" -*- mode: vim; tab-width: 2; indent-tabs-mode: nil -*-
" vi:set filetype=vim tabstop=2 shiftwidth=2 expandtab:

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

" Keyboard shortcuts
nnoremap ; :
vnoremap ; :

""
" Multiple line increase/decrease indent in visual mode
vnoremap < <gv
vnoremap > >gv

""
" ctrl+c as esc
nnoremap <C-c> <esc>
inoremap <C-c> <esc>
vnoremap <C-c> <esc>
snoremap <C-c> <esc>
xnoremap <C-c> <esc>
cnoremap <C-c> <esc>
onoremap <C-c> <esc>
lnoremap <C-c> <esc>
tnoremap <C-c> <esc>

""
" Yank entire buffer
nnoremap yg :0,$ y<cr>

""
" Select entrie buffer
nnoremap yv ggVG

""
" Copy the current line like other capital commands.
" Hat-tip http://vimbits.com/bits/11
nnoremap Y y$

""
" Smart way to move between window
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
nnoremap <C-h> <C-w>h

""
" Create newlines without entering insert mode
nnoremap go o<esc>k
nnoremap gO O<esc>j

""
" Move visual block
vnoremap <silent> J :m '>+1<cr>gv=gv
vnoremap <silent> K :m '<-2<cr>gv=gv

""
" Inserts the path of the currently edited file into a command
cnoremap <C-p> <C-r>=expand('%:p:h') . '/'<cr>

""
" Clear current search highlight
nnoremap <silent> <leader>/ :nohlsearch<cr>

""
" Set working directory
nnoremap <leader>. :lcd %:p:h<cr>

""
" Split window vertically or horizontally and switch to the new split
nnoremap <silent> <leader>ss :split<bar>:wincmd j <cr>:wincmd =<cr>
nnoremap <silent> <leader>sv :vsplit<bar>:wincmd l <cr>:wincmd =<cr>

""
" Highlight search word under cursor without jumping to next
noremap <leader>h *<C-o>

""
" Swap windows
nnoremap <silent> <leader>sx :wincmd x<cr>

""
" Equal size windows
nnoremap <silent> <leader>s= :wincmd =<cr>

""
" Do not move on *
nnoremap <silent>* :let stay_star_view=winsaveview()<cr>
      \ *:call winrestview(stay_star_view)<cr>

""
" Press esc key to exit terminal mode
tnoremap <esc> <C-\><C-n>

nnoremap [q :cprevious<cr>
nnoremap ]q :cnext<cr>
nnoremap [Q :cfirst<cr>
nnoremap ]Q :clast<cr>
nnoremap [l :lprevious<cr>
nnoremap ]l :lnext<cr>
nnoremap [b :bprevious<cr>
nnoremap ]b :bnext<cr>
nnoremap [B :bfirst<cr>
nnoremap ]B :blast<cr>

nnoremap <leader>e :edit<space>
noremap <leader>t :edit <C-r>=expand('%:p:h') . '/'<cr>

noremap <silent> <leader>x :Bclose<cr>

""
" Coding agents: lowercase continues the latest conversation, uppercase
" starts a new one.  <leader>aa adds the file (normal) or the selected
" lines (visual) to the agent used last, starting it if needed.
nnoremap <silent> <leader>ac :Claude<cr>
nnoremap <silent> <leader>aC :Claude new<cr>
nnoremap <silent> <leader>ax :Codex<cr>
nnoremap <silent> <leader>aX :Codex new<cr>
nnoremap <silent> <leader>ag :Agy<cr>
nnoremap <silent> <leader>aG :Agy new<cr>
nnoremap <silent> <leader>aa :<C-u>call agent#Add('', 0, 0, 0)<cr>
xnoremap <silent> <leader>aa :<C-u>call agent#Add('', 1, line("'<"), line("'>"))<cr>

""
" Switch the buffer's indent width. (Not <leader>t2 etc.: with 'notimeout'
" any mapping that extends <leader>t would make <leader>t wait forever.)
nnoremap <silent> <leader>i2 :setlocal shiftwidth=2 softtabstop=-1<cr>
nnoremap <silent> <leader>i4 :setlocal shiftwidth=4 softtabstop=-1<cr>
nnoremap <silent> <leader>i8 :setlocal shiftwidth=8 softtabstop=-1<cr>

""
" Type 'dts' in insert mode to expand to datastamp.
"
" > dts<space> || dts<esc>
" -- replace to --
" 01/07/2021 17:57:04 CST
"
" Reference: https://vim.fandom.com/wiki/insert_current_date_or_time
let g:dts_format = get(g:, 'dts_format', '%Y/%m/%d %H:%M:%S %Z')
iabbrev dts <C-r>=strftime(g:dts_format)<cr>

" vint: -ProhibitAbbreviationOption
let &cpo = s:save_cpo
unlet s:save_cpo
" vint: +ProhibitAbbreviationOption