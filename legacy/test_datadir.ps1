$base = "C:\Users\woran\AppData\Local\Temp\dp2data"
Remove-Item $base -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $base -Force | Out-Null

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "C:\Users\woran\AppData\Local\DiscordPhoenix\app\Discord.exe"
$psi.Arguments = "--multi-instance"
$psi.UseShellExecute = $false
$psi.EnvironmentVariables["LIBDISCORD_DATA_DIR"] = $base
$p = [System.Diagnostics.Process]::Start($psi)
Write-Output "started pid=$($p.Id)"
Start-Sleep -Seconds 8
Write-Output "--- created at $base ---"
Get-ChildItem $base -Force -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Write-Output "stopped"
