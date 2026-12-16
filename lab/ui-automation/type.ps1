param([string]$Text="Setup03")
Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;
public class TY {
 [StructLayout(LayoutKind.Explicit,Size=40)] public struct KI2{
  [FieldOffset(0)] public uint type;
  [FieldOffset(8)] public ushort vk;
  [FieldOffset(10)] public ushort scan;
  [FieldOffset(12)] public uint flags;
  [FieldOffset(24)] public IntPtr ex; }
 [DllImport("user32.dll")] public static extern uint SendInput(uint n,KI2[] i,int s);
 public static uint Uni(string s){
  uint c=0;
  foreach(char ch in s){
   KI2[] a=new KI2[2];
   a[0].type=1; a[0].vk=0; a[0].scan=ch; a[0].flags=0x0004;
   a[1].type=1; a[1].vk=0; a[1].scan=ch; a[1].flags=0x0004|0x0002;
   c+=SendInput(2,a,Marshal.SizeOf(typeof(KI2)));
   System.Threading.Thread.Sleep(40); }
  return c; }
}
'@
"sent=" + [TY]::Uni($Text)
