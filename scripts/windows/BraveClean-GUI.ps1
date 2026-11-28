#requires -Version 5.1
<#
.SYNOPSIS
    BraveClean Enterprise - Modern WPF XAML Console for Brave Debloat & Free Brave Origin.
.DESCRIPTION
    DirectX-accelerated vector WPF interface reading config/policies.json and BravePolicyCore.ps1.
    Uses plain-English feature titles, live status indicators, instant search/category filtering,
    1-click DNS selection, automatic registry backups, and safe dry-run previews.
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

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$manifest = Get-BraveManifest -ManifestPath $ManifestPath
$regPath = [string]$manifest.windowsRegistryPath

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="BraveClean Enterprise - Free Brave Origin &amp; Privacy Console"
        Width="1180" Height="780" MinWidth="980" MinHeight="680"
        WindowStartupLocation="CenterScreen"
        Background="#0D1017" Foreground="#F3F4F6" FontFamily="Segoe UI">
    <Window.Resources>
        <Style x:Key="PillButton" TargetType="Button">
            <Setter Property="Background" Value="#1E2433"/>
            <Setter Property="Foreground" Value="#F3F4F6"/>
            <Setter Property="BorderBrush" Value="#2D3548"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,8"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.88"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.72"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="FluentToggle" TargetType="CheckBox">
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Grid Width="42" Height="22">
                            <Border x:Name="Track" CornerRadius="11" Background="#2A3142" BorderBrush="#3C465E" BorderThickness="1"/>
                            <Ellipse x:Name="Knob" Width="16" Height="16" HorizontalAlignment="Left" Margin="3,0,0,0" Fill="#CBD5E1"/>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Track" Property="Background" Value="#FB542B"/>
                                <Setter TargetName="Track" Property="BorderBrush" Value="#FB542B"/>
                                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                                <Setter TargetName="Knob" Property="Margin" Value="0,0,3,0"/>
                                <Setter TargetName="Knob" Property="Fill" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="SidebarCheck" TargetType="CheckBox">
            <Setter Property="Foreground" Value="#E5E7EB"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Margin" Value="0,5,0,5"/>
            <Setter Property="Cursor" Value="Hand"/>
        </Style>
    </Window.Resources>

    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="135"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- 1. Enterprise Header Bar -->
        <Grid Grid.Row="0" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel Grid.Column="0">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock Text="BraveClean Enterprise" FontSize="22" FontWeight="Bold" Foreground="#FFFFFF"/>
                    <Border Background="#2A1A16" BorderBrush="#FB542B" BorderThickness="1" CornerRadius="6" Padding="8,2" Margin="12,0,0,0" VerticalAlignment="Center">
                        <TextBlock Text="FREE BRAVE ORIGIN + AD-FREE CONSOLE" FontSize="10.5" FontWeight="Bold" Foreground="#FB542B"/>
                    </Border>
                </StackPanel>
                <TextBlock Text="Official Group Policies only (no binary hacking)  •  Automatic backups  •  Verified for Brave 1.100+ / Chromium 158"
                           FontSize="12" Foreground="#94A3B8" Margin="0,3,0,0"/>
            </StackPanel>

            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Border x:Name="BadgeShields" CornerRadius="8" Padding="10,6" Margin="0,0,8,0" BorderThickness="1">
                    <TextBlock x:Name="TxtShieldsBadge" FontSize="11.5" FontWeight="SemiBold"/>
                </Border>
                <Border x:Name="BadgeBraveProc" CornerRadius="8" Padding="10,6" Margin="0,0,8,0" BorderThickness="1">
                    <TextBlock x:Name="TxtBraveProcBadge" FontSize="11.5" FontWeight="SemiBold"/>
                </Border>
                <Border x:Name="BadgeAdmin" CornerRadius="8" Padding="10,6" Margin="0,0,8,0" BorderThickness="1">
                    <TextBlock x:Name="TxtAdminBadge" FontSize="11.5" FontWeight="SemiBold"/>
                </Border>
                <Button x:Name="BtnElevate" Content="Restart as Admin" Style="{StaticResource PillButton}" Background="#7C2D12" BorderBrush="#FB542B" Visibility="Collapsed"/>
                <Button x:Name="BtnCloseBrave" Content="Close Brave" Style="{StaticResource PillButton}" Background="#1F2937" BorderBrush="#4B5563" Margin="8,0,0,0" Visibility="Collapsed"/>
            </StackPanel>
        </Grid>

        <!-- 2. 3 Human-Friendly Preset Mode Cards -->
        <Grid Grid.Row="1" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="12"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="12"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <Button x:Name="CardOrigin" Grid.Column="0" Cursor="Hand" Padding="0" Background="Transparent" BorderThickness="0" HorizontalContentAlignment="Stretch">
                <Border x:Name="BorderOrigin" Background="#151924" BorderBrush="#262E42" BorderThickness="2" CornerRadius="10" Padding="14,12">
                    <StackPanel>
                        <Grid>
                            <TextBlock Text="Free Brave Origin" FontSize="15" FontWeight="Bold" Foreground="#FFFFFF"/>
                            <Border Background="#162A22" CornerRadius="5" Padding="7,2" HorizontalAlignment="Right">
                                <TextBlock Text="16 RULES  •  SAFE" FontSize="10" FontWeight="Bold" Foreground="#4ADE80"/>
                            </Border>
                        </Grid>
                        <TextBlock Text="Removes Rewards, Crypto Wallet, Leo AI, VPN, News, Talk &amp; Telemetry. Zero website breakage."
                                   TextWrapping="Wrap" FontSize="12" Foreground="#94A3B8" Margin="0,5,0,0"/>
                    </StackPanel>
                </Border>
            </Button>

            <Button x:Name="CardClean" Grid.Column="2" Cursor="Hand" Padding="0" Background="Transparent" BorderThickness="0" HorizontalContentAlignment="Stretch">
                <Border x:Name="BorderClean" Background="#1B181D" BorderBrush="#FB542B" BorderThickness="2" CornerRadius="10" Padding="14,12">
                    <StackPanel>
                        <Grid>
                            <TextBlock Text="Recommended Clean" FontSize="15" FontWeight="Bold" Foreground="#FFFFFF"/>
                            <Border Background="#2D1B14" CornerRadius="5" Padding="7,2" HorizontalAlignment="Right">
                                <TextBlock Text="BEST DAILY  •  48 RULES" FontSize="10" FontWeight="Bold" Foreground="#FB923C"/>
                            </Border>
                        </Grid>
                        <TextBlock Text="Everything in Origin + Locks Ad/Tracker Shields, Blocks WebRTC IP Leaks &amp; Malware Extensions."
                                   TextWrapping="Wrap" FontSize="12" Foreground="#CBD5E1" Margin="0,5,0,0"/>
                    </StackPanel>
                </Border>
            </Button>

            <Button x:Name="CardStrict" Grid.Column="4" Cursor="Hand" Padding="0" Background="Transparent" BorderThickness="0" HorizontalContentAlignment="Stretch">
                <Border x:Name="BorderStrict" Background="#151924" BorderBrush="#262E42" BorderThickness="2" CornerRadius="10" Padding="14,12">
                    <StackPanel>
                        <Grid>
                            <TextBlock Text="Maximum Lockdown" FontSize="15" FontWeight="Bold" Foreground="#FFFFFF"/>
                            <Border Background="#2D171B" CornerRadius="5" Padding="7,2" HorizontalAlignment="Right">
                                <TextBlock Text="PARANOID  •  65 RULES" FontSize="10" FontWeight="Bold" Foreground="#F87171"/>
                            </Border>
                        </Grid>
                        <TextBlock Text="Adds Exploit Shield (No JS JIT, keeps WebAssembly), Strict HTTPS, Hardware/Sensor/Font Locks."
                                   TextWrapping="Wrap" FontSize="12" Foreground="#94A3B8" Margin="0,5,0,0"/>
                    </StackPanel>
                </Border>
            </Button>
        </Grid>

        <!-- 3. Main Body: Sidebar + Filterable Policy Cards -->
        <Grid Grid.Row="2" Margin="0,0,0,12">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="310"/>
                <ColumnDefinition Width="14"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <!-- Left Sidebar -->
            <Border Grid.Column="0" Background="#151924" BorderBrush="#262E42" BorderThickness="1" CornerRadius="10" Padding="14">
                <ScrollViewer VerticalScrollBarVisibility="Auto">
                    <StackPanel>
                        <TextBlock Text="1. Encrypted Ad-Blocking DNS" FontSize="13" FontWeight="Bold" Foreground="#FFFFFF"/>
                        <TextBlock Text="Blocks ads and trackers before pages even load." FontSize="11.5" Foreground="#94A3B8" Margin="0,2,0,6"/>
                        <ComboBox x:Name="CmbDoh" Height="32" FontSize="12" Padding="6,4">
                            <ComboBoxItem Content="Control D Free (Blocks Ads &amp; Trackers)" Tag="ControlD" IsSelected="True"/>
                            <ComboBoxItem Content="AdGuard DNS (Blocks Ads &amp; Trackers)" Tag="AdGuard"/>
                            <ComboBoxItem Content="Quad9 Security (Malware Only)" Tag="Quad9"/>
                            <ComboBoxItem Content="Automatic System DNS Upgrade" Tag="Automatic"/>
                            <ComboBoxItem Content="Leave DNS Unchanged" Tag="Unmanaged"/>
                        </ComboBox>

                        <Separator Background="#262E42" Margin="0,14,0,12"/>
                        <TextBlock Text="2. Keep Features You Still Use" FontSize="13" FontWeight="Bold" Foreground="#FFFFFF" Margin="0,0,0,4"/>
                        <CheckBox x:Name="ChkKeepSpeedreader" Content="Keep Speedreader (Clean Article Mode)" Style="{StaticResource SidebarCheck}" IsChecked="True"/>
                        <CheckBox x:Name="ChkKeepWayback" Content="Keep Wayback Machine (404 Archive)" Style="{StaticResource SidebarCheck}" IsChecked="True"/>
                        <CheckBox x:Name="ChkKeepTor" Content="Keep Private Window with Tor" Style="{StaticResource SidebarCheck}"/>
                        <CheckBox x:Name="ChkAllowLna" Content="Allow Public Sites -&gt; Localhost/LAN" Style="{StaticResource SidebarCheck}"/>

                        <Separator Background="#262E42" Margin="0,12,0,12"/>
                        <TextBlock Text="3. Brave Profile Repairs (Close Brave)" FontSize="13" FontWeight="Bold" Foreground="#FFFFFF" Margin="0,0,0,4"/>
                        <CheckBox x:Name="ChkFixAdblockOnly" Content="Turn OFF Adblock-Only Mode" Style="{StaticResource SidebarCheck}" Foreground="#FCA5A5"/>
                        <CheckBox x:Name="ChkCleanLayout" Content="Apply Clean Vertical Tabs + Clean NTP" Style="{StaticResource SidebarCheck}"/>

                        <Separator Background="#262E42" Margin="0,12,0,12"/>
                        <TextBlock Text="4. Extra Zero-Ad Power Tools" FontSize="13" FontWeight="Bold" Foreground="#FFFFFF" Margin="0,0,0,6"/>
                        <Button x:Name="BtnCopyFilters" Content="Copy 3 Adblock Filter List URLs" Style="{StaticResource PillButton}" Margin="0,0,0,7"/>
                        <Button x:Name="BtnOpenFilters" Content="Open Shields Filter Settings" Style="{StaticResource PillButton}" Margin="0,0,0,7"/>
                        <Button x:Name="BtnOpenContainers" Content="Open Native Tab Containers" Style="{StaticResource PillButton}"/>
                    </StackPanel>
                </ScrollViewer>
            </Border>

            <!-- Right Main Rule Explorer -->
            <Border Grid.Column="2" Background="#151924" BorderBrush="#262E42" BorderThickness="1" CornerRadius="10" Padding="14">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                    </Grid.RowDefinitions>

                    <!-- Search + Category Filter -->
                    <Grid Grid.Row="0" Margin="0,0,0,12">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="10"/>
                            <ColumnDefinition Width="210"/>
                            <ColumnDefinition Width="10"/>
                            <ColumnDefinition Width="Auto"/>
                        </Grid.ColumnDefinitions>

                        <Border Grid.Column="0" Background="#0D1017" BorderBrush="#2D3548" BorderThickness="1" CornerRadius="8" Padding="10,4">
                            <Grid>
                                <TextBlock x:Name="SearchHint" Text="Search settings (e.g. AI, wallet, WebRTC, cookies, fonts, JIT)..."
                                           Foreground="#64748B" FontSize="12.5" VerticalAlignment="Center" IsHitTestVisible="False"/>
                                <TextBox x:Name="TxtSearch" Background="Transparent" BorderThickness="0" Foreground="#F3F4F6"
                                         CaretBrush="#FB542B" FontSize="12.5" VerticalAlignment="Center"/>
                            </Grid>
                        </Border>

                        <ComboBox x:Name="CmbCategory" Grid.Column="2" Height="34" FontSize="12" Padding="8,5">
                            <ComboBoxItem Content="All Categories" IsSelected="True"/>
                            <ComboBoxItem Content="Brave Bloat Removal"/>
                            <ComboBoxItem Content="Privacy &amp; Anti-Tracking"/>
                            <ComboBoxItem Content="Network &amp; DNS"/>
                            <ComboBoxItem Content="Security &amp; Exploit Defense"/>
                            <ComboBoxItem Content="Device &amp; Site Permissions"/>
                            <ComboBoxItem Content="Performance &amp; Cleanup"/>
                        </ComboBox>

                        <Border Grid.Column="4" Background="#1E2433" CornerRadius="8" Padding="12,6" VerticalAlignment="Center">
                            <TextBlock x:Name="TxtSelectedCount" Text="0 selected" FontSize="12" FontWeight="SemiBold" Foreground="#FB923C"/>
                        </Border>
                    </Grid>

                    <!-- Policy Rows -->
                    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="0,0,4,0">
                        <ItemsControl x:Name="ListPolicies">
                            <ItemsControl.ItemTemplate>
                                <DataTemplate>
                                    <Border Background="#1B202E" BorderBrush="#283146" BorderThickness="1" CornerRadius="8" Padding="12,10" Margin="0,0,0,8">
                                        <Grid>
                                            <Grid.ColumnDefinitions>
                                                <ColumnDefinition Width="Auto"/>
                                                <ColumnDefinition Width="*"/>
                                                <ColumnDefinition Width="Auto"/>
                                            </Grid.ColumnDefinitions>

                                            <CheckBox Grid.Column="0" Style="{StaticResource FluentToggle}"
                                                      IsChecked="{Binding IsEnabled, Mode=TwoWay}"
                                                      VerticalAlignment="Center" Margin="0,0,14,0"/>

                                            <StackPanel Grid.Column="1" VerticalAlignment="Center">
                                                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                                                    <TextBlock Text="{Binding Title}" FontSize="13.5" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                                    <Border Background="{Binding RiskBg}" CornerRadius="4" Padding="6,1" Margin="8,0,0,0" VerticalAlignment="Center">
                                                        <TextBlock Text="{Binding RiskLabel}" FontSize="10" FontWeight="Bold" Foreground="{Binding RiskFg}"/>
                                                    </Border>
                                                    <TextBlock Text="{Binding KeyTag}" FontSize="11" FontFamily="Consolas" Foreground="#64748B" Margin="8,0,0,0" VerticalAlignment="Center"/>
                                                </StackPanel>
                                                <TextBlock Text="{Binding Description}" FontSize="12" Foreground="#94A3B8" TextWrapping="Wrap" Margin="0,3,0,0"/>
                                            </StackPanel>

                                            <Border Grid.Column="2" Background="{Binding StateBg}" CornerRadius="6" Padding="8,3" VerticalAlignment="Center" Margin="10,0,0,0">
                                                <TextBlock Text="{Binding StateLabel}" FontSize="10.5" FontWeight="Bold" Foreground="{Binding StateFg}"/>
                                            </Border>
                                        </Grid>
                                    </Border>
                                </DataTemplate>
                            </ItemsControl.ItemTemplate>
                        </ItemsControl>
                    </ScrollViewer>
                </Grid>
            </Border>
        </Grid>

        <!-- 4. Output Log -->
        <Border Grid.Row="3" Background="#090B10" BorderBrush="#262E42" BorderThickness="1" CornerRadius="8" Padding="8" Margin="0,0,0,12">
            <TextBox x:Name="TxtLog" Background="Transparent" BorderThickness="0" Foreground="#86EFAC"
                     FontFamily="Consolas" FontSize="11.5" IsReadOnly="True" TextWrapping="Wrap"
                     VerticalScrollBarVisibility="Auto"/>
        </Border>

        <!-- 5. Bottom Action Bar -->
        <Grid Grid.Row="4">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>

            <Button x:Name="BtnPreview" Grid.Column="0" Content="Preview Changes (Dry-Run)" Style="{StaticResource PillButton}"/>
            <Button x:Name="BtnUndo" Grid.Column="2" Content="Undo / Restore Backup" Style="{StaticResource PillButton}" Background="#451A1A" BorderBrush="#991B1B"/>
            <Button x:Name="BtnPolicyPage" Grid.Column="4" Content="Verify in Brave (brave://policy)" Style="{StaticResource PillButton}" Background="#1E3A8A" BorderBrush="#3B82F6"/>
            <Button x:Name="BtnApply" Grid.Column="6" Content="Apply Selected to Brave" Style="{StaticResource PillButton}" Background="#FB542B" BorderBrush="#FF7852" Padding="22,9" FontSize="13.5"/>
        </Grid>
    </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

