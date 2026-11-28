#requires -Version 5.1
<#
.SYNOPSIS
    1-Line Windows Installer for BraveClean Enterprise (Brave Debloat & Free Brave Origin).
.DESCRIPTION
    Downloads the repository ZIP from GitHub to %LOCALAPPDATA%\BraveCleanEnterprise,
    and either launches the WPF GUI (default) or applies Clean + ControlD DoH automatically
    when $env:BRAVE_AUTO_APPLY = '1' (requires Administrator).
.EXAMPLE
    irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex
.EXAMPLE
    $env:BRAVE_AUTO_APPLY = '1'; irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoUrl = 'https://github.com/abdussamadraeen/brave-debloat-free-origin/archive/refs/heads/main.zip'
$installBase = Join-Path $env:LOCALAPPDATA 'BraveCleanEnterprise'
$zipPath = Join-Path $env:TEMP 'brave-debloat-free-origin.zip'
$extractTmp = Join-Path $env:TEMP 'brave-debloat-extract'

Write-Host '[1/3] Downloading BraveClean Enterprise...' -ForegroundColor Cyan
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri $repoUrl -OutFile $zipPath -UseBasicParsing

if (Test-Path -LiteralPath $extractTmp) { Remove-Item -LiteralPath $extractTmp -Recurse -Force }
Expand-Archive -Path $zipPath -DestinationPath $extractTmp -Force
$sourceFolder = Get-ChildItem -LiteralPath $extractTmp -Directory | Select-Object -First 1
if ($null -eq $sourceFolder) { throw 'Downloaded archive was empty.' }

if (-not (Test-Path -LiteralPath $installBase)) { New-Item -Path $installBase -ItemType Directory -Force | Out-Null }
Write-Host "[2/3] Installing into $installBase ..." -ForegroundColor Cyan
Get-ChildItem -LiteralPath $sourceFolder.FullName -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $installBase -Recurse -Force
}

Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $extractTmp -Recurse -Force -ErrorAction SilentlyContinue

if ($env:BRAVE_AUTO_APPLY -eq '1') {
    Write-Host '[3/3] Auto-applying Clean preset + ControlD Ad-Blocking DoH...' -ForegroundColor Green
    $cli = Join-Path $installBase 'scripts\windows\Invoke-BraveOrigin.ps1'
    $preset = if ([string]::IsNullOrWhiteSpace($env:BRAVE_PRESET)) { 'Clean' } else { $env:BRAVE_PRESET }
    $doh = if ([string]::IsNullOrWhiteSpace($env:BRAVE_DOH)) { 'ControlD' } else { $env:BRAVE_DOH }
    $braveClosed = $null -eq (Get-Process -Name 'brave' -ErrorAction SilentlyContinue)
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin) {
        $cliArgs = @{ Preset = $preset; DohProvider = $doh; Apply = $true }
        if ($braveClosed) { $cliArgs['FixAdblockOnlyMode'] = $true }
        & $cli @cliArgs
    }
    else {
        $fixFlag = if ($braveClosed) { ' -FixAdblockOnlyMode' } else { '' }
        $argLine = "-NoProfile -ExecutionPolicy Bypass -File `"$cli`" -Preset $preset -DohProvider $doh -Apply$fixFlag"
        Start-Process powershell.exe -ArgumentList $argLine -Verb RunAs -Wait
    }
    Write-Host "[Next] Open brave://policy to verify, and paste filters\filter-lists.txt into brave://settings/shields/filters" -ForegroundColor Yellow
}
else {
    Write-Host '[3/3] Launching BraveClean Enterprise Console...' -ForegroundColor Green
    $bat = Join-Path $installBase 'BraveClean.bat'
    Start-Process -FilePath $bat
}
