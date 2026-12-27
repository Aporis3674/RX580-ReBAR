# Read the largest PCI memory range Windows assigned to each matching adapter.
# No registry writes, firmware access, downloads or uploads.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
if (-not [Environment]::Is64BitProcess) { throw 'Use 64-bit Windows PowerShell.' }

function Get-LargestMemoryRange {
    param([byte[]]$Data)
    # One CM_FULL_RESOURCE_DESCRIPTOR, followed by 20-byte x64 descriptors.
    if ($Data.Length -lt 20 -or [BitConverter]::ToUInt32($Data, 0) -ne 1) {
        throw 'Unsupported resource list header.'
    }
    $count = [BitConverter]::ToUInt32($Data, 16)
    if ($count -gt (($Data.Length - 20) / 20)) { throw 'Truncated resource list.' }
    [long]$largest = 0
    for ($index = 0; $index -lt $count; $index++) {
        $offset = 20 + 20 * $index
        $kind = $Data[$offset]
        if ($kind -notin 3, 7) { continue }
        [long]$length = [BitConverter]::ToUInt32($Data, ($offset + 12))
        if ($kind -eq 7) {
            $flags = [BitConverter]::ToUInt16($Data, ($offset + 2))
            $shift = switch ($flags -band 0xE00) {
                512 { 8 }
                1024 { 16 }
                2048 { 32 }
                default { throw 'Unknown large memory descriptor.' }
            }
            $length = $length -shl $shift
        }
        if ($length -gt $largest) { $largest = $length }
    }
    if ($largest -le 0) { throw 'No memory range found.' }
    return $largest
}

$devices = @(Get-PnpDevice -Class Display -PresentOnly | Where-Object {
    $_.InstanceId -like 'PCI\VEN_1002&DEV_67DF*'
})
if (!$devices.Count) { throw 'No display adapter matching AMD 1002:67DF found.' }
foreach ($device in $devices) {
    $pdo = (Get-PnpDeviceProperty -InstanceId $device.InstanceId -KeyName DEVPKEY_Device_PDOName).Data
    if ($pdo -notmatch '^\\Device\\NTPNP_PCI[0-9A-F]+$') { throw 'Unexpected PCI device name.' }
    $key = 'HKLM\HARDWARE\RESOURCEMAP\PnP Manager\PnpManager'
    $raw = (& "$env:SystemRoot\System32\reg.exe" query $key /v "$pdo.Translated") -join ' '
    if ($LASTEXITCODE -ne 0 -or $raw -notmatch 'REG_RESOURCE_LIST\s+([0-9A-F]+)') {
        throw 'Windows did not return a readable PCI resource list.'
    }
    [byte[]]$bytes = [regex]::Matches($Matches[1], '..') | ForEach-Object {
        [Convert]::ToByte($_.Value, 16)
    }
    [pscustomobject]@{
        Adapter = $device.FriendlyName
        Status = $device.Status
        LargestMemoryRangeMiB = (Get-LargestMemoryRange $bytes) / 1MB
    }
}