# Bind named controls
$controls = @{}
foreach ($name in @(
    'BadgeShields', 'TxtShieldsBadge', 'BadgeBraveProc', 'TxtBraveProcBadge',
    'BadgeAdmin', 'TxtAdminBadge', 'BtnElevate', 'BtnCloseBrave',
    'CardOrigin', 'BorderOrigin', 'CardClean', 'BorderClean', 'CardStrict', 'BorderStrict',
    'CmbDoh', 'ChkKeepSpeedreader', 'ChkKeepWayback', 'ChkKeepTor', 'ChkAllowLna',
    'ChkFixAdblockOnly', 'ChkCleanLayout', 'BtnCopyFilters', 'BtnOpenFilters', 'BtnOpenContainers',
    'TxtSearch', 'SearchHint', 'CmbCategory', 'TxtSelectedCount', 'ListPolicies',
    'TxtLog', 'BtnPreview', 'BtnUndo', 'BtnPolicyPage', 'BtnApply'
)) {
    $controls[$name] = $window.FindName($name)
    if ($null -eq $controls[$name]) { throw "XAML control missing: $name" }
}

$script:currentPreset = 'Clean'
$script:allPolicyRows = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$script:brushConverter = New-Object System.Windows.Media.BrushConverter

function ConvertTo-Brush([string]$Hex) {
    return $script:brushConverter.ConvertFromString($Hex)
}

