$root = "$env:LOCALAPPDATA\DiscordPhoenix"
Write-Output "=== sunbird dir ==="
Get-ChildItem "$root\sunbird" -Recurse -Force -ErrorAction SilentlyContinue | Select-Object FullName,Length | Format-Table -AutoSize | Out-String
Write-Output "=== accounts dir ==="
Get-ChildItem "$root\accounts" -Recurse -Force -ErrorAction SilentlyContinue | Select-Object FullName,Length | Format-Table -AutoSize | Out-String
Write-Output "=== modules dir (top) ==="
Get-ChildItem "$root\app\modules" -Force -ErrorAction SilentlyContinue | Select-Object Name,Length | Format-Table -AutoSize | Out-String
Write-Output "=== app.port ==="
Get-Content "$root\app.port" -ErrorAction SilentlyContinue
Write-Output "=== sunbird localappdata ==="
Get-ChildItem "$env:LOCALAPPDATA\Sunbird" -Recurse -Force -ErrorAction SilentlyContinue | Select-Object FullName,Length | Format-Table -AutoSize | Out-String
Write-Output "=== accounts.json (names only) ==="
try { $j = Get-Content "$root\accounts.json" -Raw | ConvertFrom-Json; $j | ForEach-Object { $_ | Select-Object * -ExcludeProperty token,accessToken,refreshToken | Format-List | Out-String } } catch { Write-Output $_.Exception.Message }
Write-Output "=== session.json ==="
Get-Content "$root\session.json" -Raw -ErrorAction SilentlyContinue
