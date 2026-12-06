Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class Win32Enum {
  public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr hWnd, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
}
"@
$target = 8368
$list = New-Object System.Collections.ArrayList
$cb = [Win32Enum+EnumWindowsProc]{
  param($h,$l)
  $pidOut = 0
  [void][Win32Enum]::GetWindowThreadProcessId($h, [ref]$pidOut)
  if ($pidOut -eq $target -and [Win32Enum]::IsWindowVisible($h)) {
    $sb = New-Object System.Text.StringBuilder 512
    [void][Win32Enum]::GetWindowTextW($h, $sb, 512)
    [void]$list.Add(("{0} | pid={1}" -f $sb.ToString(), $pidOut))
  }
  return $true
}
[void][Win32Enum]::EnumWindows($cb, [IntPtr]::Zero)
$list | Out-String -Width 300
