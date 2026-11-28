#requires -Version 5.1
<#
.SYNOPSIS
    Windows GUI for Brave Debloat & Free Brave Origin.
.DESCRIPTION
    Provides an interactive dark-mode GUI powered by config/policies.json and BravePolicyCore.ps1.
    Supports live status, dry-run preview, preset selection, per-policy toggling, DoH DNS,
    Adblock-Only repair, and 1-click backup restore.
#>
[CmdletBinding()]
param(
    [switch]$HeadlessSelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$RepoRoot = (Resolve-Path (Join-Path $ScriptDir '..\..')).Path
$ManifestPath = Join-Path $RepoRoot 'config\policies.json'
$BackupDir = Join-Path $RepoRoot 'backups'

. (Join-Path $ScriptDir 'BravePolicyCore.ps1')

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$manifest = Get-BraveManifest -ManifestPath $ManifestPath
$regPath = [string]$manifest.windowsRegistryPath

$bgDark = [System.Drawing.Color]::FromArgb(24, 24, 28)
$bgPanel = [System.Drawing.Color]::FromArgb(34, 34, 40)
$fgLight = [System.Drawing.Color]::FromArgb(240, 240, 245)
$fgMuted = [System.Drawing.Color]::FromArgb(170, 175, 185)
$accentOrange = [System.Drawing.Color]::FromArgb(251, 84, 43)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Brave Debloat & Free Brave Origin (Windows)'
$form.Size = New-Object System.Drawing.Size(920, 680)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $bgDark
$form.ForeColor = $fgLight
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)
$form.MinimumSize = New-Object System.Drawing.Size(860, 620)

$header = New-Object System.Windows.Forms.Label
$header.Text = 'Brave Debloat & Free Brave Origin  |  Zero Bloat, Zero Telemetry, Zero Placebo'
$header.Font = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
$header.ForeColor = $accentOrange
$header.Location = New-Object System.Drawing.Point(16, 12)
$header.Size = New-Object System.Drawing.Size(870, 26)
$form.Controls.Add($header)

$statusBanner = New-Object System.Windows.Forms.Label
$statusBanner.Location = New-Object System.Drawing.Point(16, 40)
$statusBanner.Size = New-Object System.Drawing.Size(870, 22)
$statusBanner.ForeColor = $fgMuted
$form.Controls.Add($statusBanner)

# Left control panel
$leftPanel = New-Object System.Windows.Forms.Panel
$leftPanel.Location = New-Object System.Drawing.Point(16, 70)
$leftPanel.Size = New-Object System.Drawing.Size(295, 420)
$leftPanel.BackColor = $bgPanel
$form.Controls.Add($leftPanel)

$lblPreset = New-Object System.Windows.Forms.Label
$lblPreset.Text = 'Preset Tier'
$lblPreset.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$lblPreset.Location = New-Object System.Drawing.Point(14, 12)
$lblPreset.Size = New-Object System.Drawing.Size(260, 22)
$leftPanel.Controls.Add($lblPreset)

$cmbPreset = New-Object System.Windows.Forms.ComboBox
$cmbPreset.Location = New-Object System.Drawing.Point(14, 38)
$cmbPreset.Size = New-Object System.Drawing.Size(264, 26)
$cmbPreset.DropDownStyle = 'DropDownList'
[void]$cmbPreset.Items.Add('OriginCore (Free Brave Origin Parity)')
[void]$cmbPreset.Items.Add('Sovereign (Recommended Clean + Hardened)')
[void]$cmbPreset.Items.Add('Citadel (Max Exploit Lock + V8 No-JIT)')
$cmbPreset.SelectedIndex = 1
$leftPanel.Controls.Add($cmbPreset)

$lblDoh = New-Object System.Windows.Forms.Label
$lblDoh.Text = 'Encrypted DNS-over-HTTPS (Adblocking)'
$lblDoh.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$lblDoh.Location = New-Object System.Drawing.Point(14, 78)
$lblDoh.Size = New-Object System.Drawing.Size(264, 20)
$leftPanel.Controls.Add($lblDoh)

$cmbDoh = New-Object System.Windows.Forms.ComboBox
$cmbDoh.Location = New-Object System.Drawing.Point(14, 102)
$cmbDoh.Size = New-Object System.Drawing.Size(264, 26)
$cmbDoh.DropDownStyle = 'DropDownList'
@('Unmanaged', 'ControlD', 'AdGuard', 'Quad9', 'Automatic') | ForEach-Object { [void]$cmbDoh.Items.Add($_) }
$cmbDoh.SelectedIndex = 1
$leftPanel.Controls.Add($cmbDoh)

