# -*- mode: csh; tab-width: 8; indent-tabs-mode: t -*- ;; Emacs
# vi: set filetype=csh tabstop=8 shiftwidth=8 noexpandtab :: Vi/ViM

# fh [QUERY]: pick a history entry with fzf (newest first, no duplicates) and
# append it to the history list, so Up recalls it for editing or running.
# Sourced by the 'fh' alias and the Ctrl-R binding (rc.d/51-fzf.csh).

set _fzf_sel = "`history -h | fzf-select history $_fzf_query:q`"
if ( "$_fzf_sel" != "" ) then
	set _fzf_tmp = "`mktemp`"
	printf '%s\n' "$_fzf_sel" > "$_fzf_tmp"
	history -L "$_fzf_tmp"
	rm -f "$_fzf_tmp"
	echo "$_fzf_sel"
	unset _fzf_tmp
endif
unset _fzf_sel _fzf_query
