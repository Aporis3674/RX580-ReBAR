# Read the largest PCI memory range Windows assigned to each matching adapter.
# No registry writes, firmware access, downloads or uploads.
[CmdletBinding()]
param([switch]$IncludeDriver)

$ErrorActionPreference = 'Stop'
if (-not [Environment]::Is64BitProcess) { throw 'Use 64-bit Windows PowerShell.' }

. "$PSScriptRoot/ResourceList.ps1"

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
    $result = [ordered]@{
        Adapter = $device.FriendlyName
        Status = $device.Status
        LargestMemoryRangeMiB = (Get-LargestMemoryRange $bytes) / 1MB
    }
    if ($IncludeDriver) {
        $result.DriverVersion = 'unknown'
        try {
            $version = (Get-PnpDeviceProperty -InstanceId $device.InstanceId -KeyName DEVPKEY_Device_DriverVersion).Data
            if ($version) { $result.DriverVersion = $version }
        } catch { }
    }
    [pscustomobject]$result
}
