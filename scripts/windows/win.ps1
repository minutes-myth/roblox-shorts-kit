param([string]$match="Roblox Studio", [int]$w=0, [int]$h=0, [int]$x=0, [int]$y=0, [switch]$focus)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W { [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; } }
"@
$p = Get-Process | ? { $_.MainWindowTitle -like "*$match*" } | select -First 1
if (-not $p) { "NOWINDOW"; exit }
$hw = $p.MainWindowHandle
if ($w -gt 0) { [W]::ShowWindow($hw, 9) | Out-Null; [W]::SetWindowPos($hw, [IntPtr]::Zero, $x, $y, $w, $h, 0x0040) | Out-Null }
if ($focus) { [W]::ShowWindow($hw, 9) | Out-Null; [W]::SetForegroundWindow($hw) | Out-Null }
$r = New-Object W+RECT; [W]::GetWindowRect($hw, [ref]$r) | Out-Null
"$($p.MainWindowTitle) | $($r.L),$($r.T) -> $($r.R),$($r.B) size $($r.R-$r.L)x$($r.B-$r.T)"
