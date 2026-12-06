$ErrorActionPreference = 'Stop'
$dl    = 'C:\Users\woran\Downloads\71F7~1'
$root  = Join-Path $dl 'Phoenix2'
$local = Join-Path $root 'Local'
$app   = Join-Path $local 'DiscordPhoenix\app'
$data  = Join-Path $local 'DiscordPhoenix'
$sun   = Join-Path $local 'Sunbird'
$roam  = Join-Path $root 'Roaming'
$srcApp = "$env:LOCALAPPDATA\DiscordPhoenix\app"
$srcSun = "$env:LOCALAPPDATA\Sunbird"

Write-Output "== stop test instances =="
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | ForEach-Object {
  if ($_.CommandLine -match 'phoenix2test' -or $_.CommandLine -match 'dp2test' -or $_.CommandLine -match 'dp2data') {
    Write-Output "stopping $($_.ProcessId)"
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
  }
}
Start-Sleep -Seconds 2
foreach ($t in @("$env:TEMP\phoenix2test","$env:TEMP\dp2test","$env:TEMP\dp2data")) {
  Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output "== create layout =="
New-Item -ItemType Directory -Path $app,$sun,$roam -Force | Out-Null

Write-Output "== copy app (about 650 MB) =="
robocopy $srcApp $app /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-String | Write-Output
if ($LASTEXITCODE -ge 8) { throw "robocopy app failed: $LASTEXITCODE" }

Write-Output "== copy Sunbird =="
robocopy $srcSun $sun /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-String | Write-Output
if ($LASTEXITCODE -ge 8) { throw "robocopy sunbird failed: $LASTEXITCODE" }

Write-Output "== launcher.cmd =="
$cmd = @'
@echo off
set "LOCALAPPDATA=%~dp0Local"
set "APPDATA=%~dp0Roaming"
set "LIBDISCORD_DATA_DIR=%~dp0Local\DiscordPhoenix"
if not exist "%~dp0Local\Sunbird\sunbird.exe" (
  echo Sunbird not found. Reinstall the second copy.
  pause
  exit /b 1
)
start "" "%~dp0Local\Sunbird\sunbird.exe"
exit /b 0
'@
Set-Content -Path (Join-Path $root 'launcher.cmd') -Value $cmd -Encoding ASCII

Write-Output "== shortcut =="
$ws = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut((Join-Path $dl 'Discord 2 (Sunbird).lnk'))
$lnk.TargetPath = Join-Path $root 'launcher.cmd'
$lnk.WorkingDirectory = $root
$lnk.IconLocation = (Join-Path $sun 'sunbird.exe') + ',0'
$lnk.Description = 'Discord Phoenix - second app, separate data'
$lnk.WindowStyle = 7
$lnk.Save()

Write-Output "== done =="
Get-ChildItem $root -Force | Select-Object Name,Length | Format-Table -AutoSize | Out-String
Get-ChildItem $local -Force | Select-Object Name | Format-Table -AutoSize | Out-String
Write-Output ("app exe: " + (Test-Path (Join-Path $app 'Discord.exe')))
Write-Output ("sunbird: " + (Test-Path (Join-Path $sun 'sunbird.exe')))
