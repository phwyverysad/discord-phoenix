param(
    [switch]$Force,
    [switch]$Keep
)

$ErrorActionPreference = 'Stop'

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
$vbs = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers\phoenix.vbs'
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
    foreach ($p in @($lnkStart, $lnkDesktop, $vbs)) {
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
Check 'launcher script created' (Test-Path $vbs)
if (Test-Path $lnkStart) {
    $sc = $sh.CreateShortcut($lnkStart)
    Check 'shortcut runs the launcher' ($sc.TargetPath -like '*wscript.exe' -and $sc.Arguments -like '*phoenix.vbs*')
}
if (Test-Path $vbs) {
    $text = Get-Content -LiteralPath $vbs -Raw
    Check 'launcher points at the variant exe' ($variantExe -and $text.Contains($variantExe))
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
