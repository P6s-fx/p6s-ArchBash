# p6s terminal preset installer for Windows (PowerShell + CMD).
#
# One line, in PowerShell:
#   irm https://p6s.in/windows/archbash/install.ps1 | iex
#
# One line, in Command Prompt (cmd has no `irm`, so it starts PowerShell for it):
#   powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://p6s.in/windows/archbash/install.ps1 | iex"
#
# Install missing apps without asking: $env:P6S_YES = "1" (or -Yes from a clone)
#
# Skip the banner question:
#   $env:P6S_BANNER = "HELLO"; irm https://p6s.in/windows/archbash/install.ps1 | iex
#   ($env:P6S_BANNER = "none" for no banner)
#
# From a clone:
#   powershell -ExecutionPolicy Bypass -File windows\install.ps1 [-Banner "TEXT"] [-NoBanner] [-SkipApps] [-Yes]
#
# Remove it again:
#   irm https://p6s.in/windows/archbash/uninstall.ps1 | iex
#
# Safe to run again. Keep this file pure ASCII (Windows PowerShell 5.1 reads it as ANSI).
param(
    [string]$Banner,
    [switch]$NoBanner,
    [switch]$SkipApps,
    [switch]$Yes
)

# Everything lives in a function so `irm | iex` never runs `exit` in the user's window
function Install-P6s {
    param([string]$Banner, [switch]$NoBanner, [switch]$SkipApps, [switch]$Yes, [string]$ScriptRoot)

    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $RepoZip = 'https://github.com/P6s-fx/p6s-ArchBash/archive/refs/heads/main.zip'
    $FontBase = 'https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/JetBrainsMono/Ligatures'
    $FontFace = 'JetBrainsMono Nerd Font'
    $DefaultBanner = 'P6S'
    $ConfigDir = Join-Path $HOME '.config\p6s'
    $Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $Utf8 = New-Object Text.UTF8Encoding($false)
    # What this run adds, saved to ~\.config\p6s\installed for uninstall.ps1 -Purge
    $installed = New-Object Collections.Generic.List[string]

    function Say([string]$m)  { Write-Host '==> ' -ForegroundColor Cyan -NoNewline; Write-Host $m }
    function Warn([string]$m) { Write-Host '!!  ' -ForegroundColor Yellow -NoNewline; Write-Host $m }
    function Update-SessionPath {
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                    [Environment]::GetEnvironmentVariable('Path', 'User')
    }

    # ------------------------------------------------------------ banner text
    $bannerSet = $false
    if ($NoBanner) { $Banner = ''; $bannerSet = $true }
    elseif ($Banner) { $bannerSet = $true }
    elseif ($null -ne $env:P6S_BANNER) { $Banner = $env:P6S_BANNER; $bannerSet = $true }

    if (-not $bannerSet) {
        $current = $DefaultBanner
        $saved = Join-Path $ConfigDir 'banner'
        if (Test-Path $saved) { $current = ([IO.File]::ReadAllText($saved)).Trim() }
        $shown = if ($current) { $current } else { 'none' }
        Say 'Banner text to show under the ASCII art'
        $answer = Read-Host "    (Enter = `"$shown`", type `"none`" for no banner)"
        if ([string]::IsNullOrWhiteSpace($answer)) { $Banner = $current }
        else { $Banner = $answer.Trim() }
    }
    if ($Banner -eq 'none') { $Banner = '' }

    # ------------------------------------------------------------ what's missing
    # Check first, then ask before installing anything.
    if ($env:P6S_YES) { $Yes = $true }
    $apps = @(
        @{ Id = 'Fastfetch-cli.Fastfetch'; Cmd = 'fastfetch'; Name = 'fastfetch (system info + ASCII art)' },
        @{ Id = 'Starship.Starship';       Cmd = 'starship';  Name = 'starship (prompt)' },
        @{ Id = 'chrisant996.Clink';       Cmd = 'clink';     Name = 'Clink (makes CMD load the preset)' }
    )
    $missingApps = @(if (-not $SkipApps) {
        $apps | Where-Object {
            -not ((Get-Command $_.Cmd -ErrorAction SilentlyContinue) -or ($_.Cmd -eq 'clink' -and (Find-Clink)))
        }
    })
    $needFont = -not (Test-NerdFont)

    if (-not $missingApps.Count -and -not $needFont) {
        Say 'All needed apps are already installed'
    } else {
        Say 'Needed and not installed yet:'
        foreach ($a in $missingApps) { Write-Host "      - $($a.Name)" }
        if ($needFont) { Write-Host "      - $FontFace (icons in the prompt)" }
        if (-not $Yes) {
            $answer = Read-Host '==> Install them now? [Y/n]'
            if ($answer -and $answer -notmatch '^(y|yes)$') {
                Say "Nothing was installed or changed. Run this again when you're ready."
                return
            }
        }
    }

    # ------------------------------------------------------------ apps
    if ($missingApps.Count) {
        $winget = Get-Command winget -ErrorAction SilentlyContinue
        if (-not $winget) {
            Warn 'The apps are installed with winget, which comes with "App Installer" from the Microsoft Store.'
            $open = if ($Yes) { 'y' } else { Read-Host '==> Open the Microsoft Store page for App Installer now? [Y/n]' }
            if (-not $open -or $open -match '^(y|yes)$') {
                Start-Process 'ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1'
                if (-not $Yes) { [void](Read-Host '==> Install it in the Store, then press Enter here to continue') }
                $env:Path += ";$env:LOCALAPPDATA\Microsoft\WindowsApps"
                $winget = Get-Command winget -ErrorAction SilentlyContinue
            }
            if (-not $winget) { Warn 'Still no winget: continuing without fastfetch, starship and Clink.' }
        }
        if ($winget) {
            foreach ($app in $missingApps) {
                Say "Installing $($app.Cmd)..."
                & winget install --id $app.Id -e --source winget --silent `
                    --accept-package-agreements --accept-source-agreements | Out-Null
                if ($LASTEXITCODE -ne 0) { Warn "winget could not install $($app.Id) (exit $LASTEXITCODE)" }
                else { $installed.Add("winget $($app.Id)") }
            }
            Update-SessionPath
        }
    }

    # ------------------------------------------------------------ repo
    $repo = $null
    if ($ScriptRoot -and (Test-Path (Join-Path $ScriptRoot '..\p6s.bash'))) {
        $repo = (Resolve-Path (Join-Path $ScriptRoot '..')).Path
        Say "Using this clone: $repo"
    } else {
        $repo = Join-Path $HOME 'p6s-ArchBash'
        if ((Test-Path (Join-Path $repo '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
            Say "Updating $repo..."
            & git -C $repo pull --ff-only -q
            if ($LASTEXITCODE -ne 0) { Warn 'Could not update repo, using existing copy' }
        } else {
            Say "Downloading preset into $repo..."
            $tmp = Join-Path $env:TEMP "p6s-$Stamp"
            New-Item -ItemType Directory -Force $tmp | Out-Null
            Invoke-WebRequest $RepoZip -OutFile "$tmp\repo.zip" -UseBasicParsing
            Expand-Archive "$tmp\repo.zip" $tmp -Force
            $src = Get-ChildItem $tmp -Directory | Select-Object -First 1
            if (Test-Path $repo) { Remove-Item $repo -Recurse -Force }
            Move-Item $src.FullName $repo
            Remove-Item $tmp -Recurse -Force
        }
    }
    Get-ChildItem $repo -Recurse -File | Unblock-File

    # ------------------------------------------------------------ banner
    . (Join-Path $repo 'windows\banner.ps1')
    Set-P6sBanner $Banner
    if ($Banner) { Say "Banner: $Banner" } else { Say 'Banner: off' }

    # ------------------------------------------------------------ Nerd Font
    $fontKey = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    if (Test-NerdFont) {
        Say "$FontFace already installed"
    } else {
        Say "Installing $FontFace (for the prompt icons)..."
        $fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
        New-Item -ItemType Directory -Force $fontDir | Out-Null
        if (-not (Test-Path $fontKey)) { New-Item $fontKey -Force | Out-Null }
        foreach ($style in 'Regular', 'Bold', 'Italic', 'BoldItalic') {
            $file = "JetBrainsMonoNerdFont-$style.ttf"
            $dest = Join-Path $fontDir $file
            try {
                Invoke-WebRequest "$FontBase/$style/$file" -OutFile $dest -UseBasicParsing
                $label = if ($style -eq 'BoldItalic') { 'Bold Italic' } else { $style }
                New-ItemProperty $fontKey -Name "$FontFace $label (TrueType)" -Value $dest -PropertyType String -Force | Out-Null
                $installed.Add("font $FontFace $label (TrueType)|$dest")
            } catch {
                Warn "Could not install $file : $($_.Exception.Message)"
            }
        }
    }

    # ------------------------------------------------------------ Windows Terminal font
    $wtFiles = @(
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
    ) | Where-Object { Test-Path $_ }
    foreach ($wt in $wtFiles) {
        try {
            $json = [IO.File]::ReadAllText($wt) | ConvertFrom-Json
            if (-not $json.profiles -or $json.profiles -is [array]) { throw 'unexpected settings layout' }
            if (-not $json.profiles.defaults) {
                $json.profiles | Add-Member -NotePropertyName defaults -NotePropertyValue ([pscustomobject]@{}) -Force
            }
            $d = $json.profiles.defaults
            if (-not $d.font) { $d | Add-Member -NotePropertyName font -NotePropertyValue ([pscustomobject]@{}) -Force }
            if ($d.font.face -eq $FontFace) { Say 'Windows Terminal already uses the Nerd Font'; continue }
            Copy-Item $wt "$wt.bak-$Stamp"
            $d.font | Add-Member -NotePropertyName face -NotePropertyValue $FontFace -Force
            [IO.File]::WriteAllText($wt, ($json | ConvertTo-Json -Depth 100), $Utf8)
            Say "Windows Terminal font set to $FontFace (backup: $wt.bak-$Stamp)"
            $installed.Add("wtfont $wt")
        } catch {
            Warn "Could not edit $wt ($($_.Exception.Message))."
            Warn "Set it by hand: Windows Terminal > Settings > Defaults > Appearance > Font face > $FontFace"
        }
    }

    # ------------------------------------------------------------ PowerShell profiles
    $policy = Get-ExecutionPolicy
    if ($policy -in 'Restricted', 'AllSigned', 'Undefined') {
        try {
            $previous = Get-ExecutionPolicy -Scope CurrentUser
            Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
            $installed.Add("execpolicy $previous")
            Say 'Execution policy for your user set to RemoteSigned (needed to load the profile)'
        } catch {
            Warn "Could not change execution policy ($policy): the PowerShell profile may not load."
        }
    }

    $docs = [Environment]::GetFolderPath('MyDocuments')
    if (-not $docs) { $docs = Join-Path $HOME 'Documents' }
    $profiles = @(
        (Join-Path $docs 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'),
        (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1')
    )
    $markStart = '# >>> p6s preset >>>'
    $snippet = (Join-Path $repo 'windows\p6s.ps1').Replace("'", "''")
    foreach ($p in $profiles) {
        New-Item -ItemType Directory -Force (Split-Path $p) | Out-Null
        $text = if (Test-Path $p) { [IO.File]::ReadAllText($p) } else { '' }
        if ($text.Contains($markStart)) { Say "$p already loads the preset"; continue }
        if ($text) { Copy-Item $p "$p.bak-$Stamp" }
        $block = "`r`n$markStart`r`nif (Test-Path '$snippet') { . '$snippet' }`r`n# <<< p6s preset <<<`r`n"
        [IO.File]::WriteAllText($p, $text + $block, $Utf8)
        Say "Added preset to $p"
    }

    # ------------------------------------------------------------ CMD (Clink)
    $clink = Find-Clink
    if ($clink) {
        & $clink installscripts (Join-Path $repo 'windows\clink') | Out-Null
        & $clink autorun install -- --quiet 2>$null | Out-Null
        Say 'CMD: Clink loads the preset in every new cmd window'
    } else {
        Warn 'Clink not found, so CMD keeps its default look. Install it with: winget install chrisant996.Clink'
    }

    # ------------------------------------------------------------ install record
    $record = Join-Path $ConfigDir 'installed'
    $lines = @()
    if (Test-Path $record) { $lines += [IO.File]::ReadAllLines($record) }
    $lines += $installed
    $lines = @($lines | Where-Object { $_ } | Select-Object -Unique)
    [IO.File]::WriteAllText($record, (($lines -join "`n") + "`n"), $Utf8)

    $still = @($apps | Where-Object {
        -not ((Get-Command $_.Cmd -ErrorAction SilentlyContinue) -or ($_.Cmd -eq 'clink' -and (Find-Clink)))
    } | ForEach-Object { $_.Cmd })
    if (-not $SkipApps -and $still.Count) {
        Warn "Could not install: $($still -join ', '). The preset still works and skips what is missing."
    }

    Say 'Done! Open a new Windows Terminal tab (PowerShell or Command Prompt).'
    Say 'Change the banner any time in PowerShell with: p6s-banner "NEW TEXT"'
    Say 'To remove it later: irm https://p6s.in/windows/archbash/uninstall.ps1 | iex'
}

function Test-NerdFont {
    foreach ($key in 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts',
                     'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Fonts') {
        $props = Get-ItemProperty $key -ErrorAction SilentlyContinue
        if ($props -and ($props.PSObject.Properties.Name -match '^JetBrainsMono Nerd Font')) { return $true }
    }
    return $false
}

function Find-Clink {
    $cmd = Get-Command clink -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($dir in "${env:ProgramFiles(x86)}\clink", "$env:ProgramFiles\clink", "$env:LOCALAPPDATA\Programs\clink") {
        $bat = Join-Path $dir 'clink.bat'
        if (Test-Path $bat) { return $bat }
    }
    return $null
}

$p6sRoot = if ($PSScriptRoot) { $PSScriptRoot } else { '' }
Install-P6s -Banner $Banner -NoBanner:$NoBanner -SkipApps:$SkipApps -Yes:$Yes -ScriptRoot $p6sRoot
