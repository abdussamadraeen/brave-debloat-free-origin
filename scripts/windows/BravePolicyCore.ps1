#requires -Version 5.1
# Shared core functions for BraveClean (CLI and desktop GUI).

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Assert-AdminForWrite {
    if (-not (Test-IsAdmin)) {
        throw "Administrator privileges are required to modify HKLM registry policies. Re-run PowerShell or BraveClean.bat as Administrator."
    }
}

function Test-BraveRunning {
    return $null -ne (Get-Process -Name 'brave' -ErrorAction SilentlyContinue)
}

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $enc)
}

function Get-BraveManifest {
    param([Parameter(Mandatory = $true)][string]$ManifestPath)
    if (-not (Test-Path -LiteralPath $ManifestPath)) {
        throw "Policy manifest not found at $ManifestPath"
    }
    return (Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json)
}

function Resolve-PresetCanonicalName {
    param(
        [Parameter(Mandatory = $true)]$Manifest,
        [Parameter(Mandatory = $true)][string]$PresetName
    )
    if ($null -ne $Manifest.presets.PSObject.Properties[$PresetName]) { return $PresetName }
    if ($null -ne $Manifest.PSObject.Properties['presetAliases'] -and $null -ne $Manifest.presetAliases) {
        $aliasProp = $Manifest.presetAliases.PSObject.Properties[$PresetName]
        if ($null -ne $aliasProp -and $null -ne $Manifest.presets.PSObject.Properties[[string]$aliasProp.Value]) {
            return [string]$aliasProp.Value
        }
    }
    throw "Unknown preset '$PresetName' in config/policies.json."
}

function ConvertTo-PlatformValue {
    param(
        [Parameter(Mandatory = $true)]$Definition,
        [Parameter(Mandatory = $true)][ValidateSet('Windows', 'Linux', 'macOS')][string]$TargetPlatform
    )

    if ($Definition.type -eq 'List') {
        return , [string[]]@($Definition.value)
    }

    if ($TargetPlatform -eq 'Windows') {
        if ($Definition.type -eq 'Bool') { return [int]([bool]$Definition.value) }
        if ($Definition.type -eq 'Int') { return [int]$Definition.value }
        return [string]$Definition.value
    }

    if ($Definition.type -eq 'Bool') { return [bool]$Definition.value }
    if ($Definition.type -eq 'Int') { return [int]$Definition.value }
    return [string]$Definition.value
}

function Resolve-PresetPolicyMap {
    param(
        [Parameter(Mandatory = $true)]$Manifest,
        [Parameter(Mandatory = $true)][string]$PresetName,
        [ValidateSet('Windows', 'Linux', 'macOS')][string]$TargetPlatform = 'Windows',
        [string[]]$ExcludePolicies = @()
    )

    $canonical = Resolve-PresetCanonicalName -Manifest $Manifest -PresetName $PresetName
    $visited = @{}
    $orderedNames = New-Object System.Collections.Generic.List[string]

    function Expand-Preset([string]$Name) {
        $resolved = Resolve-PresetCanonicalName -Manifest $Manifest -PresetName $Name
        if ($visited.ContainsKey($resolved)) { return }
        $visited[$resolved] = $true
        $rawList = $Manifest.presets.$resolved
        foreach ($item in $rawList) {
            if ($item.StartsWith('@')) {
                Expand-Preset $item.Substring(1)
            }
            elseif (-not $orderedNames.Contains($item)) {
                [void]$orderedNames.Add($item)
            }
        }
    }

    Expand-Preset $canonical

    $result = [ordered]@{}
    foreach ($name in $orderedNames) {
        if ($ExcludePolicies -contains $name) { continue }
        $def = $Manifest.policies.$name
        if ($null -eq $def) { throw "Policy '$name' missing from manifest definitions." }
        if ($def.platforms -notcontains $TargetPlatform) { continue }
        $result[$name] = [pscustomobject]@{
            Name        = $name
            Title       = [string]$def.title
            Risk        = [string]$def.risk
            Type        = [string]$def.type
            Value       = (ConvertTo-PlatformValue -Definition $def -TargetPlatform $TargetPlatform)
            Category    = [string]$def.category
            Description = [string]$def.description
        }
    }

    return $result
}

