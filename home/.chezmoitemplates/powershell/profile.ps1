#Requires -Version 5.1

# PowerShell profile, shared by PowerShell 7 and Windows PowerShell 5.1.
# Keep it ASCII: Windows PowerShell reads a file without a BOM as ANSI.

if (-not (Test-Path variable:global:IsWindows)) {
    $global:IsLinux   = $false
    $global:IsMacOS   = $false
    $global:IsWindows = $true
}

# PowerShell autoloads PowerShellGet and PackageManagement when their commands are first used.

if ($IsWindows) {
    [Console]::OutputEncoding = [Console]::InputEncoding =
        $OutputEncoding = [System.Text.UTF8Encoding]::new()

    [System.Globalization.CultureInfo]::CurrentCulture = 'en-US'

    # Chocolatey profile (tab completion + refreshenv), only if installed.
    if ($chocoProfile = Resolve-Path "$env:ChocolateyInstall\helpers\ChocolateyProfile.psm1" -ErrorAction Ignore) {
        Import-Module $chocoProfile
        if (Get-Command Update-SessionEnvironment -ErrorAction Ignore) {
            Update-SessionEnvironment
        }
    }
    $env:ChocolateyNoProfile = 'yes'
}
elseif (-not $env:LANG) {
    $env:LANG = 'en_US.UTF-8'
}

$PSDefaultParameterValues["Get-Help:Full"] = $true
$env:PAGER = 'less'

# Turn on these options for less:
#    -Q,--QUIET             # No bells.
#    -r,--raw-control-chars # Show ANSI colors.
#    -X,--no-init           # No term init, does not use alt screen.
#    -F,--quit-if-one-screen
#    -K,--quit-on-intr      # Quit on CTRL-C immediately.
#    --mouse                # Scroll with mouse wheel.
$env:LESS = '-Q$-r$-X$-F$-K'

