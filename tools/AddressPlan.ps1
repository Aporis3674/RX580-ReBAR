# All intervals have an exclusive upper limit. No PCI or registry writes.
function Find-BarWindow {
    param([object[]]$Windows, [object[]]$Occupied, [long]$Size, [long]$Companion)
    if ($Size -notin 512MB,1GB,2GB,4GB,8GB -or $Companion -ne 2MB) {
        throw 'Unsupported BAR layout.'
    }
    foreach ($r in ($Windows + $Occupied)) {
        if ($null -eq $r.Start -or $r.Start -lt 0 -or $r.Limit -le $r.Start -or $r.Limit -gt (1L -shl 52)) {
            throw 'Invalid physical address bounds.'
        }
    }
    $blocks = @($Occupied | Sort-Object Start)
    foreach ($w in ($Windows | Sort-Object Start)) {
        $base = [Math]::Max([long]4GB, [long]$w.Start)
        foreach ($b in $blocks) {
            if ($b.Limit -le $base) { continue }
            $base = ($base + $Size - 1) -band (-$Size)
            if ($b.Start -ge ($base + $Size + $Companion)) { break }
            $base = [Math]::Max([long]$base, [long]$b.Limit)
        }
        $base = ($base + $Size - 1) -band (-$Size)
        if (($base + $Size + $Companion) -le $w.Limit) {
            return [pscustomobject]@{ BAR0=$base; BAR2=($base+$Size); Limit=($base+$Size+$Companion) }
        }
    }
}

function Read-ResourceMap {
    param([string[]]$Lines, [string]$RootName, [string]$GpuName, [string]$BridgeName)
    $windows = @()
    $gpu = $bridge = @()
    $busy = @()
    $seen = @{}
    $section = ''
    foreach ($line in $Lines) {
        if ($line -match '^HKEY_LOCAL_MACHINE\\HARDWARE\\RESOURCEMAP\\(.+)$') {
            $section = $Matches[1]
            continue
        }
        if ($line -notmatch '\.Translated\s+') { continue }
        if ($line -notmatch '^\s*(.*?)\.Translated\s+REG_RESOURCE_LIST\s+((?:[0-9A-F]{2})+)\s*$') {
            throw 'Unreadable translated resource entry.'
        }
        $name = $Matches[1]
        $hex = $Matches[2]
        [byte[]]$bytes = for ($i=0; $i -lt $hex.Length; $i+=2) {
            [Convert]::ToByte($hex.Substring($i,2),16)
        }
        $ranges = @(Get-MemoryRanges $bytes)
        if ($section -eq 'PnP Manager\PnpManager') {
            if (!$name -or $seen.ContainsKey($name)) { throw 'Ambiguous device resource entry.' }
            $seen[$name] = $true
            if ($name -eq $RootName) { $windows = $ranges; continue }
            if ($name -eq $GpuName) { $gpu = $ranges }
            if ($name -eq $BridgeName) { $bridge = $ranges }
        } else {
            $seen[$section] = $true
            if ($section -eq 'System Resources\Physical Memory' -and !$ranges.Count) {
                throw 'Missing RAM ranges.'
            }
        }
        $busy += $ranges
    }
    foreach ($item in @($RootName,$GpuName,$BridgeName,'System Resources\Physical Memory','System Resources\Reserved')) {
        if (!$seen[$item]) { throw 'Incomplete resource map.' }
    }
    if (!$windows.Count -or !$bridge.Count -or !$gpu.Count) { throw 'Missing PCI ranges.' }
    [pscustomobject]@{Windows=$windows; Occupied=$busy; GPU=$gpu; Bridge=$bridge}
}
