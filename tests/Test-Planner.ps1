$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../tools/ResourceList.ps1"
. "$PSScriptRoot/../tools/AddressPlan.ps1"
function Interval([long]$Start,[long]$Limit) {
    [pscustomobject]@{Start=$Start; Limit=$Limit}
}
function Check-Plan($Windows,$Busy,$Size,$Expected) {
    $result = Find-BarWindow @($Windows) @($Busy) $Size 2MB
    if ($null -eq $Expected) {
        if ($result) { throw 'Unexpected plan.' }
    } elseif (!$result -or $result.BAR0 -ne $Expected -or $result.BAR2 -ne ($Expected+$Size) -or
              $result.Limit -ne ($Expected+$Size+2MB)) { throw "Expected base $Expected." }
}
$root = Interval 128GB 192GB
Check-Plan $root @() 8GB 128GB
Check-Plan $root @((Interval 128GB 136GB),(Interval 136GB (136GB+2MB))) 8GB 144GB
Check-Plan (Interval 129GB 150GB) @() 4GB 132GB
Check-Plan (Interval 0 4GB) @() 512MB $null
Check-Plan (Interval 0 6GB) @() 512MB 4GB
Check-Plan (Interval 8GB 16GB) @() 8GB $null
Check-Plan (Interval 8GB (16GB+2MB)) @() 8GB 8GB
Check-Plan @((Interval 8GB 16GB),(Interval 16GB 20GB)) @() 8GB $null
Check-Plan @((Interval 32GB 48GB),(Interval 4GB 7GB)) @() 8GB 32GB
Check-Plan $root @((Interval 136GB (136GB+1))) 8GB 144GB
Check-Plan $root @((Interval 134GB 192GB),(Interval 130GB 140GB)) 8GB $null
Check-Plan $root @((Interval (136GB+2MB) 192GB)) 8GB 128GB
Check-Plan @() @() 8GB $null

# Minimal x64 CM_RESOURCE_LIST with a 64 GiB root window and a reserved hole.
function Entry($Name,[long]$Start,[long]$Length) {
    $data = New-Object byte[] 40
    $data[0]=1; $data[16]=1; $data[20]=7; $data[23]=2
    [BitConverter]::GetBytes($Start).CopyTo($data,24)
    [BitConverter]::GetBytes([uint32]($Length -shr 8)).CopyTo($data,32)
    "$Name.Translated REG_RESOURCE_LIST " + [BitConverter]::ToString($data).Replace('-','')
}
$key = 'HKEY_LOCAL_MACHINE\HARDWARE\RESOURCEMAP'
$lines = @(
    "$key\PnP Manager\PnpManager"
    (Entry root 128GB 64GB)
    (Entry gpu 3GB 256MB)
    (Entry bridge 3GB 512MB)
    "$key\System Resources\Physical Memory"
    (Entry '' 4GB 8GB)
    "$key\System Resources\Reserved"
    (Entry '' 128GB 1MB)
)
$map = Read-ResourceMap $lines root gpu bridge
Check-Plan $map.Windows $map.Occupied 8GB 136GB
foreach ($bad in @($lines[0..5],($lines + $lines[0..1]),($lines + 'bad.Translated REG_RESOURCE_LIST FF'))) {
    $failed = $false
    try { Read-ResourceMap $bad root gpu bridge | Out-Null } catch { $failed = $true }
    if (!$failed) { throw 'Invalid inventory accepted.' }
}
Write-Output '17 planner checks passed.'
