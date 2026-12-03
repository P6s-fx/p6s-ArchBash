# p6s terminal preset uninstaller for Windows (PowerShell + CMD).
#
# One line, in PowerShell:
#   irm https://p6s.in/windows/archbash/uninstall.ps1 | iex
#
# One line, in Command Prompt:
#   powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://p6s.in/windows/archbash/uninstall.ps1 | iex"
#
# Also remove the apps and font the installer added (only those, never ones you had before):
#   $env:P6S_PURGE = "1"; irm https://p6s.in/windows/archbash/uninstall.ps1 | iex
#
# From a clone:
#   powershell -ExecutionPolicy Bypass -File windows\uninstall.ps1 [-Purge] [-Yes]
#
# Keep this file pure ASCII (Windows PowerShell 5.1 reads it as ANSI).
param(
    [switch]$Purge,
    [switch]$Yes
)

function Uninstall-P6s {
    param([switch]$Purge, [switch]$Yes)

    $ErrorActionPreference = 'Stop'
    if ($env:P6S_PURGE) { $Purge = $true }
    if ($env:P6S_YES) { $Yes = $true }

    $FontFace = 'JetBrainsMono Nerd Font'
    $ConfigDir = Join-Path $HOME '.config\p6s'
    $DefaultRepo = Join-Path $HOME 'p6s-ArchBash'
    $Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $Utf8 = New-Object Text.UTF8Encoding($false)
    $markStart = '# >>> p6s preset >>>'
    $markEnd = '# <<< p6s preset <<<'

    function Say([string]$m)  { Write-Host '==> ' -ForegroundColor Cyan -NoNewline; Write-Host $m }
    function Warn([string]$m) { Write-Host '!!  ' -ForegroundColor Yellow -NoNewline; Write-Host $m }

    # ------------------------------------------------------------ confirm
    if (-not $Yes) {
        $what = if ($Purge) { 'the p6s preset and the apps/font it installed' } else { 'the p6s preset' }
        $answer = Read-Host "==> Remove $what? [y/N]"
        if ($answer -notmatch '^(y|yes)$') { Say 'Nothing removed.'; return }
    }

    Set-Location $HOME   # so the repo folder is not in use when we delete it

    $record = @()
    $recordFile = Join-Path $ConfigDir 'installed'
    if (Test-Path $recordFile) { $record = [IO.File]::ReadAllLines($recordFile) | Where-Object { $_ } }

    # ------------------------------------------------------------ PowerShell profiles
    $repos = New-Object Collections.Generic.List[string]
    $docs = [Environment]::GetFolderPath('MyDocuments')
    if (-not $docs) { $docs = Join-Path $HOME 'Documents' }
    $profiles = @(
        (Join-Path $docs 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'),
        (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1')
    )
    $blockRx = '(?s)(\r?\n)?' + [regex]::Escape($markStart) + '.*?' + [regex]::Escape($markEnd) + '\r?\n?'
    foreach ($p in $profiles) {
        if (-not (Test-Path $p)) { continue }
        $text = [IO.File]::ReadAllText($p)
        $m = [regex]::Match($text, $blockRx)
        if (-not $m.Success) { continue }
        $pathMatch = [regex]::Match($m.Value, "\. '((?:[^']|'')+)\\windows\\p6s\.ps1'")
        if ($pathMatch.Success) { $repos.Add($pathMatch.Groups[1].Value.Replace("''", "'")) }
        Copy-Item $p "$p.bak-$Stamp"
        $new = $text.Remove($m.Index, $m.Length)
        if ($new.Trim()) {
            [IO.File]::WriteAllText($p, $new, $Utf8)
        } else {
            Remove-Item $p   # the installer created it and nothing else is in it
        }
        Say "Removed preset from $p (backup: $p.bak-$Stamp)"
    }

    # ------------------------------------------------------------ CMD (Clink)
    $clink = Get-Command clink -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1
    if (-not $clink) {
        foreach ($dir in "${env:ProgramFiles(x86)}\clink", "$env:ProgramFiles\clink", "$env:LOCALAPPDATA\Programs\clink") {
            if (Test-Path "$dir\clink.bat") { $clink = "$dir\clink.bat"; break }
        }
    }
    if ($clink) {
        foreach ($r in @($repos) + $DefaultRepo | Select-Object -Unique) {
            & $clink uninstallscripts (Join-Path $r 'windows\clink') 2>$null | Out-Null
        }
        Say 'CMD: Clink no longer loads the preset'
    }

    # ------------------------------------------------------------ Windows Terminal font
    foreach ($line in $record | Where-Object { $_ -like 'wtfont *' }) {
        $wt = $line.Substring(7)
        if (-not (Test-Path $wt)) { continue }
        try {
            $json = [IO.File]::ReadAllText($wt) | ConvertFrom-Json
            $font = $json.profiles.defaults.font
            if ($font -and $font.face -eq $FontFace) {
                Copy-Item $wt "$wt.bak-$Stamp"
                $font.PSObject.Properties.Remove('face')
                if (-not @($font.PSObject.Properties).Count) { $json.profiles.defaults.PSObject.Properties.Remove('font') }
                [IO.File]::WriteAllText($wt, ($json | ConvertTo-Json -Depth 100), $Utf8)
                Say "Windows Terminal font set back to its default (backup: $wt.bak-$Stamp)"
            }
        } catch {
            Warn "Could not edit $wt ($($_.Exception.Message)). Change the font in Windows Terminal settings if you want."
        }
    }

    # ------------------------------------------------------------ apps, font, execution policy
    if ($Purge) {
        if (-not $record) {
            Warn 'No record of what was installed (installed by an older version), so no apps were removed.'
        }
        foreach ($line in $record) {
            $kind, $rest = $line -split ' ', 2
            switch ($kind) {
                'winget' {
                    & winget uninstall --id $rest -e --silent --accept-source-agreements | Out-Null
                    if ($LASTEXITCODE -eq 0) { Say "Removed $rest" } else { Warn "Could not remove $rest (exit $LASTEXITCODE)" }
                }
                'font' {
                    $name, $file = $rest -split '\|', 2
                    Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts' -Name $name -ErrorAction SilentlyContinue
                    try { Remove-Item $file -ErrorAction Stop; Say "Removed font $name" }
                    catch { Warn "Font file in use, it will stay until you delete it after a restart: $file" }
                }
                'execpolicy' {
                    try {
                        Set-ExecutionPolicy $rest -Scope CurrentUser -Force
                        Say "Execution policy for your user set back to $rest"
                    } catch { Warn "Could not reset execution policy: $($_.Exception.Message)" }
                }
            }
        }
    }

    # ------------------------------------------------------------ p6s files
    if (Test-Path $ConfigDir) { Remove-Item $ConfigDir -Recurse -Force; Say "Removed $ConfigDir" }

    foreach ($r in @($repos) + $DefaultRepo | Select-Object -Unique) {
        if (-not (Test-Path $r)) { continue }
        if ($r -eq $DefaultRepo) {
            Remove-Item $r -Recurse -Force
            Say "Removed $r"
        } else {
            Say "Kept $r (your own clone; delete it yourself if you want)"
        }
    }

    Say 'Done. Open a new terminal tab to see your normal shell.'
    if (-not $Purge) {
        Say 'fastfetch, starship, Clink and the font were kept. To remove them too:'
        Say '    $env:P6S_PURGE = "1"; irm https://p6s.in/windows/archbash/uninstall.ps1 | iex'
    }
}

Uninstall-P6s -Purge:$Purge -Yes:$Yes
