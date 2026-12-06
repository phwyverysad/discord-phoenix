$root = 'C:\Users\woran\Downloads\71F7~1\Phoenix3'
Copy-Item "$env:LOCALAPPDATA\Sunbird\sunbird.exe" "$root\Local\Sunbird\sunbird.exe" -Force
Write-Output ("exists: " + (Test-Path "$root\Local\Sunbird\sunbird.exe"))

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
Write-Output ("sunbird exe still there: " + (Test-Path "$root\Local\Sunbird\sunbird.exe"))
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object ProcessId,CommandLine | Format-List | Out-String
Get-ChildItem "$root\Local\DiscordPhoenix" -Force | Select-Object Name | Format-Table -AutoSize | Out-String
