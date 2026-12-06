$ErrorActionPreference = 'Stop'
$app = 'C:\Users\woran\Downloads\71F7~1\Phoenix2\Local\DiscordPhoenix\app'

Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix2' } | ForEach-Object {
  Write-Output "stopping $($_.ProcessId)"
  Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 5

foreach ($f in 'Discord.exe.old','Discord.exe.old2') {
  $p = Join-Path $app $f
  if (Test-Path $p) {
    try { Remove-Item $p -Force; Write-Output "deleted $f" }
    catch { Write-Output ("cannot delete $f : " + $_.Exception.Message) }
  }
}

Start-Process -FilePath 'C:\Users\woran\Downloads\71F7~1\Phoenix2\launcher.cmd' -WindowStyle Hidden
Start-Sleep -Seconds 14

$proc = Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix2' } | Select-Object -First 1
Write-Output ("p2 pid: " + $proc.ProcessId)
if ($proc) {
  try {
    $m = (Get-Process -Id $proc.ProcessId).Modules | Where-Object { $_.ModuleName -eq 'phoenix.dll' } | Select-Object -First 1
    Write-Output ("phoenix: " + $m.FileName)
  } catch { Write-Output ("module err: " + $_.Exception.Message) }
}
Get-ChildItem $app -Filter 'Discord.exe*' | Select-Object Name,Length | Format-Table -AutoSize | Out-String
