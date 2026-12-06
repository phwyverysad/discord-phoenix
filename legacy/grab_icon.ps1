param([int]$TargetPid, [string]$OutFile)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class IconGrab {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr GetClassLongPtr(IntPtr h, int idx);
}
"@
$script:hwnd = [IntPtr]::Zero
$cb = [IconGrab+EnumProc]{
  param($h,$l)
  $p = 0
  [void][IconGrab]::GetWindowThreadProcessId($h, [ref]$p)
  if ($p -eq $TargetPid -and [IconGrab]::IsWindowVisible($h)) {
    $sb = New-Object System.Text.StringBuilder 512
    [void][IconGrab]::GetWindowTextW($h, $sb, 512)
    if ($sb.Length -gt 0) { $script:hwnd = $h; return $false }
  }
  return $true
}
[void][IconGrab]::EnumWindows($cb, [IntPtr]::Zero)
Write-Output "hwnd=$script:hwnd"
if ($script:hwnd -eq [IntPtr]::Zero) { exit }
$hicon = [IconGrab]::SendMessage($script:hwnd, 0x7F, [IntPtr]1, [IntPtr]::Zero)
Write-Output "WM_GETICON big=$hicon"
if ($hicon -eq [IntPtr]::Zero) {
  $hicon = [IconGrab]::GetClassLongPtr($script:hwnd, -14)
  Write-Output "class big=$hicon"
}
if ($hicon -eq [IntPtr]::Zero) {
  $hicon = [IconGrab]::SendMessage($script:hwnd, 0x7F, [IntPtr]0, [IntPtr]::Zero)
  Write-Output "WM_GETICON small=$hicon"
}
if ($hicon -ne [IntPtr]::Zero) {
  $ico = [System.Drawing.Icon]::FromHandle($hicon)
  $bmp = $ico.ToBitmap()
  $bmp.Save($OutFile, [System.Drawing.Imaging.ImageFormat]::Png)
  Write-Output ("saved " + $OutFile + " " + $bmp.Width + "x" + $bmp.Height)
} else {
  Write-Output "no icon handle"
}
