$k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-ItemProperty $k -Name TaskbarGlomLevel -Value 2 -Type DWord
Set-ItemProperty $k -Name MMTaskbarGlomLevel -Value 2 -Type DWord
Write-Output ("TaskbarGlomLevel=" + (Get-ItemProperty $k).TaskbarGlomLevel)
Write-Output ("MMTaskbarGlomLevel=" + (Get-ItemProperty $k).MMTaskbarGlomLevel)

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class SettingsBroadcast {
  [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, UIntPtr wParam, string lParam, uint flags, uint timeout, out UIntPtr result);
}
"@
$r = [UIntPtr]::Zero
[void][SettingsBroadcast]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, "TraySettings", 2, 3000, [ref]$r)
Write-Output "broadcast sent"
