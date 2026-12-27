$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../tools/ResourceList.ps1"
function New-Descriptor([byte]$Kind, [int]$Flags, [uint32]$Length) {
    $data = New-Object byte[] 60
    $data[0] = 1
    $data[16] = 2
    $data[20] = 3
    $data[34] = 32
    $data[40] = $Kind
    [BitConverter]::GetBytes([uint16]$Flags).CopyTo($data, 42)
    [BitConverter]::GetBytes($Length).CopyTo($data, 52)
    return ,$data
}
foreach ($case in @(
    @(3, 0, 268435456, 256),
    @(3, 0, 536870912, 512),
    @(7, 0x244, 33554432, 8192),
    @(7, 0x400, 131072, 8192),
    @(7, 0x800, 2, 8192),
    @(1, 0, 268435456, 2)
)) {
    $data = New-Descriptor $case[0] $case[1] $case[2]
    if ((Get-LargestMemoryRange $data) -ne ($case[3] * 1MB)) { throw "Failed case $case" }
}
$bad = New-Descriptor 7 0 123
foreach ($data in @($bad, $bad[0..24], $bad[0..5])) {
    $rejected = $false
    try { Get-LargestMemoryRange $data | Out-Null } catch { $rejected = $true }
    if (!$rejected) { throw 'Malformed descriptor accepted' }
}
Write-Output '9 Windows resource checks passed.'
