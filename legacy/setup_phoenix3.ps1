$ErrorActionPreference = 'Stop'
$dl    = 'C:\Users\woran\Downloads\71F7~1'
$root  = Join-Path $dl 'Phoenix3'
$local = Join-Path $root 'Local'
$app   = Join-Path $local 'DiscordPhoenix\app'
$sun   = Join-Path $local 'Sunbird'
$roam  = Join-Path $root 'Roaming'
$srcApp = "$env:LOCALAPPDATA\DiscordPhoenix\app"
$srcSun = "$env:LOCALAPPDATA\Sunbird"

New-Item -ItemType Directory -Path $app,$sun,$roam -Force | Out-Null

Write-Output "== copy app =="
robocopy $srcApp $app /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-String | Write-Output
if ($LASTEXITCODE -ge 8) { throw "robocopy app failed: $LASTEXITCODE" }

Write-Output "== copy Sunbird =="
robocopy $srcSun $sun /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-String | Write-Output
if ($LASTEXITCODE -ge 8) { throw "robocopy sunbird failed: $LASTEXITCODE" }

$cmd = @'
@echo off
set "LOCALAPPDATA=%~dp0Local"
set "APPDATA=%~dp0Roaming"
set "LIBDISCORD_DATA_DIR=%~dp0Local\DiscordPhoenix"
if not exist "%~dp0Local\Sunbird\sunbird.exe" (
  echo Sunbird not found.
  pause
  exit /b 1
)
start "" "%~dp0Local\Sunbird\sunbird.exe"
exit /b 0
'@
Set-Content -Path (Join-Path $root 'launcher.cmd') -Value $cmd -Encoding ASCII

$ws = New-Object -ComObject WScript.Shell
$icon = "$env:LOCALAPPDATA\DiscordPhoenix\app\Discord.exe,0"
$shortcutTargets = @(
  (Join-Path $dl 'Discord 3 (Sunbird).lnk'),
  (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Discord 3 (Sunbird).lnk')
)
foreach ($p in $shortcutTargets) {
  $s = $ws.CreateShortcut($p)
  $s.TargetPath = Join-Path $root 'launcher.cmd'
  $s.WorkingDirectory = $root
  $s.IconLocation = $icon
  $s.Description = 'Discord Phoenix - third app, separate data'
  $s.WindowStyle = 7
  $s.Save()
}

Write-Output "== done =="
Write-Output ("app exe: " + (Test-Path (Join-Path $app 'Discord.exe')))
Write-Output ("sunbird: " + (Test-Path (Join-Path $sun 'sunbird.exe')))
Write-Output ("shortcut1: " + (Test-Path $shortcutTargets[0]))
Write-Output ("shortcut2: " + (Test-Path $shortcutTargets[1]))
