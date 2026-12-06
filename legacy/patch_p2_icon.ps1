$ErrorActionPreference = 'Stop'
$app = 'C:\Users\woran\Downloads\71F7~1\Phoenix2\Local\DiscordPhoenix\app'
$exe = Join-Path $app 'Discord.exe'
$tmp = 'C:\Users\woran\AppData\Local\Claude-3p\scratch-workspaces\d3e02fdd-af7b-46c2-8e3c-3854a8b248aa\00000000-0000-4000-8000-000000000001\scratch-2026-12-06-7acb97\p2_blue.exe'

Write-Output "copying exe..."
Copy-Item $exe $tmp -Force
python -I 'C:\Users\woran\AppData\Local\Claude-3p\scratch-workspaces\d3e02fdd-af7b-46c2-8e3c-3854a8b248aa\00000000-0000-4000-8000-000000000001\scratch-2026-12-06-7acb97\recolor_png2.py' $tmp 0.55
Write-Output "patched temp"

$p = Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix2' }
Write-Output ("p2 running: " + [bool]$p)
try {
  Rename-Item $exe 'Discord.exe.old' -Force
  Write-Output "renamed running exe"
  Move-Item $tmp $exe -Force
  Write-Output "placed patched exe"
} catch {
  Write-Output ("rename failed: " + $_.Exception.Message)
  Remove-Item $tmp -Force -ErrorAction SilentlyContinue
}
Write-Output ("new exe: " + (Test-Path $exe))
Write-Output ("old exe: " + (Test-Path (Join-Path $app 'Discord.exe.old')))
