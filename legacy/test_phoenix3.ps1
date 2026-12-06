$root = 'C:\Users\woran\Downloads\71F7~1\Phoenix3'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "$root\Local\Sunbird\sunbird.exe"
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.EnvironmentVariables["LOCALAPPDATA"] = "$root\Local"
$psi.EnvironmentVariables["APPDATA"] = "$root\Roaming"
$psi.EnvironmentVariables["LIBDISCORD_DATA_DIR"] = "$root\Local\DiscordPhoenix"
$p = [System.Diagnostics.Process]::Start($psi)
$out = $p.StandardOutput.ReadToEnd()
$err = $p.StandardError.ReadToEnd()
$exited = $p.WaitForExit(20000)
Write-Output "exited=$exited code=$($p.ExitCode)"
Write-Output "--- stdout ---"
Write-Output $out
Write-Output "--- stderr ---"
Write-Output $err
Start-Sleep -Seconds 3
Write-Output "=== phoenix3 procs ==="
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object ProcessId,CommandLine | Format-List | Out-String
Write-Output "=== data dir ==="
Get-ChildItem "$root\Local\DiscordPhoenix" -Force | Select-Object Name,LastWriteTime | Format-Table -AutoSize | Out-String
