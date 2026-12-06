Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class Aum {
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("shell32.dll", CharSet=CharSet.Unicode)]
  public static extern int GetApplicationUserModelId(IntPtr hProcess, ref uint len, StringBuilder appId);
  [DllImport("kernel32.dll")]
  public static extern bool CloseHandle(IntPtr h);
}
"@
foreach ($id in 8368,18992) {
  $h = [Aum]::OpenProcess(0x1000, $false, $id)
  if ($h -eq [IntPtr]::Zero) { Write-Output "pid $id : open failed"; continue }
  $len = 512
  $sb = New-Object System.Text.StringBuilder 512
  $r = [Aum]::GetApplicationUserModelId($h, [ref]$len, $sb)
  [void][Aum]::CloseHandle($h)
  Write-Output ("pid {0} : rc={1} aumid='{2}'" -f $id, $r, $sb.ToString())
}