$chkKeepSpeedreader = New-Object System.Windows.Forms.CheckBox
$chkKeepSpeedreader.Text = 'Keep Speedreader (Reader Mode)'
$chkKeepSpeedreader.Location = New-Object System.Drawing.Point(14, 145)
$chkKeepSpeedreader.Size = New-Object System.Drawing.Size(264, 24)
$chkKeepSpeedreader.Checked = $true
$leftPanel.Controls.Add($chkKeepSpeedreader)

$chkKeepWayback = New-Object System.Windows.Forms.CheckBox
$chkKeepWayback.Text = 'Keep Wayback Machine 404 Prompts'
$chkKeepWayback.Location = New-Object System.Drawing.Point(14, 173)
$chkKeepWayback.Size = New-Object System.Drawing.Size(264, 24)
$chkKeepWayback.Checked = $true
$leftPanel.Controls.Add($chkKeepWayback)

$chkKeepTor = New-Object System.Windows.Forms.CheckBox
$chkKeepTor.Text = 'Keep Private Window with Tor'
$chkKeepTor.Location = New-Object System.Drawing.Point(14, 201)
$chkKeepTor.Size = New-Object System.Drawing.Size(264, 24)
$leftPanel.Controls.Add($chkKeepTor)

$chkAllowLna = New-Object System.Windows.Forms.CheckBox
$chkAllowLna.Text = 'Allow Public Sites -> Localhost/LAN'
$chkAllowLna.Location = New-Object System.Drawing.Point(14, 229)
$chkAllowLna.Size = New-Object System.Drawing.Size(264, 24)
$leftPanel.Controls.Add($chkAllowLna)

$chkFixAdblockOnly = New-Object System.Windows.Forms.CheckBox
$chkFixAdblockOnly.Text = 'Turn OFF Adblock-Only Mode (Close Brave)'
$chkFixAdblockOnly.Location = New-Object System.Drawing.Point(14, 268)
$chkFixAdblockOnly.Size = New-Object System.Drawing.Size(270, 24)
$chkFixAdblockOnly.ForeColor = [System.Drawing.Color]::LightSalmon
$leftPanel.Controls.Add($chkFixAdblockOnly)

$chkCleanLayout = New-Object System.Windows.Forms.CheckBox
$chkCleanLayout.Text = 'Apply Clean Vertical Tabs + NTP Layout'
$chkCleanLayout.Location = New-Object System.Drawing.Point(14, 296)
$chkCleanLayout.Size = New-Object System.Drawing.Size(270, 24)
$leftPanel.Controls.Add($chkCleanLayout)

$lblAdminNote = New-Object System.Windows.Forms.Label
$lblAdminNote.Location = New-Object System.Drawing.Point(14, 340)
$lblAdminNote.Size = New-Object System.Drawing.Size(266, 65)
$lblAdminNote.ForeColor = $fgMuted
$lblAdminNote.Text = if (Test-IsAdmin) {
    'Running as Administrator. Preview, Apply, and Restore are unlocked.'
}
else {
    'Standard user mode: Preview & Status work. Run Brave-Free-Origin.bat as Admin to Apply/Undo.'
}
$leftPanel.Controls.Add($lblAdminNote)

# Right checklist of policies
$chkPolicies = New-Object System.Windows.Forms.CheckedListBox
$chkPolicies.Location = New-Object System.Drawing.Point(325, 70)
$chkPolicies.Size = New-Object System.Drawing.Size(565, 420)
$chkPolicies.BackColor = $bgPanel
$chkPolicies.ForeColor = $fgLight
$chkPolicies.BorderStyle = 'FixedSingle'
$chkPolicies.CheckOnClick = $true
$form.Controls.Add($chkPolicies)

# Output log
$txtLog = New-Object System.Windows.Forms.TextBox
$txtLog.Location = New-Object System.Drawing.Point(16, 502)
$txtLog.Size = New-Object System.Drawing.Size(874, 82)
$txtLog.Multiline = $true
$txtLog.ScrollBars = 'Vertical'
$txtLog.ReadOnly = $true
$txtLog.BackColor = [System.Drawing.Color]::FromArgb(16, 16, 20)
$txtLog.ForeColor = [System.Drawing.Color]::LightGreen
$txtLog.Font = New-Object System.Drawing.Font('Consolas', 8.5)
$form.Controls.Add($txtLog)

