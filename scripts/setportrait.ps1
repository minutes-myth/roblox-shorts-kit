# Rotate a monitor to portrait at a chosen (smaller) resolution: fewer pixels = Studio renders at 60 fps while recording.
# Usage: setportrait.ps1 -dev \\.\DISPLAY2 -w 1440 -h 2560 -orient 1   (orient 0 = landscape)
param([string]$dev = "\\.\DISPLAY2", [int]$w = 1440, [int]$h = 2560, [int]$orient = 1)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class Disp3 {
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)] public struct DEVMODE {
  [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName; public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra; public int dmFields;
  public int dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput; public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
  [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName; public short dmLogPixels; public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency,
  dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight; }
 [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
 [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, int flags, IntPtr lParam);
}
"@
$dm = New-Object Disp3+DEVMODE; $dm.dmSize = [Runtime.InteropServices.Marshal]::SizeOf($dm)
[Disp3]::EnumDisplaySettings($dev, -1, [ref]$dm) | Out-Null
$dm.dmPelsWidth = $w; $dm.dmPelsHeight = $h; $dm.dmDisplayOrientation = $orient
$dm.dmFields = 0x00080000 -bor 0x00100000 -bor 0x00000080
"result=" + [Disp3]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x01, [IntPtr]::Zero)
