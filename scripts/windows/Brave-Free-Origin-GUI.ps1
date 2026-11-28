#requires -Version 5.1
# Legacy launcher path forwarding to the modern WPF BraveClean-GUI.ps1.
param([switch]$HeadlessSelfTest)
$gui = Join-Path $PSScriptRoot 'BraveClean-GUI.ps1'
if ($HeadlessSelfTest) { & $gui -HeadlessSelfTest } else { & $gui }