function Get-SelectedPresetKey {
    switch ($cmbPreset.SelectedIndex) {
        0 { return 'OriginCore' }
        2 { return 'Citadel' }
        default { return 'Sovereign' }
    }
}

function Update-PolicyChecklist {
    $presetKey = Get-SelectedPresetKey
    $excluded = New-Object System.Collections.Generic.List[string]
    if ($chkKeepSpeedreader.Checked) { [void]$excluded.Add('BraveSpeedreaderEnabled') }
    if ($chkKeepWayback.Checked) { [void]$excluded.Add('BraveWaybackMachineEnabled') }
    if ($chkKeepTor.Checked) { [void]$excluded.Add('TorDisabled') }
    if ($chkAllowLna.Checked) { [void]$excluded.Add('LocalNetworkAccessBlockedForUrls') }

    $selectedMap = Resolve-PresetPolicyMap -Manifest $manifest -PresetName $presetKey -TargetPlatform 'Windows' -ExcludePolicies $excluded.ToArray()
    Add-DohPolicies -PolicyMap $selectedMap -Manifest $manifest -Provider ([string]$cmbDoh.SelectedItem)

    $chkPolicies.Items.Clear()
    $script:rowMap = @{}
    foreach ($pName in $manifest.policies.PSObject.Properties.Name) {
        $pDef = $manifest.policies.$pName
        if ($pDef.platforms -notcontains 'Windows') { continue }
        $label = "$pName  [$($pDef.category)] - $($pDef.description)"
        $idx = $chkPolicies.Items.Add($label)
        $isChecked = $selectedMap.Contains($pName)
        $chkPolicies.SetItemChecked($idx, $isChecked)
        $script:rowMap[$label] = [pscustomobject]@{
            Name        = $pName
            Type        = [string]$pDef.type
            Value       = (ConvertTo-PlatformValue -Definition $pDef -TargetPlatform 'Windows')
            Category    = [string]$pDef.category
            Description = [string]$pDef.description
        }
    }

    foreach ($dohKey in @('DnsOverHttpsMode', 'DnsOverHttpsTemplates')) {
        if ($selectedMap.Contains($dohKey)) {
            $e = $selectedMap[$dohKey]
            $label = "$dohKey  [$($e.category)] - $($e.description)"
            $idx = $chkPolicies.Items.Add($label)
            $chkPolicies.SetItemChecked($idx, $true)
            $script:rowMap[$label] = $e
        }
    }

    $health = Get-BraveProfileHealth
    $aboText = if ($health.AdblockOnlyMode) { 'WARN: Adblock-Only Mode is ON' } else { 'OK: Standard Shields Active' }
    $runningText = if ($health.BraveRunning) { 'Brave Running (close before profile edits)' } else { 'Brave Closed' }
    $statusBanner.Text = "$aboText  |  $runningText  |  Selected: $($chkPolicies.CheckedItems.Count) policies"
    if ($health.AdblockOnlyMode) { $chkFixAdblockOnly.Checked = $true }
}

$cmbPreset.Add_SelectedIndexChanged({ Update-PolicyChecklist })
$cmbDoh.Add_SelectedIndexChanged({ Update-PolicyChecklist })
$chkKeepSpeedreader.Add_CheckedChanged({ Update-PolicyChecklist })
$chkKeepWayback.Add_CheckedChanged({ Update-PolicyChecklist })
$chkKeepTor.Add_CheckedChanged({ Update-PolicyChecklist })
$chkAllowLna.Add_CheckedChanged({ Update-PolicyChecklist })

function Get-CheckedPolicies {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($item in $chkPolicies.CheckedItems) {
        $key = [string]$item
        if ($script:rowMap.ContainsKey($key)) {
            [void]$list.Add($script:rowMap[$key])
        }
    }
    return $list.ToArray()
}

# Bottom action buttons
function New-ActionButton([string]$Text, [int]$X, [System.Drawing.Color]$Bg) {
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text
    $btn.Location = New-Object System.Drawing.Point($X, 595)
    $btn.Size = New-Object System.Drawing.Size(166, 34)
    $btn.FlatStyle = 'Flat'
    $btn.BackColor = $Bg
    $btn.ForeColor = $fgLight
    $btn.FlatAppearance.BorderSize = 0
    return $btn
}

