$ws = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath('Desktop')
$dl = 'C:\Users\woran\Downloads\71F7~1'
$pairs = @(
  @{ Lnk = (Join-Path $dl 'Discord 2 (Sunbird).lnk'); Icon = "$dl\Phoenix2\Local\DiscordPhoenix\app\Discord.exe,0" },
  @{ Lnk = (Join-Path $desktop 'Discord 2 (Sunbird).lnk'); Icon = "$dl\Phoenix2\Local\DiscordPhoenix\app\Discord.exe,0" },
  @{ Lnk = (Join-Path $dl 'Discord 3 (Sunbird).lnk'); Icon = "$dl\Phoenix3\Local\DiscordPhoenix\app\Discord.exe,0" },
  @{ Lnk = (Join-Path $desktop 'Discord 3 (Sunbird).lnk'); Icon = "$dl\Phoenix3\Local\DiscordPhoenix\app\Discord.exe,0" }
)
foreach ($p in $pairs) {
  if (-not (Test-Path $p.Lnk)) { Write-Output ("missing " + $p.Lnk); continue }
  $s = $ws.CreateShortcut($p.Lnk)
  $s.IconLocation = $p.Icon
  $s.Save()
  Write-Output ((Split-Path $p.Lnk -Leaf) + " -> " + $s.IconLocation)
}
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class SR { [DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b); }
"@
[SR]::SHChangeNotify(0x08000000, 0x1000, [IntPtr]::Zero, [IntPtr]::Zero)
Write-Output "refreshed"
