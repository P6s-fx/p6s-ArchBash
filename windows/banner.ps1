# p6s banner renderer for Windows (no toilet/lolcat there).
# Draws text with the same font toilet uses on Linux (fonts/ascii9.tlf)
# and colours it with a lolcat-style rainbow. Keep this file pure ASCII:
# Windows PowerShell 5.1 reads scripts without a BOM as ANSI.

$script:P6sRepo = Split-Path -Parent $PSScriptRoot
$script:P6sConfigDir = Join-Path $HOME '.config\p6s'

function ConvertTo-P6sBanner {
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$FontPath = (Join-Path $script:P6sRepo 'fonts\ascii9.tlf'),
        [switch]$NoColor,
        [int]$Seed = -1
    )
    $lines = [IO.File]::ReadAllLines($FontPath, [Text.Encoding]::UTF8)
    $header = $lines[0] -split ' '
    $hardBlank = [string]$header[0][-1]
    $height = [int]$header[1]
    $comments = [int]$header[5]

    # Glyphs for printable ASCII (32..126) follow the header and comments
    $glyphs = @{}
    $i = 1 + $comments
    for ($code = 32; $code -le 126; $code++) {
        $rows = New-Object string[] $height
        for ($r = 0; $r -lt $height; $r++) {
            $line = $lines[$i + $r].TrimEnd()
            $rows[$r] = $line.TrimEnd($line[-1]).Replace($hardBlank, ' ')
        }
        $glyphs[$code] = $rows
        $i += $height
    }

    $out = for ($r = 0; $r -lt $height; $r++) {
        $sb = New-Object Text.StringBuilder
        foreach ($ch in $Text.ToCharArray()) {
            $code = [int]$ch
            if (-not $glyphs.ContainsKey($code)) { $code = 63 }  # '?'
            [void]$sb.Append($glyphs[$code][$r])
        }
        $sb.ToString().TrimEnd()
    }
    # Drop empty rows at the bottom, like the font's descender space
    $last = $out.Count - 1
    while ($last -gt 0 -and $out[$last] -eq '') { $last-- }
    $out = $out[0..$last]

    if ($NoColor) { return ($out -join "`n") + "`n" }

    # lolcat rainbow: freq 0.1, spread 3, one step per line
    $esc = [char]27
    if ($Seed -lt 0) { $Seed = Get-Random -Maximum 256 }
    $sb = New-Object Text.StringBuilder
    for ($r = 0; $r -lt $out.Count; $r++) {
        $line = $out[$r]
        for ($j = 0; $j -lt $line.Length; $j++) {
            $c = $line[$j]
            if ($c -ne ' ') {
                $x = 0.1 * ($Seed + $r + $j / 3.0)
                $red = [int]([math]::Sin($x) * 127 + 128)
                $grn = [int]([math]::Sin($x + 2 * [math]::PI / 3) * 127 + 128)
                $blu = [int]([math]::Sin($x + 4 * [math]::PI / 3) * 127 + 128)
                [void]$sb.Append("$esc[38;2;$red;$grn;${blu}m")
            }
            [void]$sb.Append($c)
        }
        [void]$sb.Append("$esc[0m`n")
    }
    $sb.ToString()
}

# Save the banner text and pre-render it, so new shells only print a file.
# Empty text (or "none") turns the banner off.
function Set-P6sBanner {
    param([Parameter(Position = 0)][string]$Text = '')
    if ($Text -eq 'none') { $Text = '' }
    New-Item -ItemType Directory -Force $script:P6sConfigDir | Out-Null
    $utf8 = New-Object Text.UTF8Encoding($false)
    [IO.File]::WriteAllText((Join-Path $script:P6sConfigDir 'banner'), "$Text`n", $utf8)
    $ans = Join-Path $script:P6sConfigDir 'banner.ans'
    if ($Text) {
        [IO.File]::WriteAllText($ans, (ConvertTo-P6sBanner -Text $Text), $utf8)
    } elseif (Test-Path $ans) {
        Remove-Item $ans
    }
}

function Show-P6sBanner {
    $ans = Join-Path $script:P6sConfigDir 'banner.ans'
    if (Test-Path $ans) {
        [Console]::Write([IO.File]::ReadAllText($ans, [Text.Encoding]::UTF8))
    }
}
