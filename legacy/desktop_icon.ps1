$src = 'C:\Users\woran\Downloads\71F7~1\Discord 2 (Sunbird).lnk'
$desktop = [Environment]::GetFolderPath('Desktop')
$dst = Join-Path $desktop 'Discord 2 (Sunbird).lnk'
Copy-Item $src $dst -Force
$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut($dst)
$s.WorkingDirectory = 'C:\Users\woran\Downloads\71F7~1\Phoenix2'
$s.Save()
Write-Output "desktop=$desktop"
Write-Output "created=$(Test-Path $dst)"
$s2 = $ws.CreateShortcut($dst)
Write-Output "target=$($s2.TargetPath)"
Write-Output "icon=$($s2.IconLocation)"
