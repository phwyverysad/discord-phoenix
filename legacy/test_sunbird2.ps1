$root = "C:\Users\woran\AppData\Local\Temp\phoenix2test"
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path "$root\Local\DiscordPhoenix","$root\Roaming" -Force | Out-Null
New-Item -ItemType Junction -Path "$root\Local\DiscordPhoenix\app" -Target "C:\Users\woran\AppData\Local\DiscordPhoenix\app" | Out-Null
Copy-Item "C:\Users\woran\AppData\Local\Sunbird" "$root\Local\Sunbird" -Recurse -Force
Write-Output "prepared"

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "$root\Local\Sunbird\sunbird.exe"
$psi.UseShellExecute = $false
$psi.EnvironmentVariables["LOCALAPPDATA"] = "$root\Local"
$psi.EnvironmentVariables["APPDATA"] = "$root\Roaming"
$psi.EnvironmentVariables["LIBDISCORD_DATA_DIR"] = "$root\Local\DiscordPhoenix"
$p = [System.Diagnostics.Process]::Start($psi)
Write-Output "sunbird pid=$($p.Id)"
Start-Sleep -Seconds 12
Write-Output "=== discord processes ==="
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Select-Object ProcessId,ParentProcessId,CommandLine | Format-List | Out-String
Write-Output "=== sunbird process ==="
Get-Process sunbird -ErrorAction SilentlyContinue | Select-Object Id,MainWindowTitle | Format-Table -AutoSize | Out-String
Write-Output "=== new root tree ==="
Get-ChildItem $root -Recurse -Depth 2 -Force -ErrorAction SilentlyContinue | Select-Object FullName | Format-Table -AutoSize | Out-String -Width 240
