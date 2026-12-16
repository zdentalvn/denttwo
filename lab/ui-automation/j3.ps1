param([int]$Dlg=134772,[string]$Text="Setup01",[string]$Shot="j3",[int]$DoOk=0)
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;using System.Text;using System.Runtime.InteropServices;
public class NS {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct R{public int L,T,Ri,B;}
 [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p,EP cb,IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageW(IntPtr h,uint m,IntPtr w,string l);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 public static void Aware(){ if(!SetProcessDpiAwarenessContext(new IntPtr(-4))) SetProcessDPIAware(); }
 public static string Cls(IntPtr h){ var c=new StringBuilder(64); GetClassNameW(h,c,64); return c.ToString(); }
 public static string Txt(IntPtr h){ var c=new StringBuilder(256); GetWindowTextW(h,c,256); return c.ToString(); }
 public static IntPtr Find(IntPtr dlg,string cls){
  IntPtr f=IntPtr.Zero;
  EnumChildWindows(dlg,new EP(delegate(IntPtr h,IntPtr x){ if(f==IntPtr.Zero && IsWindowVisible(h) && Cls(h)==cls) f=h; return true;}),IntPtr.Zero);
  return f; }
 public static IntPtr FindTxt(IntPtr dlg,string t){
  IntPtr f=IntPtr.Zero;
  EnumChildWindows(dlg,new EP(delegate(IntPtr h,IntPtr x){ if(f==IntPtr.Zero && IsWindowVisible(h) && Txt(h)==t) f=h; return true;}),IntPtr.Zero);
  return f; }
 public static string Type(IntPtr e,string s){ IntPtr r=SendMessageW(e,0x000C,(IntPtr)64,s); System.Threading.Thread.Sleep(300); return "settext="+r+" readback='"+Txt(e)+"'"; }
 public static void ClickW(IntPtr h){ R r; GetWindowRect(h,out r);
  int x=r.L+(r.Ri-r.L)/2, y=r.T+(r.B-r.T)/2; SetCursorPos(x,y); System.Threading.Thread.Sleep(200);
  mouse_event(2,0,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(100); mouse_event(4,0,0,0,UIntPtr.Zero); }
}
'@ -ReferencedAssemblies System.Drawing
[NS]::Aware()
$d=[IntPtr]$Dlg
"fg=" + [NS]::Txt($d) + " cls=" + [NS]::Cls($d)
$e=[NS]::Find($d,"Edit")
"edit=$e"
"type " + [NS]::Type($e,$Text)
[NS]::BringWindowToTop($d) | Out-Null
[NS]::SetForegroundWindow($d) | Out-Null
Start-Sleep -Milliseconds 500
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g=[System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Left,$b.Top,0,0,$bmp.Size); $g.Dispose()
$bmp.Save("C:\tools\re-lab\$Shot.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"shot"
if($DoOk -eq 1){
  $ok=[NS]::FindTxt($d,"Ok")
  "okbtn=$ok"
  if($ok -ne 0){ [NS]::ClickW($ok); "clicked" }
}
