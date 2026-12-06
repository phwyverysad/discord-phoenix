$icon = "$env:LOCALAPPDATA\Sunbird\sunbird.exe,0"
$ws = New-Object -ComObject WScript.Shell
$lnks = @(
  'C:\Users\woran\Downloads\71F7~1\Discord 2 (Sunbird).lnk',
  'C:\Users\woran\OneDrive\Desktop\Discord 2 (Sunbird).lnk'
)
foreach ($p in $lnks) {
  if (-not (Test-Path $p)) { Write-Output "missing: $p"; continue }
  $s = $ws.CreateShortcut($p)
  $s.IconLocation = $icon
  $s.Save()
  $s2 = $ws.CreateShortcut($p)
  Write-Output ("{0} -> target={1} icon={2}" -f $p, $s2.TargetPath, $s2.IconLocation)
}
Write-Output ("icon source exists: " + (Test-Path "$env:LOCALAPPDATA\Sunbird\sunbird.exe"))