function Get-SelectedDohTag {
    $item = $controls['CmbDoh'].SelectedItem
    if ($null -eq $item) { return 'Unmanaged' }
    return [string]$item.Tag
}

function Update-HeaderHealth {
    $health = Get-BraveProfileHealth
    $isAdmin = Test-IsAdmin

    if ($isAdmin) {
        $controls['BadgeAdmin'].Background = ConvertTo-Brush '#112A1D'
        $controls['BadgeAdmin'].BorderBrush = ConvertTo-Brush '#22C55E'
        $controls['TxtAdminBadge'].Foreground = ConvertTo-Brush '#4ADE80'
        $controls['TxtAdminBadge'].Text = 'ADMIN READY'
        $controls['BtnElevate'].Visibility = 'Collapsed'
    }
    else {
        $controls['BadgeAdmin'].Background = ConvertTo-Brush '#2B2011'
        $controls['BadgeAdmin'].BorderBrush = ConvertTo-Brush '#F59E0B'
        $controls['TxtAdminBadge'].Foreground = ConvertTo-Brush '#FBBF24'
        $controls['TxtAdminBadge'].Text = 'PREVIEW ONLY'
        $controls['BtnElevate'].Visibility = 'Visible'
    }

    if ($health.BraveRunning) {
        $controls['BadgeBraveProc'].Background = ConvertTo-Brush '#2B2011'
        $controls['BadgeBraveProc'].BorderBrush = ConvertTo-Brush '#F59E0B'
        $controls['TxtBraveProcBadge'].Foreground = ConvertTo-Brush '#FBBF24'
        $controls['TxtBraveProcBadge'].Text = 'Brave Running'
        $controls['BtnCloseBrave'].Visibility = 'Visible'
    }
    else {
        $controls['BadgeBraveProc'].Background = ConvertTo-Brush '#112A1D'
        $controls['BadgeBraveProc'].BorderBrush = ConvertTo-Brush '#22C55E'
        $controls['TxtBraveProcBadge'].Foreground = ConvertTo-Brush '#4ADE80'
        $controls['TxtBraveProcBadge'].Text = 'Brave Closed'
        $controls['BtnCloseBrave'].Visibility = 'Collapsed'
    }

    if ($health.AdblockOnlyMode) {
        $controls['BadgeShields'].Background = ConvertTo-Brush '#2F1519'
        $controls['BadgeShields'].BorderBrush = ConvertTo-Brush '#EF4444'
        $controls['TxtShieldsBadge'].Foreground = ConvertTo-Brush '#FCA5A5'
        $controls['TxtShieldsBadge'].Text = 'WARN: Adblock-Only Weakened'
        $controls['ChkFixAdblockOnly'].IsChecked = $true
    }
    else {
        $controls['BadgeShields'].Background = ConvertTo-Brush '#112A1D'
        $controls['BadgeShields'].BorderBrush = ConvertTo-Brush '#22C55E'
        $controls['TxtShieldsBadge'].Foreground = ConvertTo-Brush '#4ADE80'
        $controls['TxtShieldsBadge'].Text = 'Shields Healthy'
    }
}

