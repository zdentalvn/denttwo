param([string]$Shot="sn5")
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;using System.Text;using System.Collections.Generic;using System.Runtime.InteropServices;
public class SN5 {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct R{public int L,T,Ri,B;}
 [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetWindowDC(IntPtr h);
 [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h,IntPtr dc);
 [DllImport("gdi32.dll")] public static extern bool BitBlt(IntPtr d,int x,int y,int w,int h,IntPtr s,int sx,int sy,uint rop);
 public static string Aware(){ bool a=SetProcessDpiAwarenessContext(new IntPtr(-4)); if(!a) a=SetProcessDPIAware(); return a?"aware":"unaware"; }
 public static List<IntPtr> Tops(uint pid){ var l=new List<IntPtr>();
  EnumWindows(new EP(delegate(IntPtr h,IntPtr x){ uint p; GetWindowThreadProcessId(h,out p); if(p==pid) l.Add(h); return true;}),IntPtr.Zero); return l; }
 public static IntPtr MainW(uint pid){ IntPtr f=IntPtr.Zero;
  foreach(IntPtr h in Tops(pid)){ var c=new StringBuilder(64); GetClassNameW(h,c,64); if(c.ToString()=="Autolign"){ f=h; break; } } return f; }
 public static string Paint(IntPtr dst,IntPtr src,int dx,int dy,int w,int h){
  IntPtr s=GetWindowDC(src); bool ok=BitBlt(dst,dx,dy,w,h,s,0,0,0x00CC0020); ReleaseDC(src,s); return ok?"ok":"fail"; }
}
'@
$aware=[SN5]::Aware()
$p=@(Get-Process OneDESIGN)[0]
$id=[uint32]$p.Id
$m=[SN5]::MainW($id)
$mr=New-Object SN5+R; [SN5]::GetWindowRect($m,[ref]$mr)|Out-Null
$w=$mr.Ri-$mr.L; $h=$mr.B-$mr.T
$bmp=New-Object System.Drawing.Bitmap($w,$h)
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::FromArgb(255,30,30,30))
$dc=$g.GetHdc()
[SN5]::Paint($dc,$m,0,0,$w,$h)|Out-Null
$list=@()
foreach($hw in [SN5]::Tops($id)){
  if($hw -eq $m){ continue }
  if(-not [SN5]::IsWindowVisible($hw)){ continue }
  $r=New-Object SN5+R; [SN5]::GetWindowRect($hw,[ref]$r)|Out-Null
  $ww=$r.Ri-$r.L; $hh=$r.B-$r.T
  if($ww -lt 2 -or $hh -lt 2){ continue }
  $list += ,@($hw,($r.L-$mr.L),($r.T-$mr.T),$ww,$hh)
}
for($i=$list.Count-1;$i -ge 0;$i--){
  $e=$list[$i]
  [SN5]::Paint($dc,[IntPtr]$e[0],$e[1],$e[2],$e[3],$e[4])|Out-Null
}
$g.ReleaseHdc($dc); $g.Dispose()
$bmp.Save("C:\tools\re-lab\$Shot.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"$aware main=${w}x${h} wins=$($list.Count)"
