Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class Aum2 {
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode)]
  public static extern int GetApplicationUserModelId(IntPtr hProcess, ref uint appIdLength, StringBuilder appId);
  [DllImport("kernel32.dll")]
  public static extern bool CloseHandle(IntPtr h);
}
"@
foreach ($id in 8368,18992) {
  $h = [Aum2]::OpenProcess(0x1000, $false, $id)
  if ($h -eq [IntPtr]::Zero) { Write-Output "pid $id : open failed"; continue }
  $len = [uint32]512
  $sb = New-Object System.Text.StringBuilder 512
  $r = [Aum2]::GetApplicationUserModelId($h, [ref]$len, $sb)
  [void][Aum2]::CloseHandle($h)
  Write-Output ("pid {0} : rc={1} aumid='{2}'" -f $id, $r, $sb.ToString())
}
