param([int]$H=0,[int]$On=1)
Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;
public class TP {
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int cx,int cy,uint f);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 public static string Go(IntPtr h,bool on){
  IntPtr after = on ? (IntPtr)(-1) : (IntPtr)(-2);
  SetWindowPos(h,after,0,0,0,0,0x0001|0x0002|0x0040); // NOSIZE|NOMOVE|SHOWWINDOW
  BringWindowToTop(h); SetForegroundWindow(h);
  System.Threading.Thread.Sleep(300);
  return "topmost="+on+" fg="+GetForegroundWindow()+" same="+(GetForegroundWindow()==h); }
}
'@
[TP]::Go([IntPtr]$H,($On -eq 1))