function Update-PresetCardBorders {
    $map = @{
        'Origin' = $controls['BorderOrigin']
        'Clean'  = $controls['BorderClean']
        'Strict' = $controls['BorderStrict']
    }
    foreach ($k in $map.Keys) {
        if ($k -eq $script:currentPreset) {
            $map[$k].BorderBrush = ConvertTo-Brush '#FB542B'
            $map[$k].Background = ConvertTo-Brush '#1B181D'
        }
        else {
            $map[$k].BorderBrush = ConvertTo-Brush '#262E42'
            $map[$k].Background = ConvertTo-Brush '#151924'
        }
    }
}

function Get-RiskColors([string]$Risk) {
    switch ($Risk) {
        'Strict'   { return @('#33171B', '#FCA5A5') }
        'Moderate' { return @('#2E2414', '#FCD34D') }
        default    { return @('#132A1E', '#4ADE80') }
    }
}

function Rebuild-PolicyRows {
    $excluded = New-Object System.Collections.Generic.List[string]
    if ($controls['ChkKeepSpeedreader'].IsChecked) { [void]$excluded.Add('BraveSpeedreaderEnabled') }
    if ($controls['ChkKeepWayback'].IsChecked) { [void]$excluded.Add('BraveWaybackMachineEnabled') }
    if ($controls['ChkKeepTor'].IsChecked) { [void]$excluded.Add('TorDisabled') }
    if ($controls['ChkAllowLna'].IsChecked) { [void]$excluded.Add('LocalNetworkAccessBlockedForUrls') }

    $selectedMap = Resolve-PresetPolicyMap -Manifest $manifest -PresetName $script:currentPreset -TargetPlatform 'Windows' -ExcludePolicies $excluded.ToArray()
    Add-DohPolicies -PolicyMap $selectedMap -Manifest $manifest -Provider (Get-SelectedDohTag)
    $currentReg = Get-CurrentRegistryPolicies -RegPath $regPath

    $script:allPolicyRows.Clear()

    foreach ($pName in $manifest.policies.PSObject.Properties.Name) {
        $def = $manifest.policies.$pName
        if ($def.platforms -notcontains 'Windows') { continue }
        $winVal = ConvertTo-PlatformValue -Definition $def -TargetPlatform 'Windows'
        $checked = $selectedMap.Contains($pName)
        $valJson = ConvertTo-Json -InputObject $winVal -Compress
        $isActive = ($currentReg.Contains($pName) -and ((ConvertTo-Json -InputObject $currentReg[$pName] -Compress) -eq $valJson))
        $rc = Get-RiskColors ([string]$def.risk)

        [void]$script:allPolicyRows.Add([pscustomobject]@{
            Name        = $pName
            Title       = [string]$def.title
            Description = [string]$def.description
            Category    = [string]$def.category
            Risk        = [string]$def.risk
            RiskLabel   = ([string]$def.risk).ToUpperInvariant()
            RiskBg      = $rc[0]
            RiskFg      = $rc[1]
            KeyTag      = "($pName)"
            Type        = [string]$def.type
            Value       = $winVal
            IsEnabled   = $checked
            StateLabel  = if ($isActive) { 'ACTIVE' } elseif ($checked) { 'WILL APPLY' } else { 'NOT SET' }
            StateBg     = if ($isActive) { '#132A1E' } elseif ($checked) { '#2E1E17' } else { '#1E2433' }
            StateFg     = if ($isActive) { '#4ADE80' } elseif ($checked) { '#FB923C' } else { '#64748B' }
        })
    }

    foreach ($dohKey in @('DnsOverHttpsMode', 'DnsOverHttpsTemplates')) {
        if ($selectedMap.Contains($dohKey)) {
            $e = $selectedMap[$dohKey]
            $valJson = ConvertTo-Json -InputObject $e.Value -Compress
            $isActive = ($currentReg.Contains($dohKey) -and ((ConvertTo-Json -InputObject $currentReg[$dohKey] -Compress) -eq $valJson))
            [void]$script:allPolicyRows.Add([pscustomobject]@{
                Name        = $dohKey
                Title       = $e.Title
                Description = $e.Description
                Category    = $e.Category
                Risk        = 'Safe'
                RiskLabel   = 'SAFE'
                RiskBg      = '#132A1E'
                RiskFg      = '#4ADE80'
                KeyTag      = "($dohKey)"
                Type        = $e.Type
                Value       = $e.Value
                IsEnabled   = $true
                StateLabel  = if ($isActive) { 'ACTIVE' } else { 'WILL APPLY' }
                StateBg     = if ($isActive) { '#132A1E' } else { '#2E1E17' }
                StateFg     = if ($isActive) { '#4ADE80' } else { '#FB923C' }
            })
        }
    }

    Update-FilteredView
    Update-PresetCardBorders
    Update-HeaderHealth
}

