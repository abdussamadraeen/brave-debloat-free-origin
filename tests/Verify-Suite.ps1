#requires -Version 5.1
<#
.SYNOPSIS
    Automated verification suite for BraveClean Enterprise.
.DESCRIPTION
    Validates schema integrity, PowerShell AST syntax, generated static policy artifacts,
    CLI dry-runs (including legacy aliases), and headless WPF GUI construction.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$ManifestPath = Join-Path $RepoRoot 'config\policies.json'

Write-Host '=== [1/5] Checking PowerShell AST syntax ===' -ForegroundColor Cyan
$psFiles = Get-ChildItem -LiteralPath $RepoRoot -Recurse -Filter '*.ps1'
foreach ($f in $psFiles) {
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) {
        $msg = ($errors | ForEach-Object { "$($_.Extent.StartLineNumber): $($_.Message)" }) -join '; '
        throw "Syntax error in $($f.FullName): $msg"
    }
    Write-Host "  [OK AST] $($f.Name)" -ForegroundColor Green
}

Write-Host '=== [2/5] Validating config/policies.json schema ===' -ForegroundColor Cyan
$manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
if ([int]$manifest.schemaVersion -lt 2) { throw 'Expected schemaVersion >= 2' }

foreach ($pName in $manifest.policies.PSObject.Properties.Name) {
    $def = $manifest.policies.$pName
    if ([string]::IsNullOrWhiteSpace($def.title)) { throw "Policy '$pName' missing title" }
    if ([string]::IsNullOrWhiteSpace($def.description)) { throw "Policy '$pName' missing description" }
    if ($def.risk -notin @('Safe', 'Moderate', 'Strict')) { throw "Policy '$pName' has invalid risk '$($def.risk)'" }
    if ($def.type -notin @('Bool', 'Int', 'String', 'List')) { throw "Policy '$pName' has invalid type '$($def.type)'" }
    if ($null -eq $def.platforms -or $def.platforms.Count -eq 0) { throw "Policy '$pName' missing platforms" }
}
Write-Host "  [OK Schema] $(@($manifest.policies.PSObject.Properties).Count) policies validated" -ForegroundColor Green

Write-Host '=== [3/5] Verifying static exports & encodings ===' -ForegroundColor Cyan
$cliPath = Join-Path $RepoRoot 'scripts\windows\Invoke-BraveOrigin.ps1'
& $cliPath -ExportStatic | Out-Null

foreach ($rf in Get-ChildItem (Join-Path $RepoRoot 'policies\windows\*.reg')) {
    $bytes = [System.IO.File]::ReadAllBytes($rf.FullName)
    if (-not ($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE)) {
        throw "Missing UTF-16LE BOM in $($rf.Name)"
    }
    Write-Host "  [OK REG] $($rf.Name)" -ForegroundColor Green
}

foreach ($jf in Get-ChildItem (Join-Path $RepoRoot 'policies\linux\*.json')) {
    $bytes = [System.IO.File]::ReadAllBytes($jf.FullName)
    if ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        throw "UTF-8 BOM found in $($jf.Name)"
    }
    $obj = Get-Content -LiteralPath $jf.FullName -Raw | ConvertFrom-Json
    if ($jf.Name -ne 'brave-origin.json') {
        if ($obj.ExtensionInstallTypeBlocklist -isnot [System.Array]) { throw "ExtensionInstallTypeBlocklist is not an array in $($jf.Name)" }
        if ($obj.LocalNetworkAccessBlockedForUrls -isnot [System.Array]) { throw "LocalNetworkAccessBlockedForUrls is not an array in $($jf.Name)" }
    }
    if ($jf.Name -eq 'brave-origin-addon-clean.json' -and ($obj.PSObject.Properties.Name -contains 'BraveRewardsDisabled')) {
        throw 'Compiled-out Origin key leaked into brave-origin-addon-clean.json'
    }
    Write-Host "  [OK JSON] $($jf.Name) ($(@($obj.PSObject.Properties).Count) keys)" -ForegroundColor Green
}

$xmlSettings = New-Object System.Xml.XmlReaderSettings
$xmlSettings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
$xmlReader = [System.Xml.XmlReader]::Create((Join-Path $RepoRoot 'policies\macos\com.brave.Browser.clean.plist'), $xmlSettings)
$plist = New-Object System.Xml.XmlDocument
$plist.Load($xmlReader)
$xmlReader.Dispose()
$plistKeyCount = @($plist.SelectNodes('/plist/dict/key')).Count
if ($plistKeyCount -lt 30) { throw "Unexpected low key count in macOS plist: $plistKeyCount" }
Write-Host "  [OK PLIST] com.brave.Browser.clean.plist ($plistKeyCount keys)" -ForegroundColor Green

Write-Host '=== [4/5] Verifying CLI dry-runs & aliases ===' -ForegroundColor Cyan
foreach ($p in @('Origin', 'Clean', 'Strict', 'OriginCore', 'Sovereign', 'Citadel')) {
    & $cliPath -Preset $p -DohProvider ControlD | Out-Null
    Write-Host "  [OK CLI] Preset $p dry-run passed" -ForegroundColor Green
}
& $cliPath -Status | Out-Null

Write-Host '=== [5/5] Verifying WPF Enterprise GUI construction & search ===' -ForegroundColor Cyan
$guiPath = Join-Path $RepoRoot 'scripts\windows\BraveClean-GUI.ps1'
& $guiPath -HeadlessSelfTest

Write-Host '=== [6/6] Verifying fresh/empty Brave profile edge cases under StrictMode ===' -ForegroundColor Cyan
. (Join-Path $RepoRoot 'scripts\windows\BravePolicyCore.ps1')
$tmpUserData = Join-Path $env:TEMP ("brave-test-profile-" + [guid]::NewGuid().ToString('N'))
try {
    # Case A: Missing User Data folder entirely
    $hMissing = Get-BraveProfileHealth -UserDataDir $tmpUserData
    if ($hMissing.AdblockOnlyMode -or $hMissing.VerticalTabs -or $hMissing.Containers) {
        throw 'Expected false flags for missing profile directory'
    }
    # Case B: Minimal {} Local State and Default/Preferences without brave keys
    New-Item -Path (Join-Path $tmpUserData 'Default') -ItemType Directory -Force | Out-Null
    '{}' | Set-Content -LiteralPath (Join-Path $tmpUserData 'Local State') -Encoding UTF8
    '{"brave":{"shields":{}}}' | Set-Content -LiteralPath (Join-Path $tmpUserData 'Default\Preferences') -Encoding UTF8
    $hMinimal = Get-BraveProfileHealth -UserDataDir $tmpUserData
    if ($hMinimal.AdblockOnlyMode -or $hMinimal.VerticalTabs -or $hMinimal.Containers) {
        throw 'Expected false flags for minimal profile JSON'
    }
    Write-Host '  [OK Edge Cases] Missing & minimal Brave profile JSON handled cleanly' -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $tmpUserData) { Remove-Item -LiteralPath $tmpUserData -Recurse -Force -ErrorAction SilentlyContinue }
}

Write-Host "`nALL SUITE CHECKS PASSED." -ForegroundColor Green
