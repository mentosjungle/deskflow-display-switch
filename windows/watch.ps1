# Watch the Deskflow log: when input leaves this computer, switch the monitor to the other computer's input.
# Usage:
#   watch.ps1 -Detect                 print this computer's current input value (run while the monitor shows this PC)
#   watch.ps1 -Target 0x11 -Test      send the switch command once and exit
#   watch.ps1 -Target 0x11            watch the log
param(
  [int]$Target,
  [string]$Log = "C:\Users\Public\deskflow.log",
  [switch]$Detect,
  [switch]$Test
)

Add-Type @"
using System; using System.Runtime.InteropServices;
public static class DDC {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  public struct PM { public IntPtr h; [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string d; }
  public delegate bool EnumProc(IntPtr m, IntPtr dc, IntPtr r, IntPtr p);
  [DllImport("user32.dll")] static extern bool EnumDisplayMonitors(IntPtr dc, IntPtr clip, EnumProc f, IntPtr p);
  [DllImport("dxva2.dll")] static extern bool GetNumberOfPhysicalMonitorsFromHMONITOR(IntPtr m, out uint n);
  [DllImport("dxva2.dll")] static extern bool GetPhysicalMonitorsFromHMONITOR(IntPtr m, uint n, [Out] PM[] a);
  [DllImport("dxva2.dll")] static extern bool SetVCPFeature(IntPtr h, byte code, uint v);
  [DllImport("dxva2.dll")] static extern bool GetVCPFeatureAndVCPFeatureReply(IntPtr h, byte code, IntPtr type, out uint cur, out uint max);
  [DllImport("dxva2.dll")] static extern bool DestroyPhysicalMonitors(uint n, PM[] a);

  // Run f on every physical monitor; the laptop panel has no DDC and simply fails.
  static int Each(Func<IntPtr, bool> f) {
    int ok = 0;
    EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, (m, dc, r, p) => {
      uint n;
      if (GetNumberOfPhysicalMonitorsFromHMONITOR(m, out n) && n > 0) {
        var a = new PM[n];
        if (GetPhysicalMonitorsFromHMONITOR(m, n, a)) {
          foreach (var x in a) if (f(x.h)) ok++;
          DestroyPhysicalMonitors(n, a);
        }
      }
      return true;
    }, IntPtr.Zero);
    return ok;
  }
  public static int Set(byte code, uint v) { return Each(h => SetVCPFeature(h, code, v)); }
  public static long Get(byte code) {
    long result = -1;
    Each(h => { uint c, mx; if (GetVCPFeatureAndVCPFeatureReply(h, code, IntPtr.Zero, out c, out mx)) { result = c; return true; } return false; });
    return result;
  }
}
"@

if ($Detect) {
  $v = [DDC]::Get(0x60)
  if ($v -lt 0) { Write-Host "Could not read the input source (monitor may not support DDC/CI)." }
  else { Write-Host ("This PC's input value: 0x{0:x2}  (use it when installing on the other computer)" -f $v) }
  exit
}
if (-not $PSBoundParameters.ContainsKey('Target')) { Write-Host "Missing -Target, e.g. -Target 0x11"; exit 1 }
if ($Test) { Write-Host "DDC sent to $([DDC]::Set(0x60, $Target)) monitor(s)"; exit }

while (-not (Test-Path $Log)) { Start-Sleep -Seconds 2 }  # at logon Deskflow may not have created the log yet
Write-Host "Watching $Log ..."
# Poll the file ourselves: Deskflow keeps it open, so Get-Content -Wait misses new lines.
$fs = [IO.File]::Open($Log, 'Open', 'Read', 'ReadWrite,Delete')
[void]$fs.Seek(0, 'End')
$sr = New-Object IO.StreamReader($fs)
while ($true) {
  if ($fs.Length -lt $fs.Position) { [void]$fs.Seek(0, 'Begin'); $sr.DiscardBufferedData() }  # log truncated
  $line = $sr.ReadLine()
  if ($line -eq $null) { Start-Sleep -Milliseconds 100; continue }
  if ($line -like "*leaving computer*") {
    $n = [DDC]::Set(0x60, $Target)
    Write-Host "$(Get-Date -f HH:mm:ss) left this PC, DDC sent to $n monitor(s)"
  }
}