function Add-DohPolicies {
    param(
        [Parameter(Mandatory = $true)]$PolicyMap,
        [Parameter(Mandatory = $true)]$Manifest,
        [Parameter(Mandatory = $true)][string]$Provider,
        [string]$CustomUrl = ''
    )

    if ($Provider -eq 'Unmanaged') { return }

    if ($Provider -eq 'Custom') {
        if ([string]::IsNullOrWhiteSpace($CustomUrl) -or -not ($CustomUrl -match '^https://')) {
            throw "Custom DoH URL must start with https://"
        }
        $mode = 'secure'
        $tpl = $CustomUrl.Trim()
    }
    else {
        $entry = $Manifest.dohProviders.$Provider
        if ($null -eq $entry) { throw "Unknown DoH provider '$Provider'." }
        $mode = [string]$entry.mode
        $tpl = [string]$entry.template
    }

    $PolicyMap['DnsOverHttpsMode'] = [pscustomobject]@{
        Name        = 'DnsOverHttpsMode'
        Title       = 'Enable Encrypted DNS-over-HTTPS'
        Risk        = 'Safe'
        Type        = 'String'
        Value       = $mode
        Category    = 'Network & DNS'
        Description = "Sets Brave encrypted DNS mode to '$mode'."
    }
    if (-not [string]::IsNullOrWhiteSpace($tpl)) {
        $PolicyMap['DnsOverHttpsTemplates'] = [pscustomobject]@{
            Name        = 'DnsOverHttpsTemplates'
            Title       = 'Use Ad-Blocking DNS Resolver'
            Risk        = 'Safe'
            Type        = 'String'
            Value       = $tpl
            Category    = 'Network & DNS'
            Description = "Routes DNS queries through: $tpl"
        }
    }
}

function Get-CurrentRegistryPolicies {
    param([Parameter(Mandatory = $true)][string]$RegPath)

    $found = [ordered]@{}
    if (-not (Test-Path -LiteralPath $RegPath)) { return $found }

    $props = Get-ItemProperty -LiteralPath $RegPath -ErrorAction SilentlyContinue
    if ($null -ne $props) {
        foreach ($p in $props.PSObject.Properties) {
            if ($p.Name -in @('PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider')) { continue }
            $found[$p.Name] = $p.Value
        }
    }

    Get-ChildItem -LiteralPath $RegPath -ErrorAction SilentlyContinue | ForEach-Object {
        $subProps = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
        $listItems = @()
        if ($null -ne $subProps) {
            $subProps.PSObject.Properties |
                Where-Object { $_.Name -match '^\d+$' } |
                Sort-Object { [int]$_.Name } |
                ForEach-Object { $listItems += [string]$_.Value }
        }
        $found[$_.PSChildName] = $listItems
    }

    return $found
}

function Set-RegistryPolicyValue {
    param(
        [Parameter(Mandatory = $true)][string]$RegPath,
        [Parameter(Mandatory = $true)]$PolicyDef
    )

    if (-not (Test-Path -LiteralPath $RegPath)) {
        New-Item -Path $RegPath -Force | Out-Null
    }

    $name = $PolicyDef.Name
    if ($PolicyDef.Type -eq 'List') {
        $listKey = Join-Path $RegPath $name
        if (Test-Path -LiteralPath $listKey) { Remove-Item -LiteralPath $listKey -Recurse -Force }
        if ($null -ne (Get-ItemProperty -LiteralPath $RegPath -Name $name -ErrorAction SilentlyContinue)) {
            Remove-ItemProperty -LiteralPath $RegPath -Name $name -Force
        }
        New-Item -Path $listKey -Force | Out-Null
        $idx = 1
        foreach ($item in $PolicyDef.Value) {
            Set-ItemProperty -LiteralPath $listKey -Name ([string]$idx) -Value ([string]$item) -Type String -Force
            $idx++
        }
    }
    elseif ($PolicyDef.Type -eq 'String') {
        Set-ItemProperty -LiteralPath $RegPath -Name $name -Value ([string]$PolicyDef.Value) -Type String -Force
    }
    else {
        Set-ItemProperty -LiteralPath $RegPath -Name $name -Value ([int]$PolicyDef.Value) -Type DWord -Force
    }
}

