# Rotate DISPLAY1 for recording. Usage: display.ps1 -mode portrait | landscape | show
param([string]$mode = "show", [string]$dev = "\\.\DISPLAY1")
Add-Type @"
using System; using System.Runtime.InteropServices;
public class Disp {
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)] public struct DEVMODE {
  [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName; public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra; public int dmFields;
  public int dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput; public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
  [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName; public short dmLogPixels; public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency,
  dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight; }
 [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
 [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, int flags, IntPtr lParam);
}
"@
$dm = New-Object Disp+DEVMODE; $dm.dmSize = [Runtime.InteropServices.Marshal]::SizeOf($dm)
[Disp]::EnumDisplaySettings($dev, -1, [ref]$dm) | Out-Null
if ($mode -eq "show") { "$dev $($dm.dmPelsWidth)x$($dm.dmPelsHeight) orient=$($dm.dmDisplayOrientation)"; exit }
if ($mode -eq "portrait") { $dm.dmPelsWidth = 1800; $dm.dmPelsHeight = 3200; $dm.dmDisplayOrientation = 1 }
else { $dm.dmPelsWidth = 1920; $dm.dmPelsHeight = 1080; $dm.dmDisplayOrientation = 0 }
$dm.dmFields = 0x00080000 -bor 0x00100000 -bor 0x00000080   # PELSWIDTH | PELSHEIGHT | DISPLAYORIENTATION
$r = [Disp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x01, [IntPtr]::Zero)  # CDS_UPDATEREGISTRY
"result=$r (0 = ok)"
