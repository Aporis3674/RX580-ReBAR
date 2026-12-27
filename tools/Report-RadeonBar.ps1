# Print only selected hardware fields. Never include raw exception text or device paths.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
function Read-Field([scriptblock]$Query) {
    try {
        $value = ((& $Query) -join ' ').Trim() -replace '\s+', ' '
        if ($value) { return $value }
    } catch { }
    return 'unknown'
}
'Board: ' + (Read-Field { Get-CimInstance Win32_BaseBoard | ForEach-Object { "$($_.Manufacturer) $($_.Product) $($_.Version)" } })
'BIOS: ' + (Read-Field { (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion })
'CPU: ' + (Read-Field { (Get-CimInstance Win32_Processor).Name })
'OS: ' + (Read-Field { Get-CimInstance Win32_OperatingSystem | ForEach-Object { "$($_.Caption) $($_.Version)" } })
try {
    $rows = @(& "$PSScriptRoot/Measure-RadeonBar.ps1" -IncludeDriver)
    foreach ($row in $rows) {
        "GPU: $($row.Adapter) (1002:67DF)"
        "Driver: $($row.DriverVersion) | Status: $($row.Status)"
        "Largest GPU range: $($row.LargestMemoryRangeMiB) MiB"
    }
} catch {
    'GPU measurement unavailable. Add GPU, driver status and range manually if known.'
}
