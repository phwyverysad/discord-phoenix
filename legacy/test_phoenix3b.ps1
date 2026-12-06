$root = 'C:\Users\woran\Downloads\71F7~1\Phoenix3'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "$root\Local\Sunbird\sunbird.exe"
$psi.UseShellExecute = $false
$psi.EnvironmentVariables["LOCALAPPDATA"] = "$root\Local"
$psi.EnvironmentVariables["APPDATA"] = "$root\Roaming"
$psi.EnvironmentVariables["LIBDISCORD_DATA_DIR"] = "$root\Local\DiscordPhoenix"
$p = [System.Diagnostics.Process]::Start($psi)
Write-Output "sunbird pid=$($p.Id)"
Start-Sleep -Seconds 10
Write-Output "sunbird exited=$($p.HasExited)"
Write-Output "=== phoenix3 procs ==="
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object ProcessId,CommandLine | Format-List | Out-String
Write-Output "=== data dir ==="
Get-ChildItem "$root\Local\DiscordPhoenix" -Force | Select-Object Name,LastWriteTime | Format-Table -AutoSize | Out-String
