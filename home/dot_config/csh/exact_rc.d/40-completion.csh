#!/bin/csh -f
# -*- mode: csh; tab-width: 8; indent-tabs-mode: t -*- ;; Emacs
# vi: set filetype=csh tabstop=8 shiftwidth=8 noexpandtab :: Vi/ViM

onintr -
if (! $?prompt ) goto end
if (! $?tcsh ) goto end

uncomplete *

# Host names for ssh & co., from ~/.ssh/config (Host entries without
# wildcards or negation) and known_hosts (hashed entries are skipped).
# NB: no '!' in this file -- csh history-expands it even inside quotes
# ("\041" is awk for '!').
if (! $?hosts ) then
	set hosts = ()
	foreach _host ( "$home/.hosts" "$home/.rhosts" "$home/.ssh/known_hosts" )
		if ( -r "${_host}" ) then
			set hosts = ( $hosts `awk -F'[ ,:]' '/^[0-9a-zA-Z]/{print $1}' "${_host}"` )
		endif
	end
	if ( -r "$home/.ssh/config" ) then
		set hosts = ( $hosts `awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) { if ($i ~ /[*?]/ || substr($i, 1, 1) == "\041") continue; print $i } }' "$home/.ssh/config"` )
	endif
	unset _host
	set hosts = ( `echo $hosts | tr ' ' '\012' | sort -u` )
endif

# The command names are glob patterns matched by complete itself
# ({cd,pushd} matches cd and pushd); the completion rules are quoted.
complete {cd,pushd}		'p/1/d/'
complete {rmdir,rd}		'p/*/d/'
complete cc			'p/*/f:*.[cao]/'
complete alias			'p/1/a/'
complete unalias		'n/*/a/'
complete man			'p/*/c/'
complete {which,where,sudo,nohup,time,exec}	'p/1/c/'
complete set			'p/1/s/'
complete unset			'n/*/s/'
complete {setenv,printenv}	'p/1/e/'
complete unsetenv		'n/*/e/'
complete kill			'c/-/S/' 'n/*/`ps -o pid= -U $USER`/'
complete {ssh,sftp,mosh,ping,telnet,ssh-copy-id}	'c/*@/$hosts/' 'p/1/$hosts/'
complete {scp,rsync}		'c/*@/$hosts/:/' 'n/*/f/'

end:
	onintr