function Remove-RegistryPolicyValue {
    param(
        [Parameter(Mandatory = $true)][string]$RegPath,
        [Parameter(Mandatory = $true)][string]$Name
    )

    $listKey = Join-Path $RegPath $Name
    if (Test-Path -LiteralPath $listKey) {
        Remove-Item -LiteralPath $listKey -Recurse -Force
    }
    if ($null -ne (Get-ItemProperty -LiteralPath $RegPath -Name $Name -ErrorAction SilentlyContinue)) {
        Remove-ItemProperty -LiteralPath $RegPath -Name $Name -Force
    }
}

function Save-RegistryBackup {
    param(
        [Parameter(Mandatory = $true)][string]$RegPath,
        [Parameter(Mandatory = $true)][string]$BackupDir,
        [Parameter(Mandatory = $true)]$ManagedPolicyNames
    )

    if (-not (Test-Path -LiteralPath $BackupDir)) {
        New-Item -Path $BackupDir -ItemType Directory -Force | Out-Null
    }

    $current = Get-CurrentRegistryPolicies -RegPath $RegPath
    $snapshot = [ordered]@{
        createdAt     = (Get-Date).ToString('o')
        registryPath  = $RegPath
        managedNames  = @($ManagedPolicyNames)
        priorValues   = $current
    }

    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $file = Join-Path $BackupDir "brave-policy-backup-$stamp.json"
    Write-Utf8NoBom -Path $file -Content ($snapshot | ConvertTo-Json -Depth 10)
    return $file
}

function Invoke-RestoreBackup {
    param(
        [Parameter(Mandatory = $true)][string]$RegPath,
        [Parameter(Mandatory = $true)][string]$BackupDir,
        [Parameter(Mandatory = $true)][string]$BackupSelector,
        [switch]$DoApply
    )

    $targetFile = $null
    if ($BackupSelector -eq 'Latest') {
        if (-not (Test-Path -LiteralPath $BackupDir)) {
            throw "No backups folder found at '$BackupDir'."
        }
        $latest = Get-ChildItem -LiteralPath $BackupDir -Filter 'brave-policy-backup-*.json' |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($null -eq $latest) { throw "No backup files found in '$BackupDir'." }
        $targetFile = $latest.FullName
    }
    else {
        $targetFile = $BackupSelector
        if (-not (Test-Path -LiteralPath $targetFile)) { throw "Backup file not found: $targetFile" }
    }

    $backup = Get-Content -LiteralPath $targetFile -Raw | ConvertFrom-Json
    $prior = $backup.priorValues
    $current = Get-CurrentRegistryPolicies -RegPath $RegPath
    $actions = New-Object System.Collections.Generic.List[string]

    [void]$actions.Add("[Undo] Source backup: $targetFile")

    foreach ($k in $current.Keys) {
        if (-not ($prior.PSObject.Properties.Name -contains $k)) {
            if ($DoApply) {
                Remove-RegistryPolicyValue -RegPath $RegPath -Name $k
                [void]$actions.Add("  [Removed] $k")
            }
            else {
                [void]$actions.Add("  [Dry-Run] Would remove $k")
            }
        }
    }

    foreach ($prop in $prior.PSObject.Properties) {
        $k = $prop.Name
        $val = $prop.Value
        $type = if ($val -is [System.Array]) { 'List' } elseif ($val -is [string]) { 'String' } else { 'Int' }
        $def = [pscustomobject]@{ Name = $k; Type = $type; Value = $val }
        if ($DoApply) {
            Set-RegistryPolicyValue -RegPath $RegPath -PolicyDef $def
            [void]$actions.Add("  [Restored] $k")
        }
        else {
            [void]$actions.Add("  [Dry-Run] Would restore $k = $(ConvertTo-Json -InputObject $val -Compress)")
        }
    }

    return [pscustomobject]@{
        BackupFile = $targetFile
        Lines      = $actions.ToArray()
    }
}

