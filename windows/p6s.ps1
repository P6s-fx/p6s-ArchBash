# p6s terminal preset for PowerShell (Windows PowerShell 5.1 and PowerShell 7).
# Dot-sourced from $PROFILE by windows\install.ps1. Keep this file pure ASCII.
#
# Commands it adds:
#   p6s-banner "TEXT"   change the banner ("none" = no banner)
#   p6s                 show the welcome screen again

. (Join-Path $PSScriptRoot 'banner.ps1')

$env:STARSHIP_CONFIG = Join-Path $script:P6sRepo '.config\starship.toml'

function Show-P6sWelcome {
    if (Get-Command fastfetch -ErrorAction SilentlyContinue) {
        fastfetch -c (Join-Path $script:P6sRepo '.config\fastfetch\config.jsonc') `
            --logo (Join-Path $script:P6sRepo '.config\neofetch\P6sAscii.txt') --logo-type file
    }
    Show-P6sBanner
}
Set-Alias -Name p6s -Value Show-P6sWelcome
function p6s-banner { param([Parameter(Position = 0)][string]$Text = '') Set-P6sBanner $Text; Show-P6sBanner }

# Only greet real interactive sessions, not `powershell -Command ...` from scripts and tools
$p6sScripted = [Environment]::GetCommandLineArgs() |
    Where-Object { $_ -match '^[-/](c|command|f|file|e|ec|encodedcommand)$' }
if (-not $p6sScripted -and [Environment]::UserInteractive -and -not $env:P6S_QUIET) {
    Show-P6sWelcome
}
Remove-Variable p6sScripted

if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
}
