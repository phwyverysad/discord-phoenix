$base = "C:\Users\woran\AppData\Local\Temp\dp2test"
Remove-Item $base -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path "$base\Local","$base\Roaming" -Force | Out-Null

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "C:\Users\woran\AppData\Local\DiscordPhoenix\app\Discord.exe"
$psi.Arguments = "--multi-instance"
$psi.UseShellExecute = $false
$psi.EnvironmentVariables["LOCALAPPDATA"] = "$base\Local"
$psi.EnvironmentVariables["APPDATA"] = "$base\Roaming"
$p = [System.Diagnostics.Process]::Start($psi)
Write-Output "started pid=$($p.Id)"
Start-Sleep -Seconds 10
Write-Output "--- tree ---"
Get-ChildItem $base -Recurse -Depth 2 -Force -ErrorAction SilentlyContinue | Select-Object FullName | Format-Table -AutoSize | Out-String -Width 200
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Write-Output "stopped"