function Set-JsonNestedProperty {
    param(
        [Parameter(Mandatory = $true)]$Root,
        [Parameter(Mandatory = $true)][string[]]$PathSegments,
        [Parameter(Mandatory = $true)]$Value
    )

    $curr = $Root
    for ($i = 0; $i -lt ($PathSegments.Count - 1); $i++) {
        $seg = $PathSegments[$i]
        $prop = $curr.PSObject.Properties[$seg]
        if ($null -eq $prop -or $null -eq $prop.Value) {
            $child = [pscustomobject]@{}
            if ($null -eq $prop) {
                $curr | Add-Member -NotePropertyName $seg -NotePropertyValue $child
            }
            else {
                $prop.Value = $child
            }
        }
        $curr = $curr.PSObject.Properties[$seg].Value
    }
    $leaf = $PathSegments[-1]
    if ($null -eq $curr.PSObject.Properties[$leaf]) {
        $curr | Add-Member -NotePropertyName $leaf -NotePropertyValue $Value
    }
    else {
        $curr.PSObject.Properties[$leaf].Value = $Value
    }
}

function Get-JsonNestedProperty {
    param(
        [Parameter(Mandatory = $false)]$Root,
        [Parameter(Mandatory = $true)][string[]]$PathSegments,
        $Default = $null
    )

    $curr = $Root
    foreach ($seg in $PathSegments) {
        if ($null -eq $curr -or $null -eq $curr.PSObject) { return $Default }
        $prop = $curr.PSObject.Properties[$seg]
        if ($null -eq $prop) { return $Default }
        $curr = $prop.Value
    }
    if ($null -eq $curr) { return $Default }
    return $curr
}