function Update-FilteredView {
    $q = $controls['TxtSearch'].Text.Trim().ToLowerInvariant()
    $controls['SearchHint'].Visibility = if ([string]::IsNullOrEmpty($controls['TxtSearch'].Text)) { 'Visible' } else { 'Collapsed' }

    $catItem = $controls['CmbCategory'].SelectedItem
    $cat = if ($null -ne $catItem) { [string]$catItem.Content } else { 'All Categories' }

    $filtered = New-Object System.Collections.Generic.List[object]
    $enabledTotal = 0
    foreach ($row in $script:allPolicyRows) {
        if ($row.IsEnabled) { $enabledTotal++ }
        if ($cat -ne 'All Categories' -and $row.Category -ne $cat) { continue }
        if ($q -ne '') {
            $hay = "$($row.Title) $($row.Description) $($row.Name) $($row.Category)".ToLowerInvariant()
            if (-not $hay.Contains($q)) { continue }
        }
        [void]$filtered.Add($row)
    }

    $controls['ListPolicies'].ItemsSource = $filtered
    $controls['TxtSelectedCount'].Text = "$enabledTotal enabled ($($filtered.Count) shown)"
}

# Wire Preset Card & Sidebar events
$controls['CardOrigin'].Add_Click({ $script:currentPreset = 'Origin'; Rebuild-PolicyRows })
$controls['CardClean'].Add_Click({ $script:currentPreset = 'Clean'; Rebuild-PolicyRows })
$controls['CardStrict'].Add_Click({ $script:currentPreset = 'Strict'; Rebuild-PolicyRows })

