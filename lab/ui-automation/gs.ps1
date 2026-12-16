param([string]$Needle="New Setup")
Add-Type -TypeDefinition @'
using System;using System.Text;using System.Runtime.InteropServices;
public class GS {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct R{public int L,T,Ri,B;}
 [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p,EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr h);
 public static void Aware(){ if(!SetProcessDpiAwarenessContext(new IntPtr(-4))) SetProcessDPIAware(); }
 public static string Hit(uint pid,string needle){
  var o=new StringBuilder();
  EnumWindows(new EP(delegate(IntPtr top,IntPtr x){
   uint p; GetWindowThreadProcessId(top,out p); if(p!=pid) return true;
   EnumChildWindows(top,new EP(delegate(IntPtr h,IntPtr y){
    var t=new StringBuilder(200); GetWindowTextW(h,t,200);
    if(t.ToString()!=needle) return true;
    var c=new StringBuilder(64); GetClassNameW(h,c,64);
    R r; GetWindowRect(h,out r);
    o.Append("HIT "+h+" parent="+GetParent(h)+" top="+top+" ["+c+"] "+r.L+","+r.T+" "+(r.Ri-r.L)+"x"+(r.B-r.T)+" vis="+IsWindowVisible(h)+" en="+IsWindowEnabled(h)+"\n");
    return true;}),IntPtr.Zero);
   return true;}),IntPtr.Zero);
  return o.ToString(); }
}
'@
[GS]::Aware()
$p=@(Get-Process OneDESIGN)[0]
"pid=" + $p.Id
$s=[GS]::Hit([uint32]$p.Id,$Needle)
if($s -eq ""){ "none" } else { $s }
