#!/bin/csh -f
# -*- mode: csh; tab-width: 8; indent-tabs-mode: t -*- ;; Emacs
# vi: set filetype=csh tabstop=8 shiftwidth=8 noexpandtab :: Vi/ViM

# Runs for every csh, including non-interactive ones (scripts, `ssh host cmd`),
# so avoid forking here where possible.
#
# Paths are matched as whole words (" $path " vs " DIR "), so /usr/bin does
# not count as already present just because /usr/bin/foo is.

if ( $?ANDROID_HOME ) then
	if ( $?ANDROID_NDK ) then
		if ( -d "$ANDROID_NDK" && " $path " !~ *" $ANDROID_NDK "* ) then
			set path = ( $path:q $ANDROID_NDK )
		endif
	endif

	foreach _bin ( cmdline-tools/latest/bin platform-tools tools tools/bin )
		if ( -d "$ANDROID_HOME/${_bin}" && " $path " !~ *" $ANDROID_HOME/${_bin} "* ) then
			set path = ( $path:q "$ANDROID_HOME/${_bin}" )
		endif
	end
	unset _bin
endif

if ( $?DOTNET_ROOT ) then
	if ( -d "$DOTNET_ROOT" && " $path " !~ *" $DOTNET_ROOT "* ) then
		set path = ( "$DOTNET_ROOT" $path:q )
	endif
endif

if ( $?FLUTTER_HOME ) then
	if ( -d "$FLUTTER_HOME/bin" && " $path " !~ *" $FLUTTER_HOME/bin "* ) then
		set path = ( "$FLUTTER_HOME/bin" $path:q )
	endif
endif

if ( $?JAVA_HOME ) then
	if ( -d "$JAVA_HOME/bin" && " $path " !~ *" $JAVA_HOME/bin "* ) then
		set path = ( "$JAVA_HOME/bin" $path:q )
	endif
endif

foreach _tool_bin ( "$home/.jbang/bin" "$home/.yarn/bin" "$home/.pub-cache/bin" )
	if ( -d "${_tool_bin}" && " $path " !~ *" ${_tool_bin} "* ) then
		set path = ( "${_tool_bin}" $path:q )
	endif
end
unset _tool_bin

# Go: GOPATH is exported, so child shells skip the `go env` fork.
if ( ! $?GOPATH && -X go ) then
	setenv GOPATH "`go env GOPATH`"
endif
if ( $?GOPATH ) then
	if ( -d "$GOPATH/bin" && " $path " !~ *" $GOPATH/bin "* ) then
		set path = ( "$GOPATH/bin" $path:q )
	endif
endif

# Python user scripts (pip install --user): PYTHONUSERBASE is exported (and
# honoured by python itself), so child shells skip the python start-up.
if ( ! $?PYTHONUSERBASE ) then
	if ( -X python3 ) then
		setenv PYTHONUSERBASE "`python3 -m site --user-base`"
	else if ( -X python ) then
		setenv PYTHONUSERBASE "`python -m site --user-base`"
	endif
endif
if ( $?PYTHONUSERBASE ) then
	if ( -d "$PYTHONUSERBASE/bin" && " $path " !~ *" $PYTHONUSERBASE/bin "* ) then
		set path = ( "$PYTHONUSERBASE/bin" $path:q )
	endif
endif

# Rust / Cargo
if ( -e "$home/.cargo/env.tcsh" ) then
	source "$home/.cargo/env.tcsh"
endif

# User private bins last so they take precedence: moved to the front even
# when already present, since ~/.login runs this file a second time.
foreach _user_bin ( "$home/bin" "$home/.local/bin" )
	if ( -d "${_user_bin}" ) then
		set _rest = ()
		foreach _dir ( $path:q )
			if ( "${_dir}" != "${_user_bin}" ) set _rest = ( $_rest:q "${_dir}" )
		end
		set path = ( "${_user_bin}" $_rest:q )
	endif
end
unset _user_bin _rest _dir