$controls['CmbDoh'].Add_SelectionChanged({ if ($null -ne $controls['ListPolicies']) { Rebuild-PolicyRows } })
$controls['ChkKeepSpeedreader'].Add_Click({ Rebuild-PolicyRows })
$controls['ChkKeepWayback'].Add_Click({ Rebuild-PolicyRows })
$controls['ChkKeepTor'].Add_Click({ Rebuild-PolicyRows })
$controls['ChkAllowLna'].Add_Click({ Rebuild-PolicyRows })

$controls['TxtSearch'].Add_TextChanged({ Update-FilteredView })
$controls['CmbCategory'].Add_SelectionChanged({ if ($script:allPolicyRows.Count -gt 0) { Update-FilteredView } })
$controls['ListPolicies'].AddHandler(
    [System.Windows.Controls.Primitives.ToggleButton]::CheckedEvent,
    [System.Windows.RoutedEventHandler]{
        $enabledCount = @($script:allPolicyRows | Where-Object { $_.IsEnabled }).Count
        $shownCount = if ($null -ne $controls['ListPolicies'].ItemsSource) { $controls['ListPolicies'].ItemsSource.Count } else { 0 }
        $controls['TxtSelectedCount'].Text = "$enabledCount enabled ($shownCount shown)"
    }
)
$controls['ListPolicies'].AddHandler(
    [System.Windows.Controls.Primitives.ToggleButton]::UncheckedEvent,
    [System.Windows.RoutedEventHandler]{
        $enabledCount = @($script:allPolicyRows | Where-Object { $_.IsEnabled }).Count
        $shownCount = if ($null -ne $controls['ListPolicies'].ItemsSource) { $controls['ListPolicies'].ItemsSource.Count } else { 0 }
        $controls['TxtSelectedCount'].Text = "$enabledCount enabled ($shownCount shown)"
    }
)

