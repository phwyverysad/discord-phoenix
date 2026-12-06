$ErrorActionPreference = 'Stop'
$source = 'C:\Users\woran\Downloads\71F7~1\Phoenix2\Local\Sunbird\sunbird.exe'
$main   = "$env:LOCALAPPDATA\Sunbird"
$p3sun  = 'C:\Users\woran\Downloads\71F7~1\Phoenix3\Local\Sunbird'

Write-Output ("source exists: " + (Test-Path $source))
Write-Output ("main phoenix: " + (Test-Path "$main\phoenix.dll"))
Write-Output ("main version: " + (Test-Path "$main\version.txt"))

Write-Output "== restore sunbird.exe =="
Copy-Item $source "$main\sunbird.exe" -Force
Copy-Item $source "$p3sun\sunbird.exe" -Force
Write-Output ("main sunbird: " + (Test-Path "$main\sunbird.exe"))
Write-Output ("p3 sunbird: " + (Test-Path "$p3sun\sunbird.exe"))

Write-Output "== restore shortcuts =="
$ws = New-Object -ComObject WScript.Shell
$icon = "$env:LOCALAPPDATA\DiscordPhoenix\app\Discord.exe,0"
$defs = @(
  @{ Path = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Sunbird.lnk'); Args = ''; Desc = 'Discord with Sunbird' },
  @{ Path = (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Sunbird.lnk'); Args = ''; Desc = 'Discord with Sunbird' },
  @{ Path = (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Sunbird (access gate only).lnk'); Args = '--no-runtime'; Desc = 'Discord past the access gate, without plugins' }
)
foreach ($d in $defs) {
  $s = $ws.CreateShortcut($d.Path)
  $s.TargetPath = "$main\sunbird.exe"
  $s.Arguments = $d.Args
  $s.IconLocation = $icon
  $s.Description = $d.Desc
  $s.Save()
  Write-Output ("shortcut: " + $d.Path)
}

Write-Output "== launch Phoenix3 =="
Start-Process -FilePath 'C:\Users\woran\Downloads\71F7~1\Phoenix3\launcher.cmd' -WindowStyle Hidden
Start-Sleep -Seconds 12
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object ProcessId,CommandLine | Format-List | Out-String
$proc = Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object -First 1
if ($proc) {
  try { (Get-Process -Id $proc.ProcessId).Modules | Where-Object { $_.ModuleName -eq 'phoenix.dll' } | Select-Object ModuleName,FileName | Format-Table -AutoSize | Out-String } catch { "module check: $($_.Exception.Message)" }
}
Write-Output "== p3 data =="
Get-ChildItem 'C:\Users\woran\Downloads\71F7~1\Phoenix3\Local\DiscordPhoenix' -Force | Select-Object Name,LastWriteTime | Format-Table -AutoSize | Out-String
