param(
  [string]$PrinterA = "Foil Print",
  [string]$PrinterB = "Canon iX6800 series"
)
function Get-DevMode([string]$name){
  $p = "HKLM:\SYSTEM\CurrentControlSet\Control\Print\Printers\$name"
  $bytes = [byte[]](Get-ItemProperty -Path $p -Name "Default DevMode" -ErrorAction Stop)."Default DevMode"
  $dmDeviceName = [System.Text.Encoding]::Unicode.GetString($bytes[0..63]).TrimEnd([char]0)
  [pscustomobject]@{
    Name=$name; Len=$bytes.Length
    dmSize     = [BitConverter]::ToUInt16($bytes,68)
    dmDriverExtra=[BitConverter]::ToUInt16($bytes,70)
    dmFields   = ('0x{0:X8}' -f [BitConverter]::ToUInt32($bytes,72))
    Orientation= [BitConverter]::ToInt16($bytes,76)
    PaperSize  = [BitConverter]::ToInt16($bytes,78)
    Scale      = [BitConverter]::ToInt16($bytes,84)
    DefaultSource=[BitConverter]::ToInt16($bytes,88)
    PrintQuality=[BitConverter]::ToInt16($bytes,90)
    Color      = [BitConverter]::ToInt16($bytes,92)
    Device     = $dmDeviceName
    Bytes      = $bytes
  }
}
$A = Get-DevMode $PrinterA
$B = Get-DevMode $PrinterB
"A=== $($A.Name)"
$A | Select-Object Name,Len,dmSize,dmDriverExtra,dmFields,Orientation,PaperSize,Scale,DefaultSource,PrintQuality,Color,Device | Format-List
"B=== $($B.Name)"
$B | Select-Object Name,Len,dmSize,dmDriverExtra,dmFields,Orientation,PaperSize,Scale,DefaultSource,PrintQuality,Color,Device | Format-List

$ba=$A.Bytes; $bb=$B.Bytes
$hdrend = $A.dmSize
"--- DIFF (A vs B), header region ends at offset $hdrend ---"
$diffs = 0
for($i=0; $i -lt [Math]::Min($ba.Length,$bb.Length); $i++){
  if($ba[$i] -ne $bb[$i]){
    $region = if($i -lt $hdrend){"HDR"}else{"PRIV"}
    "{0,-4} {1,4} (0x{1:X3})  A={2,3}(0x{2:X2})  B={3,3}(0x{3:X2})" -f $region,$i,$ba[$i],$bb[$i]
    $diffs++
  }
}
"DIFF COUNT: $diffs"
