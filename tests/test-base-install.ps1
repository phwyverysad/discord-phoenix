param(
    [switch]$Force,
    [switch]$Keep
)

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class TestIcons {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern uint ExtractIconEx(string file, int index, IntPtr[] big, IntPtr[] small, uint count);
}
"@

$here = Split-Path $PSScriptRoot -Parent
$installer = Join-Path $here 'install.ps1'
$base = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix'
$baseExe = Join-Path $base 'app\Discord.exe'
$baseSetup = Join-Path $base 'app\DiscordPhoenixSetup.exe'
$startDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$desktopDir = [Environment]::GetFolderPath('Desktop')
$lnkStart = Join-Path $startDir 'Discord Phoenix.lnk'
$lnkDesktop = Join-Path $desktopDir 'Discord Phoenix.lnk'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\DiscordPhoenix'
$launchDir = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers'
$launcher = Join-Path $launchDir 'PhoenixLaunch.exe'
$ini = Join-Path $launchDir 'phoenix.ini'
$vbs = Join-Path $launchDir 'phoenix.vbs'
$roots = @(
    (Join-Path $env:USERPROFILE 'Downloads\71F7~1\Phoenix12'),
    (Join-Path $env:USERPROFILE 'Downloads\Phoenix12'),
    (Join-Path $env:LOCALAPPDATA 'Phoenix12')
)
$results = New-Object System.Collections.ArrayList

function Check([string]$name, $condition) {
    $ok = [bool]$condition
    [void]$results.Add([pscustomobject]@{ Test = $name; Pass = $ok })
    if ($ok) { Write-Host ('PASS: ' + $name) } else { Write-Host ('FAIL: ' + $name) }
}

function Remove-Tree([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return }
    $empty = Join-Path $env:TEMP ('test-empty-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $empty -Force
    try { & robocopy.exe $empty $path /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null } catch {}
    Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt 10; $i++) {
        if (-not (Test-Path -LiteralPath $path)) { break }
        Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
    }
}

function Stop-OurApps {
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object {
            $_.ExecutablePath -and (
                $_.ExecutablePath.StartsWith($base, [StringComparison]::OrdinalIgnoreCase) -or
                $_.ExecutablePath -like '*\Phoenix12\phoenix\*'
            )
        } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

function Clean-State {
    Stop-OurApps
    foreach ($p in @($lnkStart, $lnkDesktop, $ini, $vbs)) {
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
    if (Test-Path $uninstallKey) { Remove-Item -Path $uninstallKey -Recurse -Force -ErrorAction SilentlyContinue }
    foreach ($r in $roots) {
        $ph = Join-Path $r 'phoenix'
        if (Test-Path -LiteralPath $ph) { Remove-Tree $ph }
    }
    Remove-Tree $base
    Start-Sleep -Seconds 2
}

function Invoke-Installer([string[]]$arguments) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $installer @arguments 2>&1 |
        ForEach-Object { Write-Host $_ }
}

function Find-VariantExe {
    foreach ($r in $roots) {
        $p = Join-Path $r 'phoenix\Local\DiscordPhoenix\app\Discord.exe'
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

function Get-BestIconColor([string]$exe) {
    Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
    $big = New-Object IntPtr[] 1
    $small = New-Object IntPtr[] 1
    $null = [TestIcons]::ExtractIconEx($exe, 0, $big, $small, 1)
    $handle = $big[0]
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
    return $best
}

if (-not (Test-Path -LiteralPath $installer)) { throw ('installer not found: ' + $installer) }
if (-not $Force) {
    Write-Host 'This test deletes the current base, Phoenix variant and shortcuts. Run with -Force.'
    exit 2
}

Write-Host '=== Clean state'
Clean-State

Write-Host '=== Prepare base: the app must NOT be installed'
Invoke-Installer @('-PrepareBase', '-NoGui')
Check 'base exe exists' (Test-Path $baseExe)
Check 'start menu app shortcut not created' (-not (Test-Path $lnkStart))
Check 'desktop app shortcut not created' (-not (Test-Path $lnkDesktop))
Check 'uninstall entry not created' (-not (Test-Path $uninstallKey))
Check 'official uninstaller removed' (-not (Test-Path $baseSetup))
Check 'no base app left running' (-not (Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($base, [StringComparison]::OrdinalIgnoreCase) }))

Write-Host '=== Install Phoenix: the variant shortcut must appear'
Invoke-Installer @('-Install', 'phoenix', '-NoGui')
$variantExe = Find-VariantExe
$sh = New-Object -ComObject WScript.Shell
Check 'phoenix variant exe exists' ($null -ne $variantExe)
Check 'start menu shortcut created' (Test-Path $lnkStart)
Check 'desktop shortcut created' (Test-Path $lnkDesktop)
Check 'native launcher created' (Test-Path $launcher)
Check 'launcher config created' (Test-Path $ini)
Check 'no vbs launcher created' (-not (Test-Path $vbs))
if (Test-Path $lnkStart) {
    $sc = $sh.CreateShortcut($lnkStart)
    Check 'shortcut runs the native launcher' ($sc.TargetPath -eq $launcher -and $sc.Arguments -like '*phoenix.ini*')
}
if (Test-Path $ini) {
    $text = Get-Content -LiteralPath $ini -Raw
    Check 'launcher config points at the variant exe' ($variantExe -and $text.Contains($variantExe))
}
if ($variantExe -and (Test-Path $lnkStart)) {
    Start-Process -FilePath $lnkStart
    $started = $null
    for ($i = 0; $i -lt 150; $i++) {
        $started = Get-Process Discord -ErrorAction SilentlyContinue |
            Where-Object { try { $_.Path -eq $variantExe } catch { $false } } |
            Select-Object -First 1
        if ($started) { break }
        Start-Sleep -Milliseconds 100
    }
    Check 'shortcut launches the app without vbs' ($null -ne $started)
    if ($started) { Start-Sleep -Seconds 1; Stop-OurApps }
}
if ($variantExe) {
    $crashExe = Join-Path (Split-Path -Parent $variantExe) 'Discord Phoenix Crash Handler.exe'
    Check 'crash handler exe exists' (Test-Path -LiteralPath $crashExe)
    if (Test-Path -LiteralPath $crashExe) {
        $color = Get-BestIconColor $crashExe
        Check 'crash handler icon recolored' ($color -and $color.G -gt 90)
    }
}

if (-not $Keep) {
    Write-Host '=== Cleanup'
    Clean-State
    Check 'base removed after cleanup' (-not (Test-Path $base))
    Check 'phoenix variant removed after cleanup' ($null -eq (Find-VariantExe))
    Write-Host 'state cleaned; run the installer yourself when ready'
}

$failed = @($results | Where-Object { -not $_.Pass })
Write-Host ('RESULT: ' + $results.Count + ' checks, ' + $failed.Count + ' failed')
if ($failed.Count -gt 0) { exit 1 }
exit 0
