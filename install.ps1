#requires -Version 5.1
<#
.SYNOPSIS
    1-Line Windows Installer for BraveClean Enterprise (Brave Debloat & Free Brave Origin).
.DESCRIPTION
    Downloads the repository ZIP from GitHub to %LOCALAPPDATA%\BraveCleanEnterprise,
    unblocks extracted scripts, and launches the WPF GUI (default) or auto-applies Clean + ControlD DoH
    when $env:BRAVE_AUTO_APPLY = '1'.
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

if (-not (Test-Path -LiteralPath $installBase)) {
    New-Item -Path $installBase -ItemType Directory -Force | Out-Null
}
Write-Host "[2/3] Installing into $installBase ..." -ForegroundColor Cyan
# Replace code folders cleanly without nesting while preserving any existing backups\
foreach ($sub in @('config', 'docs', 'filters', 'policies', 'scripts', 'tests')) {
    $oldSub = Join-Path $installBase $sub
    if (Test-Path -LiteralPath $oldSub) { Remove-Item -LiteralPath $oldSub -Recurse -Force }
}
Get-ChildItem -LiteralPath $sourceFolder.FullName -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $installBase -Recurse -Force
}
Get-ChildItem -LiteralPath $installBase -Recurse -File | Unblock-File -ErrorAction SilentlyContinue

Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $extractTmp -Recurse -Force -ErrorAction SilentlyContinue

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if ($env:BRAVE_AUTO_APPLY -eq '1') {
    Write-Host '[3/3] Auto-applying Clean preset + ControlD Ad-Blocking DoH...' -ForegroundColor Green
    $cli = Join-Path $installBase 'scripts\windows\Invoke-BraveOrigin.ps1'
    $preset = if ([string]::IsNullOrWhiteSpace($env:BRAVE_PRESET)) { 'Clean' } else { $env:BRAVE_PRESET }
    $doh = if ([string]::IsNullOrWhiteSpace($env:BRAVE_DOH)) { 'ControlD' } else { $env:BRAVE_DOH }
    $braveClosed = $null -eq (Get-Process -Name 'brave' -ErrorAction SilentlyContinue)
    if ($isAdmin) {
        $cliArgs = @{ Preset = $preset; DohProvider = $doh; Apply = $true }
        if ($braveClosed) { $cliArgs['FixAdblockOnlyMode'] = $true }
        & $cli @cliArgs
    }
    else {
        $fixFlag = if ($braveClosed) { ' -FixAdblockOnlyMode' } else { '' }
        $cmdStr = "& `"$cli`" -Preset $preset -DohProvider $doh -Apply$fixFlag; Write-Host ''; Write-Host 'Press Enter to close...' -ForegroundColor Yellow; Read-Host"
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"$($cmdStr.Replace('"', '\"'))`"" -Verb RunAs -Wait
    }
    Write-Host "[Next] Restart Brave, open brave://policy to verify, and paste $installBase\filters\filter-lists.txt into brave://settings/shields/filters" -ForegroundColor Yellow
}
else {
    Write-Host '[3/3] Launching BraveClean Enterprise Console...' -ForegroundColor Green
    $gui = Join-Path $installBase 'scripts\windows\BraveClean-GUI.ps1'
    if ($isAdmin) {
        Start-Process powershell.exe -ArgumentList "-STA -NoProfile -ExecutionPolicy Bypass -File `"$gui`""
    }
    else {
        try {
            Start-Process powershell.exe -ArgumentList "-STA -NoProfile -ExecutionPolicy Bypass -File `"$gui`"" -Verb RunAs
        }
        catch {
            Write-Host '[Info] UAC prompt declined - opening in Preview Mode.' -ForegroundColor Yellow
            Start-Process powershell.exe -ArgumentList "-STA -NoProfile -ExecutionPolicy Bypass -File `"$gui`""
        }
    }
}
