$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../tools/GitHubReport.ps1"
$board = "Board: A&B + #100% / $([char]0x0633)"
$gpu = 'GPU: RX 580 (1002:67DF)'
$lines = @($board,$gpu,'Unexpected: PRIVATE','BIOS: 42&labels=unwanted')
foreach ($size in 'Unknown','4 GiB','8 GiB') {
    $url = New-ReportUrl $lines $size
    if (!$url.StartsWith('https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml&')) { throw 'Unexpected destination' }
    $fields = @{}
    foreach ($pair in ([uri]$url).Query.TrimStart('?').Split('&')) {
        $key,$value = $pair.Split('=',2)
        $fields[$key] = [uri]::UnescapeDataString($value)
    }
    if ($fields.Count -ne 4 -or $fields.vram -ne $size -or $fields.title -ne "[Compatibility] $($board.Substring(7)) / RX 580 (1002:67DF)") { throw 'Bad title or fields' }
    if ($fields.report -ne ($lines[0,1,3] -join [Environment]::NewLine)) { throw 'Bad report encoding' }
}
$failed = $false
try { New-ReportUrl @('Board: ' + ('x' * 2000)) 'Unknown' | Out-Null } catch { $failed = $true }
if (!$failed) { throw 'Oversized URL accepted' }
Write-Output 'GitHub draft checks passed.'
