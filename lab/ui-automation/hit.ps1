param([int]$H=0,[int]$X=0,[int]$Y=0,[string]$Shot="h1",[int]$Post=0)
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;using System.Text;using System.Runtime.InteropServices;
public class HT {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct R{public int L,T,Rt,B;}
 [StructLayout(LayoutKind.Explicit,Size=40)] public struct KI2{
  [FieldOffset(0)] public uint type;
  [FieldOffset(8)] public ushort vk;
  [FieldOffset(10)] public ushort scan;
  [FieldOffset(12)] public uint flags;
  [FieldOffset(24)] public IntPtr ex; }
 [StructLayout(LayoutKind.Explicit,Size=40)] public struct MI2{
  [FieldOffset(0)] public uint type;
  [FieldOffset(8)] public int dx;
  [FieldOffset(12)] public int dy;
  [FieldOffset(20)] public uint flags;
  [FieldOffset(32)] public IntPtr ex; }
 [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p,EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr SetActiveWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool f);
 [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern uint SendInput(uint n,MI2[] i,int s);
 [DllImport("user32.dll")] public static extern uint SendInput(uint n,KI2[] i,int s);
 [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(P2 p);
 [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr h);
 [StructLayout(LayoutKind.Sequential)] public struct P2{public int X;public int Y;}
 public static int qx,qy; public static IntPtr hit=IntPtr.Zero; public static StringBuilder depth=new StringBuilder();
 public static bool Scan(IntPtr h,IntPtr l){
  R r; if(!IsWindowVisible(h)) return true;
  if(!GetWindowRect(h,out r)) return true;
  if(qx>=r.L&&qx<r.Rt&&qy>=r.T&&qy<r.B){ StringBuilder s=new StringBuilder(128); GetClassNameW(h,s,128);
   depth.Append(h+"["+s+"] "); hit=h; }
  return true; }
 public static string Deep(IntPtr top){
  IntPtr cur=top;
  for(int i=0;i<5;i++){ hit=IntPtr.Zero; EnumChildWindows(cur,Scan,IntPtr.Zero); if(hit==IntPtr.Zero) break; cur=hit; }
  return hit+" path="+depth; }
 public static string Front(IntPtr h){
  for(int i=0;i<10;i++){
   IntPtr fg=GetForegroundWindow(); if(fg==h) return "fgOK i="+i;
   uint fp; uint ft=GetWindowThreadProcessId(fg,out fp); uint mt=GetCurrentThreadId();
   bool att=AttachThreadInput(mt,ft,true);
   ShowWindow(h,9); BringWindowToTop(h); SetActiveWindow(h); SetForegroundWindow(h);
   if(att) AttachThreadInput(mt,ft,false);
   System.Threading.Thread.Sleep(200); }
  return "fgFAIL fg="+GetForegroundWindow(); }
 public static string Click(int x,int y){
  SetCursorPos(x,y); System.Threading.Thread.Sleep(120);
  MI2[] a=new MI2[2];
  a[0].type=0; a[0].flags=0x0002;
  a[1].type=0; a[1].flags=0x0004;
  uint n=SendInput(2,a,Marshal.SizeOf(typeof(MI2)));
  P2 p; p.X=x; p.Y=y;
  return "sendinput="+n+" under="+WindowFromPoint(p)+" err="+Marshal.GetLastWin32Error(); }
 public static string PostClick(IntPtr h,int x,int y){
  R r; GetWindowRect(h,out r);
  int cx=x-r.L, cy=y-r.T; IntPtr lp=(IntPtr)((cy<<16)|(cx&0xFFFF));
  PostMessageW(h,0x0200,IntPtr.Zero,lp);
  PostMessageW(h,0x0201,(IntPtr)1,lp);
  System.Threading.Thread.Sleep(80);
  PostMessageW(h,0x0202,IntPtr.Zero,lp);
  return "posted "+h+" client="+cx+","+cy; }
}
'@
[HT]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null
"deep: " + [HT]::Deep([IntPtr]$H)
$target=[HT]::hit
"front: " + [HT]::Front([IntPtr]$H)
"real: " + [HT]::Click($X,$Y)
if($Post -eq 1 -and $target -ne [IntPtr]::Zero){ "post: " + [HT]::PostClick($target,$X,$Y) }
Start-Sleep -Milliseconds 900
if($Shot -ne ""){
  "refront: " + [HT]::Front([IntPtr]$H)
  $bmp=New-Object System.Drawing.Bitmap 3072,1824
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3072,1824))
  $g.Dispose(); $bmp.Save("C:\tools\re-lab\$Shot.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "shot $Shot" }
