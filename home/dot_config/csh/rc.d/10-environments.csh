#!/bin/csh -f

onintr -
if (! $?prompt ) goto end

# Set up the MANPATH environment variable to include local man directories
foreach _man_dir ( /opt/local/share/man "$home/.local/share/man" )
	if ( -d "${_man_dir}" && -r "${_man_dir}" ) then
		if ( $?MANPATH ) then
			setenv MANPATH "${_man_dir}:$MANPATH"
		else
			setenv MANPATH "${_man_dir}:"
		endif
	endif
end
unset _man_dir

if ( $uid == 0 ) then
	setenv LESSHISTFILE -
	setenv VIMINIT 	':set viminfo='
endif

# ripgrep
if ( -r "$home/.config/ripgrep/config" ) then
	setenv RIPGREP_CONFIG_PATH "$home/.config/ripgrep/config"
endif

end:
    onintr