New-Module MyProfile -Script {

    $sep = [System.IO.Path]::PathSeparator

    if ($env:EDITOR) {
        # already set, nothing to do
    }
    elseif ($IsWindows) {
        $candidates = @(
            { (Resolve-Path ~/AppData/Roaming/Programs/vim/vim.exe -ErrorAction Ignore).Path },
            { (Resolve-Path ~/AppData/Local/Programs/Vim/vim.exe -ErrorAction Ignore).Path },
            { (Resolve-Path /tools/vim/vim*/vim.exe -ErrorAction Ignore).Path },
            { (Resolve-Path "$env:ProgramFiles/Vim/vim*/vim.exe" -ErrorAction Ignore).Path }
        )
        foreach ($candidate in $candidates) {
            if ($vim = &$candidate) { break }
        }

        if ($vim) {
            Set-Alias -Name vim -Value $vim -Scope Global
            $env:EDITOR = Convert-Path $vim
        }
    }
    else {
        $env:EDITOR = 'vim'
    }

    $paths = $env:Path -split $sep

    if ($IsWindows) {
        if ((Get-Item ~/Documents -ErrorAction Ignore).Target -match 'OneDrive') {
            $global:profile = $profile -replace 'OneDrive\\', ''
        }

        # Strip Strawberry Perl MinGW and MSYS2 from PATH
        $paths = $paths | Where-Object {
            ($_ -notmatch '\bStrawberry\\c\\bin$') -and ($_ -notmatch '\\msys64\\')
        }

        # npm global bin wrappers
        if ($npm = (Get-Item ~/AppData/Roaming/npm -ErrorAction Ignore).FullName) {
            if ($paths -notcontains $npm) {
                $paths = @($paths; $npm) | Where-Object { $_ }
            }
        }

        # Alias the MSYS2 environments if MSYS2 is installed
        if ($IsWindows) {
            $devDrive = $env:DevDrive -replace '\\$', ''
            if (-not $devDrive) {
                $devDrive = $env:SystemDrive -replace '\\$', ''
            }

            if (Test-Path -Path ($devDrive + "\msys64")) {
                function global:msys2 {
                    $env:MSYSTEM = "MSYS"
                    & "$devDrive/msys64/usr/bin/bash" -l $(if ($args) { '-c', "$args" })
                    Remove-Item -Path Env:\MSYSTEM
                }
                function global:clang64 {
                    $env:MSYSTEM = "CLANG64"
                    & "$devDrive/msys64/usr/bin/bash" -l $(if ($args) { '-c', "$args" })
                    Remove-Item -Path Env:\MSYSTEM
                }
                function global:ucrt64 {
                    $env:MSYSTEM = "UCRT64"
                    & "$devDrive/msys64/usr/bin/bash" -l $(if ($args) { '-c', "$args" })
                    Remove-Item -Path Env:\MSYSTEM
                }
                function global:mingw64 {
                    $env:MSYSTEM = "MINGW64"
                    & "$devDrive/msys64/usr/bin/bash" -l $(if ($args) { '-c', "$args" })
                    Remove-Item -Path Env:\MSYSTEM
                }
                function global:mingw32 {
                    $env:MSYSTEM = "MINGW32"
                    & "$devDrive/msys64/usr/bin/bash" -l $(if ($args) { '-c', "$args" })
                    Remove-Item -Path Env:\MSYSTEM
                }
            }
        }

        function Set-AliasMap {
            $input | % { $_.GetEnumerator() | % {
                $path = $_.Value
                if ($parent = Split-Path -Parent $path) {
                    if ($parent = Resolve-Path $parent -ErrorAction Ignore) {
                        $path = Join-Path $parent (Split-Path -Leaf $path)
                    }
                    else {
                        return
                    }
                }
                if ($cmd = Get-Command $path -ErrorAction Ignore) {
                    $alias = $_.Key
                    while (Test-Path "alias:\$alias") {
                        Remove-Item -Force "alias:\$alias"
                    }
                    $type = $cmd.CommandType
                    $cmd = if ($type -cmatch '^(Application|ExternalScript)$') {
                        $cmd.Source
                    }
                    elseif ($type -cmatch '^(Cmdlet|Function)$') {
                        $cmd.Name
                    }
                    else {
                        throw "Cannot alias command of type '$type'."
                    }
                    Set-Alias $alias -Value $cmd -Scope Global
                }
            }}
        }

        if ($IsWindows) {
            @{
                patch = '/prog*s/git/usr/bin/patch'
                ssh   = '/prog*s/OpenSSH/ssh.exe'
            } | Set-AliasMap
        }

        $extra = @{
            Prepend = '~/.local/bin'
            Append  = '~/AppData/Roaming/Python/Python*/Scripts',
                      '/prog*s/VcXsrv'
        }

        foreach ($section in $extra.Keys) {
            foreach ($pattern in $extra[$section]) {
                $resolved = Resolve-Path $pattern -ErrorAction Ignore
                if (-not $resolved) { continue }

                foreach ($p in $resolved.Path) {
                    if ($paths -contains $p) { continue }
                    $paths = if ($section -eq 'Prepend') {
                        @($p; $paths)
                    } else {
                        @($paths; $p)
                    }
                }
            }
        }

        $env:Path = ($paths | Where-Object { $_ }) -join $sep
    }
} | Import-Module

if (-not (Get-Module PSReadLine)) {
    Import-Module PSReadLine
}

Set-PSReadLineOption -EditMode Vi
Set-PSReadLineOption -HistorySearchCursorMovesToEnd
Set-PSReadLineOption -BellStyle None
Set-PSReadLineOption -ViModeIndicator Cursor

if ($private:src = `
    Resolve-Path (Join-Path (Split-Path $PROFILE -Parent) 'private-profile.ps1') `
        -ErrorAction Ignore) {
    $global:PrivateProfile = $src.Path
    try {
        . $global:PrivateProfile
    }
    catch {
        Write-Warning "private-profile.ps1 failed to load: $_"
    }
}

# The prompt is only replaced in PowerShell 7; Windows PowerShell 5.1 keeps
# its own.
if ($PSVersionTable.PSEdition -eq 'Core' -and
    (Get-Command "starship" -Type Application -ErrorAction SilentlyContinue)) {
    Invoke-Expression (&starship init powershell --print-full-init | Out-String)
}
