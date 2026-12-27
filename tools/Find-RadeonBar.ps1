# Windows x64, read-only. Target size is supplied by the user, not inferred from PCI ID.
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateSet(512,1024,2048,4096,8192)][int]$TargetMiB)
$ErrorActionPreference = 'Stop'
if (![Environment]::Is64BitProcess) { throw 'Use 64-bit PowerShell.' }
. "$PSScriptRoot/ResourceList.ps1"
. "$PSScriptRoot/AddressPlan.ps1"

function Read-Property([string]$Id,[string]$Key) {
    $value = (Get-PnpDeviceProperty -InstanceId $Id -KeyName "DEVPKEY_Device_$Key").Data
    if (!$value) { throw "Missing $Key." }
    return $value
}
$cards = @(Get-PnpDevice -Class Display -PresentOnly | Where-Object {
    $_.InstanceId -like 'PCI\VEN_1002&DEV_67DF*'
})
if ($cards.Count -ne 1 -or $cards[0].Status -ne 'OK') { throw 'Need exactly one healthy AMD 1002:67DF display adapter.' }
$card = $cards[0].InstanceId
$parent = Read-Property $card 'Parent'
$root = Read-Property $parent 'Parent'
if ($parent -notlike 'PCI\*' -or $root -notmatch '^ACPI\\PNP0A0[38]\\') {
    throw 'Only one PCI bridge between GPU and ACPI root is supported.'
}
$names = @($root,$card,$parent | ForEach-Object { Read-Property $_ 'PDOName' })
if (($names | Sort-Object -Unique | Measure-Object).Count -ne 3) { throw 'Ambiguous device path.' }
$lines = & "$env:SystemRoot\System32\reg.exe" query 'HKLM\HARDWARE\RESOURCEMAP' /s
if ($LASTEXITCODE) { throw 'Cannot read resource map.' }
$map = Read-ResourceMap $lines $names[0] $names[1] $names[2]
$bars = @($map.GPU | Sort-Object Length -Descending)
if ($bars.Count -lt 2 -or $bars[1].Length -ne 2MB -or $bars[0].Length -notin 256MB,512MB,1GB,2GB,4GB,8GB) {
    throw 'Unrecognized GPU resources.'
}
$size = [long]$TargetMiB * 1MB
Write-Output ('Observed largest GPU range: {0} MiB at 0x{1:X}' -f ($bars[0].Length/1MB),$bars[0].Start)
if ($bars[0].Length -ge $size) {
    Write-Output 'Requested size already met or exceeded. No relocation proposed.'
    return
}
$plan = Find-BarWindow $map.Windows $map.Occupied $size $bars[1].Length
if (!$plan) { throw 'No aligned free range in the reported root windows. No fallback address.' }
Write-Output ('Candidate only: BAR0 0x{0:X}, BAR2 0x{1:X}, last byte 0x{2:X}' -f $plan.BAR0,$plan.BAR2,($plan.Limit-1))
Write-Output 'Windows snapshot only. Firmware routing and supported sizes are unverified. Do not program these addresses.'
