param(
    [switch]$SkipLaunch
)

$ErrorActionPreference = 'Stop'
$here = Split-Path $PSScriptRoot -Parent
$variants = Get-Content (Join-Path $here 'src\variants.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$roots = @(
    (Join-Path $env:USERPROFILE 'Downloads\71F7~1\Phoenix12'),
    (Join-Path $env:USERPROFILE 'Downloads\Phoenix12'),
    (Join-Path $env:LOCALAPPDATA 'Phoenix12')
)
$startDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$launchDir = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers'
$launcher = Join-Path $launchDir 'PhoenixLaunch.exe'
$results = New-Object System.Collections.ArrayList

Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class VariantIcons {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern uint ExtractIconEx(string file, int index, IntPtr[] big, IntPtr[] small, uint count);
    [DllImport("user32.dll")]
    public static extern IntPtr GetClassLongPtr(IntPtr hwnd, int index);
}
"@

function Check([string]$name, $condition) {
    $ok = [bool]$condition
    [void]$results.Add([pscustomobject]@{ Test = $name; Pass = $ok })
    if ($ok) { Write-Host ('PASS: ' + $name) } else { Write-Host ('FAIL: ' + $name) }
}

function Get-IconHue([string]$file) {
    $big = New-Object IntPtr[] 1
    $small = New-Object IntPtr[] 1
    $null = [VariantIcons]::ExtractIconEx($file, 0, $big, $small, 1)
    if ($big[0] -eq [IntPtr]::Zero) { return $null }
    $icon = [System.Drawing.Icon]::FromHandle($big[0])
    $bmp = $icon.ToBitmap()
    $best = $null
    $bestSat = -1
    for ($y = 0; $y -lt $bmp.Height; $y++) {
        for ($x = 0; $x -lt $bmp.Width; $x++) {
            $c = $bmp.GetPixel($x, $y)
            if ($c.A -lt 200) { continue }
            $mx = [Math]::Max($c.R, [Math]::Max($c.G, $c.B))
            $mn = [Math]::Min($c.R, [Math]::Min($c.G, $c.B))
            $sat = if ($mx -gt 0) { ($mx - $mn) / $mx } else { 0 }
            if ($sat -gt $bestSat) { $bestSat = $sat; $best = $c }
        }
    }
    $bmp.Dispose()
    if (-not $best) { return $null }
    return $best.GetHue()
}

function Get-WindowIconHue($process) {
    $handle = [VariantIcons]::GetClassLongPtr($process.MainWindowHandle, -14)
    if ($handle -eq [IntPtr]::Zero) { $handle = [VariantIcons]::GetClassLongPtr($process.MainWindowHandle, -34) }
    if ($handle -eq [IntPtr]::Zero) { return $null }
    $icon = [System.Drawing.Icon]::FromHandle($handle)
    $bmp = $icon.ToBitmap()
    $best = $null
    $bestSat = -1
    for ($y = 0; $y -lt $bmp.Height; $y++) {
        for ($x = 0; $x -lt $bmp.Width; $x++) {
            $c = $bmp.GetPixel($x, $y)
            if ($c.A -lt 200) { continue }
            $mx = [Math]::Max($c.R, [Math]::Max($c.G, $c.B))
            $mn = [Math]::Min($c.R, [Math]::Min($c.G, $c.B))
            $sat = if ($mx -gt 0) { ($mx - $mn) / $mx } else { 0 }
            if ($sat -gt $bestSat) { $bestSat = $sat; $best = $c }
        }
    }
    $bmp.Dispose()
    if (-not $best) { return $null }
    return $best.GetHue()
}

function Hue-Distance([double]$a, [double]$b) {
    $d = [Math]::Abs($a - $b)
    if ($d -gt 180) { $d = 360 - $d }
    return $d
}

