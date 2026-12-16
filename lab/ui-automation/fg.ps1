param([string]$Shot="fg1",[int]$X=170,[int]$Y=389)
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;using System.Text;using System.Runtime.InteropServices;
public class FG {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct R{public int L,T,Ri,B;}
 [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr SetActiveWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern void keybd_event(byte vk,byte sc,uint f,UIntPtr e);
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool f);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
 public static void Aware(){ if(!SetProcessDpiAwarenessContext(new IntPtr(-4))) SetProcessDPIAware(); }
 public static IntPtr MainW(uint pid){ IntPtr f=IntPtr.Zero;
  EnumWindows(new EP(delegate(IntPtr h,IntPtr x){ uint p; GetWindowThreadProcessId(h,out p);
    if(p==pid){ var c=new StringBuilder(64); GetClassNameW(h,c,64); if(c.ToString()=="Autolign") f=h; }
    return true;}),IntPtr.Zero); return f; }
 public static string Force(IntPtr h){
  keybd_event(0x12,0x38,0,UIntPtr.Zero); System.Threading.Thread.Sleep(80); keybd_event(0x12,0x38,2,UIntPtr.Zero);
  System.Threading.Thread.Sleep(120);
  BringWindowToTop(h); SetForegroundWindow(h); SetActiveWindow(h);
  System.Threading.Thread.Sleep(400);
  IntPtr fg=GetForegroundWindow();
  return "fg="+fg+" ok="+(fg==h); }
 public static void Click(int x,int y){ SetCursorPos(x,y); System.Threading.Thread.Sleep(180); mouse_event(0x0002,0,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(90); mouse_event(0x0004,0,0,0,UIntPtr.Zero); }
}
'@
[FG]::Aware()
$p=@(Get-Process OneDESIGN)[0]
$m=[FG]::MainW([uint32]$p.Id)
"main=$m " + [FG]::Force($m)
Start-Sleep -Milliseconds 500
[FG]::Click($X,$Y)
Start-Sleep -Milliseconds 1800
"fg after=" + [FG]::GetForegroundWindow()
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g=[System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Left,$b.Top,0,0,$bmp.Size); $g.Dispose()
$bmp.Save("C:\tools\re-lab\$Shot.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"shot"

