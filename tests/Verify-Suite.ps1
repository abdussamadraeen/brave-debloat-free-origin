#requires -Version 5.1
<#
.SYNOPSIS
    Automated verification suite for BraveClean.
.DESCRIPTION
    Validates schema integrity, PowerShell AST syntax, generated static policy artifacts,
    CLI dry-runs (including legacy aliases), headless WPF GUI construction + CollectionView
    filtering, and multi-profile Vertical Tabs / Adblock-Only JSON updates under StrictMode.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$ManifestPath = Join-Path $RepoRoot 'config\policies.json'

Write-Host '=== [1/6] Checking PowerShell AST syntax ===' -ForegroundColor Cyan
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

Write-Host '=== [2/6] Validating config/policies.json schema ===' -ForegroundColor Cyan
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

Write-Host '=== [3/6] Verifying static exports & encodings ===' -ForegroundColor Cyan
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

Write-Host '=== [4/6] Verifying CLI dry-runs & aliases ===' -ForegroundColor Cyan
foreach ($p in @('Origin', 'Clean', 'Strict', 'OriginCore', 'Sovereign', 'Citadel')) {
    & $cliPath -Preset $p -DohProvider ControlD | Out-Null
    Write-Host "  [OK CLI] Preset $p dry-run passed" -ForegroundColor Green
}
& $cliPath -Status | Out-Null

Write-Host '=== [5/6] Verifying WPF GUI construction, defaults & virtualized search ===' -ForegroundColor Cyan
$guiPath = Join-Path $RepoRoot 'scripts\windows\BraveClean-GUI.ps1'
& $guiPath -HeadlessSelfTest

Write-Host '=== [6/6] Verifying multi-profile Vertical Tabs & StrictMode JSON edge cases ===' -ForegroundColor Cyan
. (Join-Path $RepoRoot 'scripts\windows\BravePolicyCore.ps1')
$tmpUserData = Join-Path $env:TEMP ("brave-test-profile-" + [guid]::NewGuid().ToString('N'))
$tmpBackups = Join-Path $tmpUserData 'backups'
try {
    $hMissing = Get-BraveProfileHealth -UserDataDir $tmpUserData
    if ($hMissing.AdblockOnlyMode -or $hMissing.VerticalTabs -or $hMissing.Containers) {
        throw 'Expected false flags for missing profile directory'
    }

    New-Item -Path (Join-Path $tmpUserData 'Default') -ItemType Directory -Force | Out-Null
    New-Item -Path (Join-Path $tmpUserData 'Profile 1') -ItemType Directory -Force | Out-Null
    '{"brave":{"shields":{"adblock_only_mode_enabled":true}}}' | Set-Content -LiteralPath (Join-Path $tmpUserData 'Local State') -Encoding UTF8
    '{"brave":{"shields":{}}}' | Set-Content -LiteralPath (Join-Path $tmpUserData 'Default\Preferences') -Encoding UTF8
    '{}' | Set-Content -LiteralPath (Join-Path $tmpUserData 'Profile 1\Preferences') -Encoding UTF8

    $hBefore = Get-BraveProfileHealth -UserDataDir $tmpUserData
    if (-not $hBefore.AdblockOnlyMode -or $hBefore.VerticalTabs) {
        throw 'Expected AdblockOnlyMode=true and VerticalTabs=false before fix'
    }

    $msgs = Update-LocalBraveJsonFiles -BackupDir $tmpBackups -UserDataDir $tmpUserData -DisableAdblockOnly -CleanLayout -DoApply
    if ($msgs.Count -lt 3) { throw 'Expected Local State + 2 profile updates' }

    $hAfter = Get-BraveProfileHealth -UserDataDir $tmpUserData
    if ($hAfter.AdblockOnlyMode -or -not $hAfter.VerticalTabs) {
        throw 'Expected AdblockOnlyMode=false and VerticalTabs=true after fix'
    }

    foreach ($prof in @('Default', 'Profile 1')) {
        $pObj = Get-Content -LiteralPath (Join-Path $tmpUserData "$prof\Preferences") -Raw | ConvertFrom-Json
        if (-not $pObj.brave.tabs.vertical_tabs_enabled -or -not $pObj.brave.tabs.vertical_tabs_collapsed -or -not $pObj.brave.tabs.vertical_tabs_floating_enabled) {
            throw "Vertical tabs keys not set properly in $prof"
        }
        if ($null -ne $pObj.brave.tabs.PSObject.Properties['vertical_tabs_expand_on_hover']) {
            throw "Obsolete vertical_tabs_expand_on_hover key present in $prof"
        }
    }

    $bakCount = @(Get-ChildItem -LiteralPath $tmpBackups -Filter '*.bak').Count
    if ($bakCount -lt 3) { throw "Expected >= 3 backup files, got $bakCount" }
    Write-Host "  [OK Multi-Profile & Vertical Tabs] Updated 2 profiles + Local State cleanly ($bakCount backups)" -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $tmpUserData) { Remove-Item -LiteralPath $tmpUserData -Recurse -Force -ErrorAction SilentlyContinue }
}

Write-Host "`nALL SUITE CHECKS PASSED." -ForegroundColor Green
