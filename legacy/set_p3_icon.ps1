$ErrorActionPreference = 'Stop'
$p3 = 'C:\Users\woran\Downloads\71F7~1\Phoenix3\Local\DiscordPhoenix'
$prefs = "$p3\device_prefs.json"

Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | ForEach-Object {
  Write-Output "stopping $($_.ProcessId)"
  Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 3

$mainPrefs = Get-Content "$env:LOCALAPPDATA\DiscordPhoenix\device_prefs.json" -Raw | ConvertFrom-Json
$appearance = $mainPrefs.'desktop.appearance' -replace 'HexagonIcon','SunsetIcon'
Write-Output "appearance set: $appearance"

$j = Get-Content $prefs -Raw | ConvertFrom-Json
$j | Add-Member -NotePropertyName 'desktop.appearance' -NotePropertyValue $appearance -Force
$out = $j | ConvertTo-Json -Depth 30
[System.IO.File]::WriteAllText($prefs, $out, (New-Object System.Text.UTF8Encoding($false)))
Write-Output "prefs written"

Start-Process -FilePath 'C:\Users\woran\Downloads\71F7~1\Phoenix3\launcher.cmd' -WindowStyle Hidden
Start-Sleep -Seconds 12
Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" | Where-Object { $_.CommandLine -match 'Phoenix3' } | Select-Object ProcessId | Format-Table -AutoSize | Out-String
$check = Get-Content $prefs -Raw | ConvertFrom-Json
Write-Output ("app_icon now: " + (($check.'desktop.appearance' | ConvertFrom-Json).app_icon))
