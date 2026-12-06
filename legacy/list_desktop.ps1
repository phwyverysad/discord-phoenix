$ws = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath('Desktop')
Write-Output "desktop=$desktop"
Get-ChildItem $desktop -Filter *.lnk -Force | ForEach-Object {
  $s = $ws.CreateShortcut($_.FullName)
  Write-Output ("NAME : " + $_.Name)
  Write-Output ("  target : " + $s.TargetPath)
  Write-Output ("  args   : " + $s.Arguments)
  Write-Output ("  workdir: " + $s.WorkingDirectory)
  Write-Output ("  icon   : " + $s.IconLocation)
}
