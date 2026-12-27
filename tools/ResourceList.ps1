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
