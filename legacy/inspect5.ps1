$p = "$env:LOCALAPPDATA\DiscordPhoenix"
Write-Output "=== launcher.conf ==="
Get-Content "$p\sunbird\launcher.conf" -Raw -ErrorAction SilentlyContinue
Write-Output "=== locators.json ==="
Get-Content "$p\sunbird\locators.json" -Raw -ErrorAction SilentlyContinue
Write-Output "=== version.txt ==="
Get-Content "$env:LOCALAPPDATA\Sunbird\version.txt" -Raw -ErrorAction SilentlyContinue
Write-Output "=== accounts.json raw ==="
Get-Content "$p\accounts.json" -Raw -ErrorAction SilentlyContinue
Write-Output "=== instance sessions ==="
Get-ChildItem "$p\accounts\*\session.json" | ForEach-Object { Write-Output "--- $($_.FullName)"; Get-Content $_.FullName -Raw }
Write-Output "=== sunbird string flags ==="
$bytes = [System.IO.File]::ReadAllBytes("$p\..\Sunbird\sunbird.exe")
$ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
[regex]::Matches($ascii, '[\x20-\x7E]{6,}') | ForEach-Object { $_.Value } | Where-Object { $_ -match '(?i)instance|account|user-data|profile|multi|--|usage|help|discord' } | Select-Object -Unique -First 200 | Out-String -Width 200
