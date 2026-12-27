function Get-CardCapacity {
    try {
        $cards = @(Get-PnpDevice -Class Display -PresentOnly | Where-Object {
            $_.InstanceId -like 'PCI\VEN_1002&DEV_67DF*'
        })
        if ($cards.Count -eq 1) {
            $key = (Get-PnpDeviceProperty -InstanceId $cards[0].InstanceId -KeyName DEVPKEY_Device_Driver).Data
            if ($key -match '^\{[a-f0-9-]{36}\}\\[0-9]{4}$') {
                $path = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$key"
                $bytes = (Get-ItemProperty -LiteralPath $path -Name 'HardwareInformation.qwMemorySize').'HardwareInformation.qwMemorySize'
                if ($bytes -eq 4GB) { return '4 GiB' }
                if ($bytes -eq 8GB) { return '8 GiB' }
            }
        }
    } catch { }
    return 'Unknown'
}

function New-ReportUrl {
    param([string[]]$Lines, [ValidateSet('4 GiB','8 GiB','Unknown')][string]$Capacity)
    $base = 'https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml'
    $board = 'Unknown board'
    $gpu = 'RX 580 (verify model)'
    $report = foreach ($line in $Lines) {
        if ($line -notmatch '^(Board: |BIOS: |CPU: |OS: |GPU: |Driver: |Largest GPU range: |GPU measurement unavailable\.)') { continue }
        $line = ($line -replace '[\x00-\x1f]', ' ').Trim()
        if ($line -match '^Board: (.+)$') { $board = $Matches[1] }
        if ($line -match '^GPU: (.+)$') { $gpu = $Matches[1] }
        $line
    }
    if (!$report) { throw 'No report generated.' }
    $title = "[Compatibility] $board / $gpu"
    $title = $title.Substring(0,[Math]::Min(150,$title.Length))
    $url = $base + '&title=' + [uri]::EscapeDataString($title) + '&vram=' + [uri]::EscapeDataString($Capacity)
    $url += '&report=' + [uri]::EscapeDataString(($report -join [Environment]::NewLine))
    if ($url.Length -gt 1900) { throw 'Report too long for a browser URL. Use the manual report instead.' }
    return $url
}
