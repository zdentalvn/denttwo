param([long]$Hwnd)
Add-Type -TypeDefinition @'
using System;using System.Text;using System.Runtime.InteropServices;
public class KD {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct R{public int L,T,Ri,B;}
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p,EP cb,IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageW(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 public static string All(IntPtr root){ var o=new StringBuilder();
  EnumChildWindows(root,new EP(delegate(IntPtr h,IntPtr l){
   var c=new StringBuilder(128); GetClassNameW(h,c,128);
   var t=new StringBuilder(1024); GetWindowTextW(h,t,1024);
   R r; GetWindowRect(h,out r);
   int w=r.Ri-r.L, hh=r.B-r.T;
   o.Append("["+c+"] \""+t+"\" "+r.L+","+r.T+" "+w+"x"+hh+(IsWindowVisible(h)?" vis":" hid")+"\n");
   return true;}),IntPtr.Zero);
  return o.ToString(); }
}
'@
[KD]::All([IntPtr]$Hwnd)
