" -*- mode: vim; tab-width = 2; indent-tabs-mode: nil; -*- ;; Emacs
" vi: set ft=vim ts=2 sts=2 sw=2 et: ;; Vi/ViM

" vint: -ProhibitAbbreviationOption
let s:save_cpo = &cpo
set cpo&vim
" vint: +ProhibitAbbreviationOption

" Keyboard shortcuts
nnoremap ; :
vnoremap ; :

""
" Multiple line increase/Decrease indent in visual mode
vnoremap < <gv
vnoremap > >gv

""
" Ctrl+c as Esc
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
" Select entire buffer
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
nnoremap [t :tabprevious<cr>
nnoremap ]t :tabnext<cr>
nnoremap [T :tabfirst<cr>
nnoremap ]T :tablast<cr>

nnoremap <leader>e :edit<space>
nnoremap <leader>E :tabedit<space>
noremap <leader>t :edit <C-r>=expand('%:p:h') . '/'<cr>
noremap <leader><S-t> :tabedit <C-r>=expand('%:p:h') . '/'<cr>

""
" Switch the buffer's indent width. (Not <leader>t2 etc.: with 'notimeout'
" any mapping that extends <leader>t would make <leader>t wait forever.)
nnoremap <silent> <leader>i2 :setlocal shiftwidth=2 softtabstop=-1<cr>
nnoremap <silent> <leader>i4 :setlocal shiftwidth=4 softtabstop=-1<cr>
nnoremap <silent> <leader>i8 :setlocal shiftwidth=8 softtabstop=-1<cr>

""
" Open Claude Code / Codex: lowercase = g:agentcli_position (right by default),
" uppercase = the other side (bottom by default)
nnoremap <silent> <leader>ac :Claude<cr>
nnoremap <silent> <leader>aC :Claude!<cr>
nnoremap <silent> <leader>ax :Codex<cr>
nnoremap <silent> <leader>aX :Codex!<cr>

""
" Add the current file (normal) or the selected lines (visual) to the most
" recently used AI session, starting one if needed
nnoremap <silent> <leader>aa :AiAdd<cr>
xnoremap <silent> <leader>aa :AiAdd<cr>

""
" Resume the most recently used AI tool's last conversation / pick from a list
nnoremap <silent> <leader>ar :AiResume<cr>
nnoremap <silent> <leader>aR :AiResume!<cr>

noremap <silent> <leader>x :Bclose<cr>
noremap <silent> <leader><S-x> :tabclose<cr>

""
" fzf.vim pickers (<leader>f...). In the list: Ctrl-T/X/V open in a
" tab/split/vsplit, Ctrl-/ toggles the preview.
nnoremap <silent> <leader>ff :Files<cr>
nnoremap <silent> <leader>fg :GFiles?<cr>
nnoremap <silent> <leader>fb :Buffers<cr>
nnoremap <silent> <leader>fr :Rg<cr>
nnoremap <silent> <leader>fw :Rg <C-r>=expand('<cword>')<cr><cr>
nnoremap <silent> <leader>fl :BLines<cr>
nnoremap <silent> <leader>fL :Lines<cr>
nnoremap <silent> <leader>fh :History<cr>
nnoremap <silent> <leader>f: :History:<cr>
nnoremap <silent> <leader>f/ :History/<cr>
nnoremap <silent> <leader>fc :Commands<cr>
nnoremap <silent> <leader>fm :Marks<cr>
nnoremap <silent> <leader>fH :Helptags<cr>
nmap <leader>f<tab> <plug>(fzf-maps-n)
xmap <leader>f<tab> <plug>(fzf-maps-x)

""
" Insert-mode completion with fzf: file paths and whole lines
imap <C-x><C-f> <plug>(fzf-complete-path)
imap <C-x><C-l> <plug>(fzf-complete-line)

""
" Walk the completion menu with <Tab>/<S-Tab> and <C-j>/<C-k>
if !has('vsvim')
  inoremap <silent><expr> <Tab> pumvisible() ? "\<C-n>" : "\<Tab>"
  inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<C-h>"
  inoremap <expr> <C-j> ("\<C-n>")
  inoremap <expr> <C-k> ("\<C-p>")
endif

""
" Copilot: accept the suggestion (g:copilot_no_tab_map is set in
" plugin/extensions.vim)
imap <silent><script><expr> <C-l> copilot#Accept("\<C-l>")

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
