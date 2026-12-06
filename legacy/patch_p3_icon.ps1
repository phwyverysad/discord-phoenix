$ErrorActionPreference = 'Stop'
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | ForEach-Object {
  Write-Output "stopping $($_.ProcessId)"
  Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 3
$exe = 'C:\Users\woran\Downloads\71F7~1\Phoenix3\Local\DiscordPhoenix\app\Discord.exe'
python -I 'C:\Users\woran\AppData\Local\Claude-3p\scratch-workspaces\d3e02fdd-af7b-46c2-8e3c-3854a8b248aa\00000000-0000-4000-8000-000000000001\scratch-2026-12-06-7acb97\recolor_png2.py' $exe 0.08
Write-Output "patched"
Start-Process -FilePath 'C:\Users\woran\Downloads\71F7~1\Phoenix3\launcher.cmd' -WindowStyle Hidden
Start-Sleep -Seconds 14
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object ProcessId | Format-Table -AutoSize | Out-String