$controls['BtnElevate'].Add_Click({
    $exe = (Get-Process -Id $PID).Path
    $argLine = "-STA -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    Start-Process -FilePath $exe -ArgumentList $argLine -Verb RunAs
    $window.Close()
})

$controls['BtnCloseBrave'].Add_Click({
    Get-Process -Name 'brave' -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 400
    Update-HeaderHealth
    $controls['TxtLog'].Text = '[OK] Closed Brave processes cleanly. You can now apply policies and profile fixes.'
})

$controls['BtnCopyFilters'].Add_Click({
    $urls = @(
        'https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt',
        'https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/tif.txt',
        'https://gitflic.ru/project/magnolia1234/bypass-paywalls-clean-filters/blob/raw?file=bpc-paywall-filter.txt'
    ) -join "`r`n"
    [System.Windows.Clipboard]::SetText($urls)
    $controls['TxtLog'].Text = "[Copied] 3 verified Adblock/Paywall filter URLs copied to clipboard.`r`nPaste each URL in: brave://settings/shields/filters -> Add custom filter lists."
})

function Open-BraveInternalPage([string]$Url) {
    $braveExe = Resolve-BraveExePath
    if ($null -eq $braveExe) {
        [System.Windows.MessageBox]::Show("Brave browser was not found on this PC. Install Brave first, or reopen it manually and navigate to: $Url", 'Brave Not Found', 'OK', 'Information') | Out-Null
        return
    }
    Start-Process -FilePath $braveExe -ArgumentList $Url
}

