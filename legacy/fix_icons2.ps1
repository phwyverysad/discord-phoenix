$icon = "$env:LOCALAPPDATA\DiscordPhoenix\app\Discord.exe,0"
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
  Write-Output ("{0} icon={1}" -f (Split-Path $p -Leaf), $s2.IconLocation)
}