function Find-VariantPath([string]$slug, [string]$leaf) {
    foreach ($root in $roots) {
        $path = Join-Path $root ($slug + '\Local\DiscordPhoenix\app\' + $leaf)
        if (Test-Path -LiteralPath $path) { return $path }
    }
    return $null
}

function Find-VariantFile([string]$slug, [string]$relative) {
    foreach ($root in $roots) {
        $path = Join-Path $root ($slug + '\' + $relative)
        if (Test-Path -LiteralPath $path) { return $path }
    }
    return $null
}

Check 'native launcher exists' (Test-Path -LiteralPath $launcher)
$sh = New-Object -ComObject WScript.Shell

foreach ($v in $variants) {
    $slug = [string]$v.slug
    $name = 'Discord ' + [string]$v.short
    $targetHex = ([string]$v.hex).TrimStart('#')
    $targetHue = [System.Drawing.ColorTranslator]::FromHtml('#' + $targetHex).GetHue()
    $exe = Find-VariantPath $slug 'Discord.exe'
    $crash = Find-VariantPath $slug 'Discord Phoenix Crash Handler.exe'
    $sunExe = Find-VariantFile $slug 'Local\Sunbird\sunbird.exe'
    $runtimeConf = Find-VariantFile $slug 'Local\DiscordPhoenix\sunbird\launcher.conf'
    $shortcut = Join-Path $startDir ($name + '.lnk')
    $ini = Join-Path $launchDir ($slug + '.ini')

    Write-Host ('--- ' + $name)
    Check ($name + ': exe exists') ($null -ne $exe)
    Check ($name + ': crash handler exists') ($null -ne $crash)
    Check ($name + ': Sunbird loader exists') (Test-Path -LiteralPath $sunExe)
    Check ($name + ': runtime bypasses onboarding') ((Test-Path -LiteralPath $runtimeConf) -and ((Get-Content -LiteralPath $runtimeConf -Raw) -match 'onboarded=true'))
    Check ($name + ': shortcut exists') (Test-Path -LiteralPath $shortcut)
    Check ($name + ': launcher config exists') (Test-Path -LiteralPath $ini)

    if ($exe) {
        $hue = Get-IconHue $exe
        Check ($name + ': main icon color') ($null -ne $hue -and (Hue-Distance $hue $targetHue) -le 12)
    }
    if ($crash) {
        $hue = Get-IconHue $crash
        Check ($name + ': crash icon color') ($null -ne $hue -and (Hue-Distance $hue $targetHue) -le 12)
    }
    if ((Test-Path -LiteralPath $shortcut) -and (Test-Path -LiteralPath $launcher)) {
        $sc = $sh.CreateShortcut($shortcut)
        Check ($name + ': shortcut target') ($sc.TargetPath -eq $launcher -and $sc.Arguments -like ('*' + $slug + '.ini*'))
    }

    if (-not $SkipLaunch -and $exe) {
        Get-Process Discord -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
        $watch = [Diagnostics.Stopwatch]::StartNew()
        Start-Process -FilePath $shortcut
        $proc = $null
        for ($i = 0; $i -lt 200; $i++) {
            $proc = Get-Process Discord -ErrorAction SilentlyContinue |
                Where-Object { try { $_.Path -eq $exe -and $_.MainWindowHandle -ne 0 } catch { $false } } |
                Select-Object -First 1
            if ($proc) { break }
            Start-Sleep -Milliseconds 50
        }
        $watch.Stop()
        Check ($name + ': window opened') ($null -ne $proc)
        if ($proc) {
            Write-Host ('  launch: ' + $watch.ElapsedMilliseconds + ' ms')
            $windowHue = Get-WindowIconHue $proc
            Check ($name + ': window icon color') ($null -ne $windowHue -and (Hue-Distance $windowHue $targetHue) -le 12)
            Get-Process Discord -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 700
        }
    }
}

$failed = @($results | Where-Object { -not $_.Pass })
Write-Host ('RESULT: ' + $results.Count + ' checks, ' + $failed.Count + ' failed')
if ($failed.Count -gt 0) { exit 1 }
exit 0