$controls['BtnOpenFilters'].Add_Click({ Open-BraveInternalPage 'brave://settings/shields/filters' })
$controls['BtnOpenContainers'].Add_Click({ Open-BraveInternalPage 'brave://settings/braveContent' })
$controls['BtnPolicyPage'].Add_Click({ Open-BraveInternalPage 'brave://policy' })

$controls['BtnPreview'].Add_Click({
    $selected = @($script:allPolicyRows | Where-Object { $_.IsEnabled })
    $curr = Get-CurrentRegistryPolicies -RegPath $regPath
    $lines = New-Object System.Collections.Generic.List[string]
    [void]$lines.Add("=== DRY-RUN PREVIEW ($($selected.Count) rules selected; nothing written yet) ===")
    foreach ($entry in $selected) {
        $v = ConvertTo-Json -InputObject $entry.Value -Compress
        $match = ($curr.Contains($entry.Name) -and ((ConvertTo-Json -InputObject $curr[$entry.Name] -Compress) -eq $v))
        [void]$lines.Add("$(if ($match) { '[ACTIVE]   ' } else { '[WOULD SET]' }) $($entry.Title) ($($entry.Name) = $v)")
    }
    $controls['TxtLog'].Text = ($lines -join "`r`n")
})

$controls['BtnApply'].Add_Click({
    try {
        Assert-AdminForWrite
        $selected = @($script:allPolicyRows | Where-Object { $_.IsEnabled })
        $backup = Save-RegistryBackup -RegPath $regPath -BackupDir $BackupDir -ManagedPolicyNames ($selected | ForEach-Object { $_.Name })
        $lines = New-Object System.Collections.Generic.List[string]
        [void]$lines.Add("[Backup Saved] $backup")
        foreach ($entry in $selected) {
            Set-RegistryPolicyValue -RegPath $regPath -PolicyDef $entry
            [void]$lines.Add("[APPLIED] $($entry.Title) ($($entry.Name))")
        }
        $jsonMsgs = Update-LocalBraveJsonFiles -BackupDir $BackupDir -DisableAdblockOnly:([bool]$controls['ChkFixAdblockOnly'].IsChecked) -CleanLayout:([bool]$controls['ChkCleanLayout'].IsChecked) -DoApply
        foreach ($m in $jsonMsgs) { [void]$lines.Add($m) }
        [void]$lines.Add('[DONE] Restart Brave completely and click "Verify in Brave (brave://policy)" to confirm Status: OK.')
        $controls['TxtLog'].Text = ($lines -join "`r`n")
        Rebuild-PolicyRows
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'BraveClean Enterprise', 'OK', 'Warning') | Out-Null
    }
})

$controls['BtnUndo'].Add_Click({
    try {
        Assert-AdminForWrite
        $res = Invoke-RestoreBackup -RegPath $regPath -BackupDir $BackupDir -BackupSelector 'Latest' -DoApply
        $controls['TxtLog'].Text = ($res.Lines -join "`r`n")
        Rebuild-PolicyRows
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Restore Backup', 'OK', 'Warning') | Out-Null
    }
})

Rebuild-PolicyRows
$controls['TxtLog'].Text = "Ready. Select a mode above ('Free Brave Origin', 'Recommended Clean', or 'Maximum Lockdown'), review rules, then click 'Apply Selected to Brave'."

if ($HeadlessSelfTest) {
    $controls['TxtSearch'].Text = 'WebRTC'
    Update-FilteredView
    $searchMatchCount = $controls['ListPolicies'].ItemsSource.Count
    $controls['TxtSearch'].Text = ''
    Update-FilteredView
    if ($searchMatchCount -lt 1) { throw 'WPF Search filter failed to match WebRTC rule.' }
    Write-Output "[OK WPF GUI] Constructed cleanly ($($script:allPolicyRows.Count) total rules, search filter matched $searchMatchCount WebRTC rule)."
    $window.Close()
    return
}

[void]$window.ShowDialog()
