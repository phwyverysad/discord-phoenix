Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
public struct PROPERTYKEY { public Guid fmtid; public uint pid; }
[StructLayout(LayoutKind.Explicit)]
public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }

[ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IPropertyStore {
  int GetCount(out uint c);
  int GetAt(uint i, out PROPERTYKEY k);
  int GetValue(ref PROPERTYKEY k, out PROPVARIANT v);
  int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v);
  int Commit();
}

public class WinAum {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("shell32.dll")] public static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid iid, [MarshalAs(UnmanagedType.Interface)] out IPropertyStore store);

  public static string GetAum(IntPtr hwnd) {
    Guid iid = new Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99");
    IPropertyStore st;
    int hr = SHGetPropertyStoreForWindow(hwnd, ref iid, out st);
    if (hr != 0) return "store hr=" + hr;
    PROPERTYKEY key = new PROPERTYKEY();
    key.fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
    key.pid = 5;
    PROPVARIANT pv;
    hr = st.GetValue(ref key, out pv);
    if (hr != 0) return "get hr=" + hr;
    if (pv.vt == 31 && pv.p != IntPtr.Zero) return Marshal.PtrToStringUni(pv.p);
    return "vt=" + pv.vt;
  }
}
"@

$found = @{}
$cb = [WinAum+EnumProc]{
  param($h,$l)
  $pidOut = 0
  [void][WinAum]::GetWindowThreadProcessId($h, [ref]$pidOut)
  if ($pidOut -eq 8368 -or $pidOut -eq 18992) {
    if ([WinAum]::IsWindowVisible($h)) {
      $sb = New-Object System.Text.StringBuilder 512
      [void][WinAum]::GetWindowTextW($h, $sb, 512)
      $t = $sb.ToString()
      if ($t.Length -gt 0 -and -not $found.ContainsKey($h)) {
        $found[$h] = $true
        $aum = [WinAum]::GetAum($h)
        Write-Output ("pid={0} hwnd={1} aumid='{2}' title='{3}'" -f $pidOut, $h, $aum, $t)
      }
    }
  }
  return $true
}
[void][WinAum]::EnumWindows($cb, [IntPtr]::Zero)
