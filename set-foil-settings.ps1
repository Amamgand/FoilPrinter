param(
  [string]$PrinterName = "Foil Print",
  [string]$OutDir = "C:\Users\yoda\foil-print"
)
$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class WinSpool {
  [DllImport("winspool.drv", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern bool OpenPrinter(string pPrinterName, out IntPtr phPrinter, IntPtr pDefault);
  [DllImport("winspool.drv", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern bool ClosePrinter(IntPtr hPrinter);
  [DllImport("winspool.drv", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern int DocumentProperties(IntPtr hWnd, IntPtr hPrinter, string pDeviceName, IntPtr pDevModeOutput, IntPtr pDevModeInput, uint fMode);
  [DllImport("winspool.drv", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern bool GetPrinter(IntPtr hPrinter, uint Level, IntPtr pPrinter, uint cbBuf, out uint pcbNeeded);
  [DllImport("winspool.drv", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern bool SetPrinter(IntPtr hPrinter, uint Level, IntPtr pPrinter, uint Command);
}
"@

$DM_IN_BUFFER  = 0x1
$DM_OUT_BUFFER = 0x2
$DM_IN_PROMPT  = 0x4
$IDOK = 1

$h = [IntPtr]::Zero
if (-not [WinSpool]::OpenPrinter($PrinterName, [ref]$h, [IntPtr]::Zero)) {
  throw "OpenPrinter failed for '$PrinterName' (win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))"
}

try {
  # --- fetch current PRINTER_INFO_2 (contains pointer to the queue's DEVMODE) ---
  $needed = 0
  [WinSpool]::GetPrinter($h, 2, [IntPtr]::Zero, 0, [ref]$needed) | Out-Null
  $pi2 = [Runtime.InteropServices.Marshal]::AllocHGlobal([int]$needed)
  try {
    if (-not [WinSpool]::GetPrinter($h, 2, $pi2, $needed, [ref]$needed)) { throw "GetPrinter failed" }

    # pDevMode pointer offset in PRINTER_INFO_2 on x64 = 56 (7 pointers)
    $pDevMode = [Runtime.InteropServices.Marshal]::ReadIntPtr($pi2, 56)
    $dmSize  = [int][Runtime.InteropServices.Marshal]::ReadInt16($pDevMode, 68)
    $dmExtra = [int][Runtime.InteropServices.Marshal]::ReadInt16($pDevMode, 70)
    $len = $dmSize + $dmExtra
    if ($dmSize -ne 220) { throw "Unexpected dmSize=$dmSize (expected 220) - pDevMode offset likely wrong on this arch" }

    $baseline = New-Object byte[] $len
    [Runtime.InteropServices.Marshal]::Copy($pDevMode, $baseline, 0, $len)

    $buf = [Runtime.InteropServices.Marshal]::AllocHGlobal($len)
    [Runtime.InteropServices.Marshal]::Copy($baseline, 0, $buf, $len)

    Write-Host ""
    Write-Host "Opening Canon Printing Preferences for '$PrinterName'..."
    Write-Host "Set these, then click OK (Cancel = no change):"
    Write-Host "  1) Main tab - Media Type   : Photo Paper Pro  (or Glossy Photo Paper)"
    Write-Host "  2) Main tab - Print Quality: High"
    Write-Host "  3) Main tab - Grayscale Printing : ON (tick box)"
    Write-Host "  4) Color Options tab - ICM : OFF"
    Write-Host "  5) Page Setup tab - Scale 100%, Mirror OFF"
    Write-Host ""

    $ret = [WinSpool]::DocumentProperties([IntPtr]::Zero, $h, $PrinterName, $buf, $buf,
                                          ($DM_IN_BUFFER -bor $DM_OUT_BUFFER -bor $DM_IN_PROMPT))
    if ($ret -ne $IDOK) { Write-Host "Dialog cancelled - no changes made."; return }

    $new = New-Object byte[] $len
    [Runtime.InteropServices.Marshal]::Copy($buf, $new, 0, $len)

    "`n--- CHANGED DEVMODE BYTES (offset: before -> after) ---"
    $diffs = 0
    for ($i = 0; $i -lt $len; $i++) {
      if ($baseline[$i] -ne $new[$i]) {
        "{0,4} (0x{0:X3})  {1,3}(0x{1:X2}) -> {2,3}(0x{2:X2})" -f $i, $baseline[$i], $new[$i]
        $diffs++
      }
    }
    "Changed bytes: $diffs"

    # --- persist the captured DEVMODE into the queue via SetPrinter ---
    [Runtime.InteropServices.Marshal]::WriteIntPtr($pi2, 56, $buf)
    if (-not [WinSpool]::SetPrinter($h, 2, $pi2, 0)) {
      $code = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
      Write-Host "`nSetPrinter FAILED (win32 error $code) - run as administrator."
    } else {
      Write-Host "`nSaved to queue '$PrinterName'. New jobs on it will use these settings."
      [System.IO.File]::WriteAllBytes((Join-Path $OutDir "foil-baseline.devmode"), $baseline)
      [System.IO.File]::WriteAllBytes((Join-Path $OutDir "foil-settings.devmode"), $new)
      Write-Host "Backup: $(Join-Path $OutDir 'foil-baseline.devmode')"
      Write-Host "Active: $(Join-Path $OutDir 'foil-settings.devmode')"
    }
  } finally {
    [Runtime.InteropServices.Marshal]::FreeHGlobal($pi2)
  }
} finally {
  [WinSpool]::ClosePrinter($h) | Out-Null
}
