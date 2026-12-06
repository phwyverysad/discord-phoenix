Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
public struct PROPERTYKEY2 { public Guid fmtid; public uint pid; }
[StructLayout(LayoutKind.Explicit)]
public struct PROPVARIANT2 { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }

[ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IPropertyStore2 {
  int GetCount(out uint c);
  int GetAt(uint i, out PROPERTYKEY2 k);
  int GetValue(ref PROPERTYKEY2 k, out PROPVARIANT2 v);
  int SetValue(ref PROPERTYKEY2 k, ref PROPVARIANT2 v);
  int Commit();
}

public class WinAum2 {
  public delegate bool EnumProc2(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc2 cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("shell32.dll")] public static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid iid, [MarshalAs(UnmanagedType.Interface)] out IPropertyStore2 store);

  public static string[] GetWindows() {
    var list = new List<string>();
    EnumWindows((h,l) => {
      uint pid; GetWindowThreadProcessId(h, out pid);
      if ((pid == 8368 || pid == 18992) && IsWindowVisible(h)) {
        var sb = new System.Text.StringBuilder(512);
        GetWindowTextW(h, sb, 512);
        if (sb.Length > 0) list.Add(pid + "|" + h.ToInt64() + "|" + sb.ToString());
      }
      return true;
    }, IntPtr.Zero);
    return list.ToArray();
  }

  public static string GetAum(IntPtr hwnd) {
    Guid iid = new Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99");
    IPropertyStore2 st;
    int hr = SHGetPropertyStoreForWindow(hwnd, ref iid, out st);
    if (hr != 0) return "store hr=" + hr;
    var key = new PROPERTYKEY2();
    key.fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
    key.pid = 5;
    PROPVARIANT2 pv;
    hr = st.GetValue(ref key, out pv);
    if (hr != 0) return "get hr=" + hr;
    if (pv.vt == 31 && pv.p != IntPtr.Zero) return Marshal.PtrToStringUni(pv.p);
    return "vt=" + pv.vt;
  }
}
"@
foreach ($w in [WinAum2]::GetWindows()) {
  $parts = $w.Split('|')
  $h = [IntPtr][long]$parts[1]
  $aum = [WinAum2]::GetAum($h)
  Write-Output ("pid={0} hwnd={1} aumid='{2}' title='{3}'" -f $parts[0], $parts[1], $aum, $parts[2])
}
