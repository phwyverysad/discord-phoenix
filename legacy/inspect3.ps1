Write-Output "=== DiscordPhoenix tree (top 2 levels) ==="
Get-ChildItem "$env:LOCALAPPDATA\DiscordPhoenix" -Force | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
Get-ChildItem "$env:LOCALAPPDATA\DiscordPhoenix\app" -Force -ErrorAction SilentlyContinue | Select-Object Name,Length | Format-Table -AutoSize | Out-String

Write-Output "=== AppData Roaming ==="
Get-ChildItem "$env:APPDATA" -Directory -Force | Where-Object { $_.Name -match 'Discord|Sunbird|Phoenix' } | Select-Object FullName | Format-Table -AutoSize | Out-String
Write-Output "=== LocalAppData dirs ==="
Get-ChildItem "$env:LOCALAPPDATA" -Directory -Force | Where-Object { $_.Name -match 'Discord|Sunbird|Phoenix' } | Select-Object FullName | Format-Table -AutoSize | Out-String
Write-Output "=== Process cmdline ==="
Get-CimInstance Win32_Process -Filter "Name LIKE '%Discord%'" | Select-Object ProcessId,Name,CommandLine | Format-List | Out-String
Write-Output "=== Uninstall registry ==="
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'Discord|Sunbird|Phoenix' } | Select-Object DisplayName,DisplayVersion,InstallLocation,UninstallString | Format-List | Out-String
