[CmdletBinding()]
param([switch]$Preview)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/GitHubReport.ps1"
$summary = @(& "$PSScriptRoot/Report-RadeonBar.ps1")
$summary
$capacity = Get-CardCapacity
Write-Output "VRAM: $capacity"
$url = New-ReportUrl -Lines $summary -Capacity $capacity
if ($Preview) {
    Write-Output $url
    return
}
# Hand one HTTPS URL directly to the default browser. Never run it as a shell command.
$info = New-Object System.Diagnostics.ProcessStartInfo
$info.FileName = $url
$info.UseShellExecute = $true
[void][System.Diagnostics.Process]::Start($info)
