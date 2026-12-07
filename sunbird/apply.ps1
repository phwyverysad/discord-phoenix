$ErrorActionPreference = 'Stop'
$url      = 'https://raw.githubusercontent.com/phwyverysad/discord-phoenix/main/sunbird/phoenix.dll'
$expected = 'EE86F5562A927A27EA42B360A1C9EAACF6F693A235417EB2F817C24F54739469'
$temp     = Join-Path $env:TEMP 'sunbird-tray-hidden.dll'

Write-Host 'Downloading the Sunbird loader with the tray icon hidden...'
Invoke-WebRequest -Uri $url -OutFile $temp -UseBasicParsing
$hash = (Get-FileHash $temp -Algorithm SHA256).Hash
if ($hash -ne $expected) { throw "Unexpected loader hash: $hash" }

$base = Join-Path $env:LOCALAPPDATA 'Sunbird'
$roots = @()
$short = Join-Path $env:USERPROFILE 'Downloads\71F7~1\Phoenix12'
if (Test-Path $short) { $roots += $short }
$short2 = Join-Path $env:USERPROFILE 'Downloads\Phoenix12'
if (Test-Path $short2) { $roots += $short2 }
if ($roots.Count -eq 0) {
    $found = Get-ChildItem (Join-Path $env:USERPROFILE 'Downloads') -Directory -Recurse -Filter 'Phoenix12' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { $roots += $found.FullName }
}

$dirs = @($base)
foreach ($r in $roots) {
    Get-ChildItem $r -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $s = Join-Path $_.FullName 'Local\Sunbird'
        if (Test-Path (Join-Path $s 'phoenix.dll')) { $dirs += $s }
    }
}

$done = 0
foreach ($d in ($dirs | Select-Object -Unique)) {
    $dll = Join-Path $d 'phoenix.dll'
    if (-not (Test-Path $dll)) { continue }
    $bak = Join-Path $d 'phoenix.dll.official'
    if (-not (Test-Path $bak)) {
        Copy-Item -LiteralPath $dll -Destination $bak -Force -ErrorAction SilentlyContinue
    }
    try {
        Copy-Item -LiteralPath $temp -Destination $dll -Force -ErrorAction Stop
    } catch {
        Write-Warning ("Could not replace $dll - close Discord/Sunbird and run this again: " + $_.Exception.Message)
        continue
    }
    Set-Content -LiteralPath (Join-Path $d 'launcher.conf') -Value ("auto_update=false`r`nhide_tray=true`r`n") -Encoding ASCII
    $done++
}

Write-Host "Sunbird tray icon hidden in $done folder(s)."
if ($done -eq 0) { Write-Warning 'No Sunbird folders were updated. Close Discord and try again.' }