function Resolve-BraveExePath {
    $candidates = @(
        (Join-Path $env:ProgramFiles 'BraveSoftware\Brave-Browser\Application\brave.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'BraveSoftware\Brave-Browser\Application\brave.exe'),
        (Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\Application\brave.exe')
    )
    foreach ($c in $candidates) {
        if (-not [string]::IsNullOrWhiteSpace($c) -and (Test-Path -LiteralPath $c)) {
            return $c
        }
    }
    $cmd = Get-Command 'brave.exe' -ErrorAction SilentlyContinue
    if ($null -ne $cmd) { return $cmd.Source }
    return $null
}

function Get-BraveProfileHealth {
    param(
        [string]$UserDataDir = (Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data')
    )

    $localStatePath = Join-Path $UserDataDir 'Local State'
    $prefsPath = Join-Path $UserDataDir 'Default\Preferences'

    $adblockOnly = $false
    $verticalTabs = $false
    $containers = $false

    if (Test-Path -LiteralPath $localStatePath) {
        try {
            $raw = Get-Content -LiteralPath $localStatePath -Raw
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                $ls = $raw | ConvertFrom-Json
                $adblockOnly = [bool](Get-JsonNestedProperty -Root $ls -PathSegments @('brave', 'shields', 'adblock_only_mode_enabled') -Default $false)
            }
        }
        catch {
            $adblockOnly = $false
        }
    }

    if (Test-Path -LiteralPath $prefsPath) {
        try {
            $raw = Get-Content -LiteralPath $prefsPath -Raw
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                $prefs = $raw | ConvertFrom-Json
                $verticalTabs = [bool](Get-JsonNestedProperty -Root $prefs -PathSegments @('brave', 'tabs', 'vertical_tabs_enabled') -Default $false)
                $containers = [bool](Get-JsonNestedProperty -Root $prefs -PathSegments @('brave', 'containers', 'enabled') -Default $false)
            }
        }
        catch {
            $verticalTabs = $false
            $containers = $false
        }
    }

    return [pscustomobject]@{
        AdblockOnlyMode = $adblockOnly
        VerticalTabs    = $verticalTabs
        Containers      = $containers
        BraveRunning    = (Test-BraveRunning)
        BraveInstalled  = ($null -ne (Resolve-BraveExePath))
    }
}

function Update-LocalBraveJsonFiles {
    param(
        [Parameter(Mandatory = $true)][string]$BackupDir,
        [string]$UserDataDir = (Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data'),
        [switch]$DisableAdblockOnly,
        [switch]$CleanLayout,
        [switch]$DoApply
    )

    $messages = New-Object System.Collections.Generic.List[string]
    if (-not $DisableAdblockOnly -and -not $CleanLayout) { return $messages.ToArray() }

    if ($DoApply -and ($UserDataDir -eq (Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data')) -and (Test-BraveRunning)) {
        throw "Close all Brave windows/processes before modifying Local State or Preferences."
    }

    $localStatePath = Join-Path $UserDataDir 'Local State'
    $profilePrefsPaths = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $UserDataDir) {
        Get-ChildItem -LiteralPath $UserDataDir -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(Default|Profile \d+)$' } |
            ForEach-Object {
                $pFile = Join-Path $_.FullName 'Preferences'
                if (Test-Path -LiteralPath $pFile) { [void]$profilePrefsPaths.Add($pFile) }
            }
    }

    if ($DisableAdblockOnly -and (Test-Path -LiteralPath $localStatePath)) {
        if ($DoApply) {
            if (-not (Test-Path -LiteralPath $BackupDir)) { New-Item -Path $BackupDir -ItemType Directory -Force | Out-Null }
            $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
            Copy-Item -LiteralPath $localStatePath -Destination (Join-Path $BackupDir "LocalState-$stamp.bak") -Force
            $ls = Get-Content -LiteralPath $localStatePath -Raw | ConvertFrom-Json
            Set-JsonNestedProperty -Root $ls -PathSegments @('brave', 'shields', 'adblock_only_mode_enabled') -Value $false
            Write-Utf8NoBom -Path $localStatePath -Content ($ls | ConvertTo-Json -Depth 100 -Compress)
            [void]$messages.Add("[Fixed] Disabled Adblock-Only mode in Local State.")
        }
        else {
            [void]$messages.Add("[Dry-Run] Would set brave.shields.adblock_only_mode_enabled = false in Local State.")
        }
    }

    if ($CleanLayout -and $profilePrefsPaths.Count -gt 0) {
        if ($DoApply) {
            if (-not (Test-Path -LiteralPath $BackupDir)) { New-Item -Path $BackupDir -ItemType Directory -Force | Out-Null }
            $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
            foreach ($prefsPath in $profilePrefsPaths) {
                $profName = Split-Path (Split-Path $prefsPath -Parent) -Leaf
                Copy-Item -LiteralPath $prefsPath -Destination (Join-Path $BackupDir "$profName-Preferences-$stamp.bak") -Force
                $p = Get-Content -LiteralPath $prefsPath -Raw | ConvertFrom-Json
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'brave_ads', 'sponsored', 'enabled') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'new_tab_page', 'show_brave_news') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'new_tab_page', 'show_brave_vpn') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'new_tab_page', 'show_rewards') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'new_tab_page', 'show_stats') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'new_tab_page', 'show_together') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'today', 'opted_in') -Value $false
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'tabs', 'vertical_tabs_enabled') -Value $true
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'tabs', 'vertical_tabs_collapsed') -Value $true
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'tabs', 'vertical_tabs_floating_enabled') -Value $true
                Set-JsonNestedProperty -Root $p -PathSegments @('brave', 'sidebar', 'sidebar_show_option') -Value 3
                Write-Utf8NoBom -Path $prefsPath -Content ($p | ConvertTo-Json -Depth 100 -Compress)
                [void]$messages.Add("[Applied] Vertical tabs, clean New Tab & minimal sidebar updated in $profName\Preferences.")
            }
        }
        else {
            [void]$messages.Add("[Dry-Run] Would enable vertical tabs, clean New Tab & minimal sidebar across $($profilePrefsPaths.Count) profile(s).")
        }
    }

    return $messages.ToArray()
}