$btnPreview = New-ActionButton 'Preview (Dry-Run)' 16 ([System.Drawing.Color]::FromArgb(55, 65, 81))
$btnApply = New-ActionButton 'Apply to Brave' 192 $accentOrange
$btnUndo = New-ActionButton 'Restore Backup' 368 ([System.Drawing.Color]::FromArgb(153, 27, 27))
$btnPolicyPage = New-ActionButton 'Open brave://policy' 544 ([System.Drawing.Color]::FromArgb(37, 99, 235))
$btnStatus = New-ActionButton 'Refresh Status' 724 ([System.Drawing.Color]::FromArgb(55, 65, 81))

$form.Controls.AddRange(@($btnPreview, $btnApply, $btnUndo, $btnPolicyPage, $btnStatus))

$btnPreview.Add_Click({
    $selected = Get-CheckedPolicies
    $curr = Get-CurrentRegistryPolicies -RegPath $regPath
    $lines = New-Object System.Collections.Generic.List[string]
    [void]$lines.Add("=== DRY-RUN PREVIEW ($($selected.Count) policies checked) ===")
    foreach ($entry in $selected) {
        $v = ConvertTo-Json -InputObject $entry.Value -Compress
        $match = ($curr.Contains($entry.Name) -and ((ConvertTo-Json -InputObject $curr[$entry.Name] -Compress) -eq $v))
        [void]$lines.Add("$(if ($match) { '[ALREADY SET]' } else { '[WOULD SET]  ' }) $($entry.Name) = $v")
    }
    $txtLog.Text = ($lines -join "`r`n")
})

$btnApply.Add_Click({
    try {
        Assert-AdminForWrite
        $selected = Get-CheckedPolicies
        $backup = Save-RegistryBackup -RegPath $regPath -BackupDir $BackupDir -ManagedPolicyNames ($selected | ForEach-Object { $_.Name })
        $lines = New-Object System.Collections.Generic.List[string]
        [void]$lines.Add("[Backup] $backup")
        foreach ($entry in $selected) {
            Set-RegistryPolicyValue -RegPath $regPath -PolicyDef $entry
            [void]$lines.Add("[SET] $($entry.Name) = $(ConvertTo-Json -InputObject $entry.Value -Compress)")
        }
        $jsonMsgs = Update-LocalBraveJsonFiles -BackupDir $BackupDir -DisableAdblockOnly:$chkFixAdblockOnly.Checked -CleanLayout:$chkCleanLayout.Checked -DoApply
        foreach ($m in $jsonMsgs) { [void]$lines.Add($m) }
        [void]$lines.Add('[DONE] Restart Brave completely and open brave://policy to verify Status: OK.')
        [void]$lines.Add('[NEXT] Optional zero-ad boost: paste filters\filter-lists.txt into brave://settings/shields/filters and turn ON Containers in brave://settings/braveContent.')
        $txtLog.Text = ($lines -join "`r`n")
        Update-PolicyChecklist
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Apply Error', 'OK', 'Error') | Out-Null
    }
})

$btnUndo.Add_Click({
    try {
        Assert-AdminForWrite
        $res = Invoke-RestoreBackup -RegPath $regPath -BackupDir $BackupDir -BackupSelector 'Latest' -DoApply
        $txtLog.Text = ($res.Lines -join "`r`n")
        Update-PolicyChecklist
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Restore Error', 'OK', 'Error') | Out-Null
    }
})

$btnPolicyPage.Add_Click({
    Start-Process 'brave.exe' 'brave://policy' -ErrorAction SilentlyContinue
})

$btnStatus.Add_Click({
    Update-PolicyChecklist
    $curr = Get-CurrentRegistryPolicies -RegPath $regPath
    $txtLog.Text = "Current HKLM policies active: $($curr.Count).`r`n" + (($curr.Keys | ForEach-Object { "$_ = $(ConvertTo-Json -InputObject $curr[$_] -Compress)" }) -join "`r`n")
})

Update-PolicyChecklist

if ($HeadlessSelfTest) {
    Write-Output "[OK GUI] Form constructed cleanly ($($chkPolicies.Items.Count) checklist items, $($chkPolicies.CheckedItems.Count) checked for Sovereign)."
    $form.Dispose()
    return
}

[void]$form.ShowDialog()
