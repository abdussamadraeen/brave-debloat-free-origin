#requires -Version 5.1
<#
.SYNOPSIS
    CLI for BraveClean Enterprise (Brave Debloat & Free Brave Origin).
.DESCRIPTION
    Manages Brave Browser enterprise policies in HKLM:\SOFTWARE\Policies\BraveSoftware\Brave
    using config/policies.json. Supports simple preset names (Origin, Clean, Strict) and
    legacy aliases (OriginCore, Sovereign, Citadel). Runs in safe dry-run mode unless -Apply is given.
#>
[CmdletBinding()]
param(
    [ValidateSet('Origin', 'Clean', 'Strict', 'OriginCore', 'Sovereign', 'Citadel')]
    [string]$Preset = 'Clean',

    [switch]$Apply,
    [switch]$Status,
    [switch]$Undo,
    [switch]$ExportStatic,

    [string]$BackupFile = 'Latest',

    [ValidateSet('Unmanaged', 'AdGuard', 'ControlD', 'Quad9', 'Automatic', 'Custom')]
    [string]$DohProvider = 'Unmanaged',
    [string]$CustomDohUrl = '',

    [switch]$KeepSpeedreader,
    [switch]$KeepWayback,
    [switch]$KeepTor,
    [switch]$AllowQuic,
    [switch]$AllowRemoteDebugging,
    [switch]$AllowLocalNetworkAccess,

    [switch]$FixAdblockOnlyMode,
    [switch]$ApplyCleanLayout
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$RepoRoot = (Resolve-Path (Join-Path $ScriptDir '..\..')).Path
$ManifestPath = Join-Path $RepoRoot 'config\policies.json'
$BackupDir = Join-Path $RepoRoot 'backups'

. (Join-Path $ScriptDir 'BravePolicyCore.ps1')

function Write-LinuxPolicyJson {
    param(
        [Parameter(Mandatory = $true)]$PolicyMap,
        [Parameter(Mandatory = $true)][string]$Path
    )
    $obj = [ordered]@{}
    foreach ($entry in $PolicyMap.Values) {
        if ($entry.Type -eq 'List') {
            $obj[$entry.Name] = [string[]]@($entry.Value)
        }
        else {
            $obj[$entry.Name] = $entry.Value
        }
    }
    Write-Utf8NoBom -Path $Path -Content ($obj | ConvertTo-Json -Depth 10)
}

function Export-StaticPolicyArtifacts {
    param([Parameter(Mandatory = $true)]$Manifest)

    $winOut = Join-Path $RepoRoot 'policies\windows'
    $linOut = Join-Path $RepoRoot 'policies\linux'
    $macOut = Join-Path $RepoRoot 'policies\macos'
    foreach ($d in @($winOut, $linOut, $macOut)) {
        if (-not (Test-Path -LiteralPath $d)) { New-Item -Path $d -ItemType Directory -Force | Out-Null }
        Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue | Remove-Item -Force
    }

    $presetSlugs = [ordered]@{
        'Origin' = 'brave-origin'
        'Clean'  = 'brave-clean'
        'Strict' = 'brave-strict'
    }
    $regBase = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\BraveSoftware\Brave'

    foreach ($presetKey in $presetSlugs.Keys) {
        $slug = $presetSlugs[$presetKey]

        $winMap = Resolve-PresetPolicyMap -Manifest $Manifest -PresetName $presetKey -TargetPlatform 'Windows'
        $regLines = New-Object System.Collections.Generic.List[string]
        [void]$regLines.Add('Windows Registry Editor Version 5.00')
        [void]$regLines.Add("; Generated from config/policies.json ($presetKey preset)")
        [void]$regLines.Add('')
        [void]$regLines.Add("[$regBase]")
        $listBlocks = New-Object System.Collections.Generic.List[string]

        foreach ($entry in $winMap.Values) {
            if ($entry.Type -in @('Bool', 'Int')) {
                [void]$regLines.Add(('"{0}"=dword:{1:x8}' -f $entry.Name, [int]$entry.Value))
            }
            elseif ($entry.Type -eq 'String') {
                $escaped = ([string]$entry.Value).Replace('\', '\\').Replace('"', '\"')
                [void]$regLines.Add(('"{0}"="{1}"' -f $entry.Name, $escaped))
            }
            elseif ($entry.Type -eq 'List') {
                [void]$listBlocks.Add('')
                [void]$listBlocks.Add("[$regBase\$($entry.Name)]")
                $idx = 1
                foreach ($v in $entry.Value) {
                    $escaped = ([string]$v).Replace('\', '\\').Replace('"', '\"')
                    [void]$listBlocks.Add(('"{0}"="{1}"' -f $idx, $escaped))
                    $idx++
                }
            }
        }
        foreach ($l in $listBlocks) { [void]$regLines.Add($l) }
        $regLines | Set-Content -LiteralPath (Join-Path $winOut "$slug.reg") -Encoding Unicode

        $linMap = Resolve-PresetPolicyMap -Manifest $Manifest -PresetName $presetKey -TargetPlatform 'Linux'
        Write-LinuxPolicyJson -PolicyMap $linMap -Path (Join-Path $linOut "$slug.json")
    }

    # Linux add-on for official free Brave Origin binary (excludes 13 compiled-out bloat keys)
    $originCompiledOut = @(
        'BraveRewardsDisabled', 'BraveWalletDisabled', 'BraveVPNDisabled',
        'BraveAIChatEnabled', 'BraveLocalAIEnabled', 'BraveNewsDisabled',
        'BraveTalkDisabled', 'BravePlaylistEnabled', 'BraveWebDiscoveryEnabled',
        'BraveSpeedreaderEnabled', 'BraveWaybackMachineEnabled', 'TorDisabled',
        'EmailAliasesEnabled'
    )
    $addonMap = Resolve-PresetPolicyMap -Manifest $Manifest -PresetName 'Clean' -TargetPlatform 'Linux' -ExcludePolicies $originCompiledOut
    Write-LinuxPolicyJson -PolicyMap $addonMap -Path (Join-Path $linOut 'brave-origin-addon-clean.json')

    $undoLines = New-Object System.Collections.Generic.List[string]
    [void]$undoLines.Add('Windows Registry Editor Version 5.00')
    [void]$undoLines.Add('; Removes all policies managed by BraveClean Enterprise')
    [void]$undoLines.Add('')
    [void]$undoLines.Add("[$regBase]")
    foreach ($pName in $Manifest.policies.PSObject.Properties.Name) {
        $pDef = $Manifest.policies.$pName
        if ($pDef.type -eq 'List') { [void]$undoLines.Add("[-$regBase\$pName]") }
        else { [void]$undoLines.Add(('"{0}"=-' -f $pName)) }
    }
    [void]$undoLines.Add('"DnsOverHttpsMode"=-')
    [void]$undoLines.Add('"DnsOverHttpsTemplates"=-')
    $undoLines | Set-Content -LiteralPath (Join-Path $winOut 'brave-undo.reg') -Encoding Unicode

    $macMap = Resolve-PresetPolicyMap -Manifest $Manifest -PresetName 'Clean' -TargetPlatform 'macOS'
    $macLines = New-Object System.Collections.Generic.List[string]
    [void]$macLines.Add('<?xml version="1.0" encoding="UTF-8"?>')
    [void]$macLines.Add('<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">')
    [void]$macLines.Add('<plist version="1.0">')
    [void]$macLines.Add('<dict>')
    foreach ($entry in $macMap.Values) {
        [void]$macLines.Add("    <key>$($entry.Name)</key>")
        if ($entry.Type -eq 'List') {
            [void]$macLines.Add('    <array>')
            foreach ($v in $entry.Value) { [void]$macLines.Add("        <string>$v</string>") }
            [void]$macLines.Add('    </array>')
        }
        elseif ($entry.Type -eq 'String') { [void]$macLines.Add("    <string>$($entry.Value)</string>") }
        elseif ($entry.Type -eq 'Bool') {
            $b = if ([bool]$entry.Value) { '<true/>' } else { '<false/>' }
            [void]$macLines.Add("    $b")
        }
        else { [void]$macLines.Add("    <integer>$([int]$entry.Value)</integer>") }
    }
    [void]$macLines.Add('</dict>')
    [void]$macLines.Add('</plist>')
    Write-Utf8NoBom -Path (Join-Path $macOut 'com.brave.Browser.clean.plist') -Content ($macLines -join "`n")

    Write-Host "[Exported] Static .reg, .json, and .plist files generated under policies/" -ForegroundColor Green
}

$manifest = Get-BraveManifest -ManifestPath $ManifestPath
$regPath = [string]$manifest.windowsRegistryPath

if ($ExportStatic) {
    Export-StaticPolicyArtifacts -Manifest $manifest
    return
}

if ($Status) {
    $hklm = Get-CurrentRegistryPolicies -RegPath $manifest.windowsRegistryPath
    $hkcu = Get-CurrentRegistryPolicies -RegPath $manifest.windowsUserRegistryPath
    $health = Get-BraveProfileHealth

    Write-Host "`n=== Brave Enterprise Policies (HKLM) ===" -ForegroundColor Cyan
    if ($hklm.Count -eq 0) { Write-Host "  (none set)" -ForegroundColor DarkGray }
    else {
        foreach ($k in $hklm.Keys) {
            Write-Host ("  {0,-48} = {1}" -f $k, (ConvertTo-Json -InputObject $hklm[$k] -Compress))
        }
    }
    if ($hkcu.Count -gt 0) {
        Write-Host "`n=== Per-User Policies (HKCU) ===" -ForegroundColor Yellow
        foreach ($k in $hkcu.Keys) {
            Write-Host ("  {0,-48} = {1}" -f $k, (ConvertTo-Json -InputObject $hkcu[$k] -Compress))
        }
    }
    Write-Host "`n=== Local Brave Profile Health Check ===" -ForegroundColor Cyan
    if ($health.AdblockOnlyMode) {
        Write-Host "  [WARN] Adblock-Only mode is ON in Local State! Run with -FixAdblockOnlyMode -Apply (Brave closed)." -ForegroundColor Red
    }
    else { Write-Host "  [OK] Adblock-Only mode is OFF." -ForegroundColor Green }
    Write-Host ("  [INFO] Vertical Tabs: {0}" -f $(if ($health.VerticalTabs) { 'ON' } else { 'OFF' }))
    Write-Host ("  [INFO] Native Containers: {0}" -f $(if ($health.Containers) { 'ON' } else { 'OFF (brave://settings/braveContent)' }))
    return
}

if ($Undo) {
    if ($Apply) { Assert-AdminForWrite }
    $res = Invoke-RestoreBackup -RegPath $regPath -BackupDir $BackupDir -BackupSelector $BackupFile -DoApply:$Apply
    foreach ($line in $res.Lines) { Write-Host $line -ForegroundColor Cyan }
    if (-not $Apply) { Write-Host "`nPreview only. Re-run with -Undo -Apply to restore." -ForegroundColor Yellow }
    return
}

$excluded = New-Object System.Collections.Generic.List[string]
if ($KeepSpeedreader) { [void]$excluded.Add('BraveSpeedreaderEnabled') }
if ($KeepWayback) { [void]$excluded.Add('BraveWaybackMachineEnabled') }
if ($KeepTor) { [void]$excluded.Add('TorDisabled') }
if ($AllowQuic) { [void]$excluded.Add('QuicAllowed') }
if ($AllowRemoteDebugging) { [void]$excluded.Add('RemoteDebuggingAllowed') }
if ($AllowLocalNetworkAccess) { [void]$excluded.Add('LocalNetworkAccessBlockedForUrls') }

$canonicalPreset = Resolve-PresetCanonicalName -Manifest $manifest -PresetName $Preset
$policyMap = Resolve-PresetPolicyMap -Manifest $manifest -PresetName $canonicalPreset -TargetPlatform 'Windows' -ExcludePolicies $excluded.ToArray()
Add-DohPolicies -PolicyMap $policyMap -Manifest $manifest -Provider $DohProvider -CustomUrl $CustomDohUrl

Write-Host "`n=== BraveClean Enterprise ===" -ForegroundColor Cyan
Write-Host ("Preset: {0} | DoH: {1} | Policies: {2} | Mode: {3}" -f $canonicalPreset, $DohProvider, $policyMap.Count, $(if ($Apply) { 'APPLY' } else { 'DRY-RUN (no changes written)' })) -ForegroundColor White

$currentPolicies = Get-CurrentRegistryPolicies -RegPath $regPath
if ($Apply) {
    Assert-AdminForWrite
    $backupWritten = Save-RegistryBackup -RegPath $regPath -BackupDir $BackupDir -ManagedPolicyNames $policyMap.Keys
    Write-Host "[Backup] Saved prior registry state to: $backupWritten" -ForegroundColor DarkGray
}

foreach ($entry in $policyMap.Values) {
    $valDisplay = ConvertTo-Json -InputObject $entry.Value -Compress
    $alreadyMatches = $false
    if ($currentPolicies.Contains($entry.Name)) {
        $alreadyMatches = ((ConvertTo-Json -InputObject $currentPolicies[$entry.Name] -Compress) -eq $valDisplay)
    }

    if ($Apply) {
        Set-RegistryPolicyValue -RegPath $regPath -PolicyDef $entry
        $tag = if ($alreadyMatches) { '[OK]' } else { '[SET]' }
        Write-Host ("  {0,-6} {1,-48} = {2}" -f $tag, $entry.Name, $valDisplay) -ForegroundColor Green
    }
    else {
        $tag = if ($alreadyMatches) { '[ALREADY SET]' } else { '[WOULD SET]  ' }
        $color = if ($alreadyMatches) { 'DarkGray' } else { 'Cyan' }
        Write-Host ("  {0} {1,-48} = {2}" -f $tag, $entry.Name, $valDisplay) -ForegroundColor $color
    }
}

$jsonMsgs = Update-LocalBraveJsonFiles -BackupDir $BackupDir -DisableAdblockOnly:$FixAdblockOnlyMode -CleanLayout:$ApplyCleanLayout -DoApply:$Apply
foreach ($m in $jsonMsgs) { Write-Host "  $m" -ForegroundColor Cyan }

if ($Apply) {
    Write-Host "`n[Done] Restart Brave completely and open brave://policy to verify Status: OK." -ForegroundColor Green
}
else {
    Write-Host "`nDry-run finished. Nothing modified. Add -Apply (Admin PowerShell) to write policies." -ForegroundColor Yellow
}
