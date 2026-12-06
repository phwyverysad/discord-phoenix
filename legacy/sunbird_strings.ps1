$bytes = [System.IO.File]::ReadAllBytes("$env:LOCALAPPDATA\Sunbird\sunbird.exe")
$ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
$out = [regex]::Matches($ascii, '[\x20-\x7E]{4,}') | ForEach-Object { $_.Value }
$out | Set-Content -Path "C:\Users\woran\AppData\Local\Claude-3p\scratch-workspaces\d3e02fdd-af7b-46c2-8e3c-3854a8b248aa\00000000-0000-4000-8000-000000000001\scratch-2026-12-06-7acb97\sunbird_strings.txt" -Encoding UTF8
Write-Output "$($out.Count) strings written"
