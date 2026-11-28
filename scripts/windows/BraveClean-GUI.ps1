#requires -Version 5.1
<#
.SYNOPSIS
    BraveClean desktop console for Windows.
.DESCRIPTION
    Manages Brave system policies, encrypted DNS, Vertical Tabs, Adblock-Only fixes,
    custom filter lists, and timestamped registry/profile backups.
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

# Enable native Windows 10/11 dark title bar via dwmapi.dll
if (-not ('BraveCleanNative.DwmHelper' -as [type])) {
    Add-Type -Namespace 'BraveCleanNative' -Name 'DwmHelper' -MemberDefinition @'
        [System.Runtime.InteropServices.DllImport("dwmapi.dll")]
        public static extern int DwmSetWindowAttribute(System.IntPtr hwnd, int attr, ref int attrValue, int attrSize);
'@
}

function Enable-DarkTitleBar($WindowObj) {
    try {
        $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($WindowObj)).Handle
        if ($hwnd -ne [IntPtr]::Zero) {
            $dark = 1
            [void][BraveCleanNative.DwmHelper]::DwmSetWindowAttribute($hwnd, 20, [ref]$dark, 4)
            [void][BraveCleanNative.DwmHelper]::DwmSetWindowAttribute($hwnd, 19, [ref]$dark, 4)
        }
    }
    catch {
        # Safe fallback on older Windows builds or headless CI
    }
}

$manifest = Get-BraveManifest -ManifestPath $ManifestPath
$regPath = [string]$manifest.windowsRegistryPath

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="BraveClean"
        Width="1060" Height="720" MinWidth="900" MinHeight="600"
        WindowStartupLocation="CenterScreen"
        UseLayoutRounding="True" SnapsToDevicePixels="True"
        TextOptions.TextFormattingMode="Ideal"
        Background="#111113" Foreground="#F4F4F5"
        FontFamily="Segoe UI Variable Text, Segoe UI">
    <Window.Resources>
        <!-- Thin Dark ScrollBar -->
        <Style TargetType="ScrollBar">
            <Setter Property="Width" Value="8"/>
            <Setter Property="MinWidth" Value="8"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Grid Background="Transparent">
                            <Track x:Name="PART_Track" IsDirectionReversed="True">
                                <Track.Thumb>
                                    <Thumb>
                                        <Thumb.Template>
                                            <ControlTemplate TargetType="Thumb">
                                                <Border Background="#3F3F46" CornerRadius="4" Margin="1,2"/>
                                            </ControlTemplate>
                                        </Thumb.Template>
                                    </Thumb>
                                </Track.Thumb>
                            </Track>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Custom Dark ComboBox -->
        <Style TargetType="ComboBox">
            <Setter Property="Foreground" Value="#F4F4F5"/>
            <Setter Property="Background" Value="#1C1C20"/>
            <Setter Property="BorderBrush" Value="#2E2E34"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="10,6"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Grid>
                            <ToggleButton x:Name="ToggleButton"
                                          IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"
                                          Focusable="False" ClickMode="Press">
                                <ToggleButton.Template>
                                    <ControlTemplate TargetType="ToggleButton">
                                        <Border x:Name="Bd" Background="#1C1C20" BorderBrush="#2E2E34" BorderThickness="1" CornerRadius="6" Padding="10,7">
                                            <Grid>
                                                <Grid.ColumnDefinitions>
                                                    <ColumnDefinition Width="*"/>
                                                    <ColumnDefinition Width="20"/>
                                                </Grid.ColumnDefinitions>
                                                <Path Grid.Column="1" HorizontalAlignment="Center" VerticalAlignment="Center"
                                                      Data="M 0 0 L 4 4 L 8 0 Z" Fill="#A1A1AA"/>
                                            </Grid>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="Bd" Property="BorderBrush" Value="#52525B"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </ToggleButton.Template>
                            </ToggleButton>
                            <ContentPresenter IsHitTestVisible="False"
                                              Content="{TemplateBinding SelectionBoxItem}"
                                              ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                              Margin="11,0,30,0" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                            <Popup x:Name="Popup" Placement="Bottom" IsOpen="{TemplateBinding IsDropDownOpen}"
                                   AllowsTransparency="True" Focusable="False" PopupAnimation="Fade">
                                <Border Margin="0,4,0,0" MinWidth="{TemplateBinding ActualWidth}" MaxHeight="260"
                                        Background="#1C1C20" BorderBrush="#3F3F46" BorderThickness="1" CornerRadius="6" Padding="4">
                                    <ScrollViewer VerticalScrollBarVisibility="Auto">
                                        <StackPanel IsItemsHost="True"/>
                                    </ScrollViewer>
                                </Border>
                            </Popup>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ComboBoxItem">
            <Setter Property="Foreground" Value="#E4E4E7"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Padding" Value="8,6"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBoxItem">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="4" Padding="{TemplateBinding Padding}">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#27272A"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#303036"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Virtualized Rule Row Container (explicit key so Backups ListBox stays separate) -->
        <Style x:Key="PolicyRowContainer" TargetType="ListBoxItem">
            <Setter Property="Focusable" Value="False"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Padding" Value="0"/>
            <Setter Property="Margin" Value="0"/>
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListBoxItem">
                        <ContentPresenter/>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Custom Dark ListBoxItem for Backups Browser -->
        <Style x:Key="BackupListItem" TargetType="ListBoxItem">
            <Setter Property="Foreground" Value="#D4D4D8"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Padding" Value="10,8"/>
            <Setter Property="Margin" Value="0,1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListBoxItem">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="5" Padding="{TemplateBinding Padding}">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#232328"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#2C2C33"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Sidebar Navigation Item -->
        <Style x:Key="NavRadio" TargetType="RadioButton">
            <Setter Property="Foreground" Value="#A1A1AA"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Margin" Value="0,2"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RadioButton">
                        <Border x:Name="Bd" Background="Transparent" CornerRadius="6" Padding="10,9">
                            <StackPanel Orientation="Horizontal">
                                <Border x:Name="AccentBar" Width="3" Height="15" CornerRadius="1.5" Background="Transparent" Margin="0,0,10,0"/>
                                <ContentPresenter VerticalAlignment="Center"/>
                            </StackPanel>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1E1E22"/>
                                <Setter Property="Foreground" Value="#E4E4E7"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#25252A"/>
                                <Setter TargetName="AccentBar" Property="Background" Value="#F97316"/>
                                <Setter Property="Foreground" Value="#FAFAFA"/>
                                <Setter Property="FontWeight" Value="SemiBold"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Secondary & Primary Buttons -->
        <Style x:Key="SubtleButton" TargetType="Button">
            <Setter Property="Background" Value="#222227"/>
            <Setter Property="Foreground" Value="#E4E4E7"/>
            <Setter Property="BorderBrush" Value="#323239"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,7"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#2C2C33"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.8"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="PrimaryButton" TargetType="Button" BasedOn="{StaticResource SubtleButton}">
            <Setter Property="Background" Value="#EA580C"/>
            <Setter Property="BorderBrush" Value="#F97316"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Padding" Value="18,8"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#F97316"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#C2410C"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Clean Dark CheckBox -->
        <Style x:Key="CleanCheck" TargetType="CheckBox">
            <Setter Property="Foreground" Value="#E4E4E7"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Margin" Value="0,6"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <Border x:Name="Box" Width="16" Height="16" CornerRadius="4" Background="#1C1C20"
                                    BorderBrush="#3F3F46" BorderThickness="1.2" Margin="0,0,10,0">
                                <Path x:Name="CheckMark" Data="M 3 8 L 6.5 11.5 L 13 4.5" Stroke="#FFFFFF"
                                      StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed"/>
                            </Border>
                            <ContentPresenter VerticalAlignment="Center"/>
                        </StackPanel>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Box" Property="BorderBrush" Value="#71717A"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Box" Property="Background" Value="#EA580C"/>
                                <Setter TargetName="Box" Property="BorderBrush" Value="#F97316"/>
                                <Setter TargetName="CheckMark" Property="Visibility" Value="Visible"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Fluent Toggle Switch -->
        <Style x:Key="FluentToggle" TargetType="CheckBox">
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Grid Width="38" Height="20">
                            <Border x:Name="Track" CornerRadius="10" Background="#27272A" BorderBrush="#3F3F46" BorderThickness="1"/>
                            <Ellipse x:Name="Knob" Width="14" Height="14" HorizontalAlignment="Left" Margin="3,0,0,0" Fill="#A1A1AA"/>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Track" Property="BorderBrush" Value="#52525B"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Track" Property="Background" Value="#EA580C"/>
                                <Setter TargetName="Track" Property="BorderBrush" Value="#F97316"/>
                                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                                <Setter TargetName="Knob" Property="Margin" Value="0,0,3,0"/>
                                <Setter TargetName="Knob" Property="Fill" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Preset Selector Radio Card -->
        <Style x:Key="PresetRadioCard" TargetType="RadioButton">
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RadioButton">
                        <Border x:Name="Card" Background="#18181B" BorderBrush="#27272A" BorderThickness="1.5" CornerRadius="8" Padding="14,12">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Card" Property="BorderBrush" Value="#3F3F46"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Card" Property="Background" Value="#1E1B1A"/>
                                <Setter TargetName="Card" Property="BorderBrush" Value="#EA580C"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <Grid Grid.Row="0">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="220"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <!-- Left Navigation Sidebar -->
            <Border Grid.Column="0" Background="#151518" BorderBrush="#242429" BorderThickness="0,0,1,0" Padding="14,18">
                <DockPanel LastChildFill="False">
                    <StackPanel DockPanel.Dock="Top">
                        <TextBlock Text="BraveClean" FontSize="17" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                        <TextBlock Text="Brave Policy &amp; Privacy Setup" FontSize="11.5" Foreground="#71717A" Margin="0,2,0,18"/>

                        <RadioButton x:Name="NavOverview" Content="Quick Setup" Style="{StaticResource NavRadio}" IsChecked="True"/>
                        <RadioButton x:Name="NavRules" Content="All Rules" Style="{StaticResource NavRadio}"/>
                        <RadioButton x:Name="NavFilters" Content="Filters &amp; Browser" Style="{StaticResource NavRadio}"/>
                        <RadioButton x:Name="NavBackups" Content="Backups &amp; Undo" Style="{StaticResource NavRadio}"/>
                        <RadioButton x:Name="NavLog" Content="Activity Log" Style="{StaticResource NavRadio}"/>
                    </StackPanel>

                    <!-- Environment Status -->
                    <StackPanel DockPanel.Dock="Bottom">
                        <Separator Background="#242429" Margin="0,0,0,12"/>
                        <Grid Margin="2,0,2,6">
                            <TextBlock x:Name="TxtAdminSide" Text="Checking permissions..." FontSize="11.5" Foreground="#A1A1AA" VerticalAlignment="Center"/>
                            <Button x:Name="BtnElevate" Content="Elevate" HorizontalAlignment="Right" Visibility="Collapsed"
                                    Background="Transparent" BorderThickness="0" Foreground="#F97316" FontSize="11.5" FontWeight="SemiBold" Cursor="Hand"/>
                        </Grid>
                        <Grid Margin="2,0,2,6">
                            <TextBlock x:Name="TxtBraveSide" Text="Brave closed" FontSize="11.5" Foreground="#A1A1AA" VerticalAlignment="Center"/>
                            <Button x:Name="BtnCloseBrave" Content="Close" HorizontalAlignment="Right" Visibility="Collapsed"
                                    Background="Transparent" BorderThickness="0" Foreground="#F97316" FontSize="11.5" FontWeight="SemiBold" Cursor="Hand"/>
                        </Grid>
                        <TextBlock x:Name="TxtShieldsSide" Text="Standard Shields active" FontSize="11.5" Foreground="#71717A" Margin="2,0,2,0"/>
                    </StackPanel>
                </DockPanel>
            </Border>

            <!-- Main Content Area -->
            <Grid Grid.Column="1" Margin="28,22,28,18">
                <!-- VIEW 1: QUICK SETUP -->
                <ScrollViewer x:Name="ViewOverview" VerticalScrollBarVisibility="Auto">
                    <StackPanel>
                        <TextBlock Text="Quick Setup" FontSize="22" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                        <TextBlock Text="Choose how clean you want Brave to be. Rules apply via native Group Policies with automatic backups."
                                   FontSize="12.5" Foreground="#A1A1AA" Margin="0,4,0,20"/>

                        <TextBlock Text="Preset mode" FontSize="13" FontWeight="SemiBold" Foreground="#E4E4E7" Margin="0,0,0,8"/>
                        <Grid Margin="0,0,0,22">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="12"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="12"/>
                                <ColumnDefinition Width="*"/>
                            </Grid.ColumnDefinitions>

                            <RadioButton x:Name="RadioOrigin" Grid.Column="0" Style="{StaticResource PresetRadioCard}">
                                <StackPanel>
                                    <Grid>
                                        <TextBlock Text="Origin" FontSize="15" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                                        <TextBlock x:Name="TxtOriginCount" Text="" FontSize="11.5" Foreground="#71717A" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                                    </Grid>
                                    <TextBlock Text="Free Brave Origin parity. Removes AI, Crypto Wallet, Rewards, VPN, News, and Telemetry."
                                               TextWrapping="Wrap" FontSize="12" Foreground="#A1A1AA" Margin="0,6,0,0" LineHeight="17"/>
                                </StackPanel>
                            </RadioButton>

                            <RadioButton x:Name="RadioClean" Grid.Column="2" Style="{StaticResource PresetRadioCard}" IsChecked="True">
                                <StackPanel>
                                    <Grid>
                                        <TextBlock Text="Clean · Recommended" FontSize="15" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                                        <TextBlock x:Name="TxtCleanCount" Text="" FontSize="11.5" Foreground="#F97316" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                                    </Grid>
                                    <TextBlock Text="Origin + locks Shields &amp; anti-fingerprinting on, blocks WebRTC IP leaks and malware extensions."
                                               TextWrapping="Wrap" FontSize="12" Foreground="#D4D4D8" Margin="0,6,0,0" LineHeight="17"/>
                                </StackPanel>
                            </RadioButton>

                            <RadioButton x:Name="RadioStrict" Grid.Column="4" Style="{StaticResource PresetRadioCard}">
                                <StackPanel>
                                    <Grid>
                                        <TextBlock Text="Strict" FontSize="15" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                                        <TextBlock x:Name="TxtStrictCount" Text="" FontSize="11.5" Foreground="#71717A" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                                    </Grid>
                                    <TextBlock Text="Adds V8 no-JIT exploit protection (keeps WebAssembly), strict HTTPS, ACG, full URLs, and hardware blocks."
                                               TextWrapping="Wrap" FontSize="12" Foreground="#A1A1AA" Margin="0,6,0,0" LineHeight="17"/>
                                </StackPanel>
                            </RadioButton>
                        </Grid>

                        <Border Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="16,14" Margin="0,0,0,18">
                            <Grid>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="280"/>
                                </Grid.ColumnDefinitions>
                                <StackPanel Grid.Column="0" VerticalAlignment="Center">
                                    <TextBlock Text="Encrypted DNS (DNS-over-HTTPS)" FontSize="13.5" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                                    <TextBlock Text="Blocks ad and tracker domains at the network layer before pages load." FontSize="12" Foreground="#A1A1AA" Margin="0,2,0,0"/>
                                </StackPanel>
                                <ComboBox x:Name="CmbDoh" Grid.Column="1" VerticalAlignment="Center">
                                    <ComboBoxItem Content="Control D — Block Ads &amp; Trackers" Tag="ControlD" IsSelected="True"/>
                                    <ComboBoxItem Content="AdGuard — Block Ads &amp; Trackers" Tag="AdGuard"/>
                                    <ComboBoxItem Content="Quad9 — Malware Security Only" Tag="Quad9"/>
                                    <ComboBoxItem Content="Automatic System DNS Upgrade" Tag="Automatic"/>
                                    <ComboBoxItem Content="Leave DNS Unchanged" Tag="Unmanaged"/>
                                </ComboBox>
                            </Grid>
                        </Border>

                        <Border Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="16,14">
                            <StackPanel>
                                <TextBlock Text="Layout &amp; Profile Defaults" FontSize="13.5" FontWeight="SemiBold" Foreground="#FAFAFA" Margin="0,0,0,6"/>
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="*"/>
                                    </Grid.ColumnDefinitions>
                                    <StackPanel Grid.Column="0">
                                        <CheckBox x:Name="ChkCleanLayout" Content="Enable Vertical Tabs &amp; clean New Tab layout" Style="{StaticResource CleanCheck}" IsChecked="True"/>
                                        <CheckBox x:Name="ChkFixAdblockOnly" Content="Keep Adblock-Only mode turned OFF" Style="{StaticResource CleanCheck}" IsChecked="True"/>
                                        <CheckBox x:Name="ChkKeepSpeedreader" Content="Keep Speedreader (Reader mode)" Style="{StaticResource CleanCheck}" IsChecked="True"/>
                                    </StackPanel>
                                    <StackPanel Grid.Column="1">
                                        <CheckBox x:Name="ChkKeepWayback" Content="Keep Wayback Machine 404 prompts" Style="{StaticResource CleanCheck}" IsChecked="True"/>
                                        <CheckBox x:Name="ChkKeepTor" Content="Keep Private Window with Tor" Style="{StaticResource CleanCheck}"/>
                                        <CheckBox x:Name="ChkAllowLna" Content="Allow public sites to access localhost/LAN" Style="{StaticResource CleanCheck}"/>
                                    </StackPanel>
                                </Grid>
                            </StackPanel>
                        </Border>
                    </StackPanel>
                </ScrollViewer>

                <!-- VIEW 2: ALL RULES (Virtualized ListBox — instant scroll & toggle) -->
                <Grid x:Name="ViewRules" Visibility="Collapsed">
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                    </Grid.RowDefinitions>

                    <StackPanel Grid.Row="0" Margin="0,0,0,14">
                        <TextBlock Text="All Policy Rules" FontSize="22" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                        <TextBlock Text="Fine-tune individual browser policies. Changes take effect only after you click Apply Changes."
                                   FontSize="12.5" Foreground="#A1A1AA" Margin="0,3,0,0"/>
                    </StackPanel>

                    <Grid Grid.Row="1" Margin="0,0,0,12">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="10"/>
                            <ColumnDefinition Width="220"/>
                            <ColumnDefinition Width="12"/>
                            <ColumnDefinition Width="Auto"/>
                        </Grid.ColumnDefinitions>

                        <Border Grid.Column="0" Background="#1C1C20" BorderBrush="#2E2E34" BorderThickness="1" CornerRadius="6" Padding="10,6">
                            <Grid>
                                <TextBlock x:Name="SearchHint" Text="Search by feature name, description, or policy key..."
                                           Foreground="#71717A" FontSize="12.5" VerticalAlignment="Center" IsHitTestVisible="False"/>
                                <TextBox x:Name="TxtSearch" Background="Transparent" BorderThickness="0" Foreground="#F4F4F5"
                                         CaretBrush="#F97316" FontSize="12.5" VerticalAlignment="Center"/>
                            </Grid>
                        </Border>

                        <ComboBox x:Name="CmbCategory" Grid.Column="2">
                            <ComboBoxItem Content="All Categories" IsSelected="True"/>
                            <ComboBoxItem Content="Brave Bloat Removal"/>
                            <ComboBoxItem Content="Privacy &amp; Anti-Tracking"/>
                            <ComboBoxItem Content="Network &amp; DNS"/>
                            <ComboBoxItem Content="Security &amp; Exploit Defense"/>
                            <ComboBoxItem Content="Device &amp; Site Permissions"/>
                            <ComboBoxItem Content="Performance &amp; Cleanup"/>
                        </ComboBox>

                        <TextBlock x:Name="TxtSelectedCount" Grid.Column="4" Text="0 enabled" FontSize="12"
                                   Foreground="#A1A1AA" VerticalAlignment="Center"/>
                    </Grid>

                    <Border Grid.Row="2" Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8">
                        <ListBox x:Name="ListPolicies" Background="Transparent" BorderThickness="0" Padding="0"
                                 ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                                 ScrollViewer.VerticalScrollBarVisibility="Auto"
                                 ScrollViewer.CanContentScroll="True"
                                 VirtualizingStackPanel.IsVirtualizing="True"
                                 VirtualizingStackPanel.VirtualizationMode="Recycling"
                                 VirtualizingPanel.ScrollUnit="Pixel"
                                 ItemContainerStyle="{StaticResource PolicyRowContainer}">
                            <ListBox.ItemTemplate>
                                <DataTemplate>
                                    <Border BorderBrush="#242429" BorderThickness="0,0,0,1" Padding="16,12">
                                        <Grid>
                                            <Grid.ColumnDefinitions>
                                                <ColumnDefinition Width="*"/>
                                                <ColumnDefinition Width="Auto"/>
                                                <ColumnDefinition Width="Auto"/>
                                            </Grid.ColumnDefinitions>

                                            <StackPanel Grid.Column="0" Margin="0,0,16,0">
                                                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                                                    <TextBlock Text="{Binding Title}" FontSize="13.5" FontWeight="Medium" Foreground="#FAFAFA"/>
                                                    <TextBlock Text="{Binding RiskText}" FontSize="11.5" Foreground="{Binding RiskColor}"
                                                               Margin="10,0,0,0" VerticalAlignment="Center" Visibility="{Binding RiskVisibility}"/>
                                                    <TextBlock Text="{Binding Name}" FontSize="11" FontFamily="Consolas" Foreground="#52525B"
                                                               Margin="10,0,0,0" VerticalAlignment="Center"/>
                                                </StackPanel>
                                                <TextBlock Text="{Binding Description}" FontSize="12" Foreground="#A1A1AA" TextWrapping="Wrap" Margin="0,3,0,0"/>
                                            </StackPanel>

                                            <TextBlock Grid.Column="1" Text="Applied" FontSize="11.5" FontWeight="Medium" Foreground="#4ADE80"
                                                       VerticalAlignment="Center" Margin="0,0,14,0" Visibility="{Binding AppliedVisibility}"/>

                                            <CheckBox Grid.Column="2" Style="{StaticResource FluentToggle}"
                                                      IsChecked="{Binding IsEnabled, Mode=TwoWay}" VerticalAlignment="Center"/>
                                        </Grid>
                                    </Border>
                                </DataTemplate>
                            </ListBox.ItemTemplate>
                        </ListBox>
                    </Border>
                </Grid>

                <!-- VIEW 3: FILTERS & BROWSER -->
                <ScrollViewer x:Name="ViewFilters" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
                    <StackPanel>
                        <TextBlock Text="Filters &amp; Browser Settings" FontSize="22" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                        <TextBlock Text="Paste these verified filter lists in Brave Shields to block remaining ads, CNAME trackers, malware domains, and paywall overlays."
                                   FontSize="12.5" Foreground="#A1A1AA" Margin="0,4,0,20" TextWrapping="Wrap"/>

                        <Border Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Margin="0,0,0,16">
                            <StackPanel>
                                <Border BorderBrush="#242429" BorderThickness="0,0,0,1" Padding="16,12">
                                    <Grid>
                                        <StackPanel>
                                            <TextBlock Text="HaGeZi Multi PRO" FontSize="13.5" FontWeight="Medium" Foreground="#FAFAFA"/>
                                            <TextBlock Text="https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt" FontSize="11.5" FontFamily="Consolas" Foreground="#71717A" Margin="0,2,0,0"/>
                                        </StackPanel>
                                        <Button x:Name="BtnCopyHageziPro" Content="Copy URL" HorizontalAlignment="Right" VerticalAlignment="Center" Style="{StaticResource SubtleButton}"/>
                                    </Grid>
                                </Border>
                                <Border BorderBrush="#242429" BorderThickness="0,0,0,1" Padding="16,12">
                                    <Grid>
                                        <StackPanel>
                                            <TextBlock Text="HaGeZi Threat Intelligence Feeds" FontSize="13.5" FontWeight="Medium" Foreground="#FAFAFA"/>
                                            <TextBlock Text="https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/tif.txt" FontSize="11.5" FontFamily="Consolas" Foreground="#71717A" Margin="0,2,0,0"/>
                                        </StackPanel>
                                        <Button x:Name="BtnCopyHageziTif" Content="Copy URL" HorizontalAlignment="Right" VerticalAlignment="Center" Style="{StaticResource SubtleButton}"/>
                                    </Grid>
                                </Border>
                                <Border Padding="16,12">
                                    <Grid>
                                        <StackPanel>
                                            <TextBlock Text="Bypass Paywalls Clean (Filter List)" FontSize="13.5" FontWeight="Medium" Foreground="#FAFAFA"/>
                                            <TextBlock Text="https://gitflic.ru/project/magnolia1234/bypass-paywalls-clean-filters/blob/raw?file=bpc-paywall-filter.txt" FontSize="11.5" FontFamily="Consolas" Foreground="#71717A" Margin="0,2,0,0"/>
                                        </StackPanel>
                                        <Button x:Name="BtnCopyBpc" Content="Copy URL" HorizontalAlignment="Right" VerticalAlignment="Center" Style="{StaticResource SubtleButton}"/>
                                    </Grid>
                                </Border>
                            </StackPanel>
                        </Border>

                        <StackPanel Orientation="Horizontal" Margin="0,0,0,18">
                            <Button x:Name="BtnCopyFilters" Content="Copy All 3 URLs" Style="{StaticResource PrimaryButton}" Margin="0,0,10,0"/>
                            <Button x:Name="BtnOpenFilters" Content="Open brave://settings/shields/filters" Style="{StaticResource SubtleButton}" Margin="0,0,10,0"/>
                            <Button x:Name="BtnOpenContainers" Content="Open Tab Containers" Style="{StaticResource SubtleButton}" Margin="0,0,10,0"/>
                            <Button x:Name="BtnPolicyPage" Content="Open brave://policy" Style="{StaticResource SubtleButton}"/>
                        </StackPanel>

                        <Border Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="16,14">
                            <StackPanel>
                                <TextBlock Text="Recommended In-Browser Checks" FontSize="13.5" FontWeight="SemiBold" Foreground="#FAFAFA" Margin="0,0,0,6"/>
                                <TextBlock Text="1. Set Trackers &amp; ads blocking to Aggressive (brave://settings/shields)." FontSize="12" Foreground="#A1A1AA" Margin="0,2"/>
                                <TextBlock Text="2. Confirm Use Adblock-Only mode is OFF so Shields privacy layers stay active." FontSize="12" Foreground="#A1A1AA" Margin="0,2"/>
                                <TextBlock Text="3. Enable Containers (brave://settings/braveContent) to isolate Google/Social tabs from Banking &amp; Work." FontSize="12" Foreground="#A1A1AA" Margin="0,2"/>
                                <TextBlock Text="4. Optional: install uBlock Origin (Manifest V2) natively via brave://settings/extensions/v2." FontSize="12" Foreground="#A1A1AA" Margin="0,2"/>
                            </StackPanel>
                        </Border>
                    </StackPanel>
                </ScrollViewer>

                <!-- VIEW 4: BACKUPS & UNDO -->
                <Grid x:Name="ViewBackups" Visibility="Collapsed">
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>

                    <StackPanel Grid.Row="0" Margin="0,0,0,16">
                        <TextBlock Text="Backups &amp; Restore" FontSize="22" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                        <TextBlock Text="Every Apply run saves a timestamped registry snapshot under backups\. Restore any prior state below."
                                   FontSize="12.5" Foreground="#A1A1AA" Margin="0,4,0,0"/>
                    </StackPanel>

                    <Border Grid.Row="1" Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="12">
                        <Grid>
                            <TextBlock x:Name="TxtNoBackups" Text="No backups found yet. Applying changes will create your first snapshot automatically."
                                       Foreground="#71717A" FontSize="12.5" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
                            <ListBox x:Name="ListBackups" Background="Transparent" BorderThickness="0" Foreground="#E4E4E7" FontSize="12.5"
                                     ItemContainerStyle="{StaticResource BackupListItem}"/>
                        </Grid>
                    </Border>

                    <StackPanel Grid.Row="2" Orientation="Horizontal" Margin="0,14,0,0">
                        <Button x:Name="BtnRestoreSelected" Content="Restore Selected Snapshot" Style="{StaticResource SubtleButton}" Margin="0,0,10,0"/>
                        <Button x:Name="BtnUndo" Content="Restore Latest Snapshot" Style="{StaticResource SubtleButton}"/>
                    </StackPanel>
                </Grid>

                <!-- VIEW 5: ACTIVITY LOG -->
                <Grid x:Name="ViewLog" Visibility="Collapsed">
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>

                    <StackPanel Grid.Row="0" Margin="0,0,0,14">
                        <TextBlock Text="Activity Log" FontSize="22" FontWeight="SemiBold" Foreground="#FAFAFA"/>
                        <TextBlock Text="Dry-run previews and applied policy changes." FontSize="12.5" Foreground="#A1A1AA" Margin="0,4,0,0"/>
                    </StackPanel>

                    <Border Grid.Row="1" Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="12">
                        <TextBox x:Name="TxtLog" Background="Transparent" BorderThickness="0" Foreground="#D4D4D8"
                                 FontFamily="Consolas" FontSize="12" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
                    </Border>

                    <StackPanel Grid.Row="2" Orientation="Horizontal" Margin="0,12,0,0">
                        <Button x:Name="BtnCopyLog" Content="Copy Log" Style="{StaticResource SubtleButton}"/>
                    </StackPanel>
                </Grid>
            </Grid>
        </Grid>

        <!-- Footer Bar -->
        <Border Grid.Row="1" Background="#151518" BorderBrush="#242429" BorderThickness="0,1,0,0" Padding="24,12">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="10"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>

                <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                    <Ellipse x:Name="FooterDot" Width="8" Height="8" Fill="#4ADE80" Margin="0,0,8,0"/>
                    <TextBlock x:Name="TxtFooterStatus" Text="Ready" FontSize="12.5" Foreground="#A1A1AA"/>
                </StackPanel>

                <Button x:Name="BtnPreview" Grid.Column="1" Content="Preview Changes" Style="{StaticResource SubtleButton}"/>
                <Button x:Name="BtnApply" Grid.Column="3" Content="Apply Changes" Style="{StaticResource PrimaryButton}"/>
            </Grid>
        </Border>
    </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$window.Add_SourceInitialized({ Enable-DarkTitleBar $window })

$controls = @{}
foreach ($name in @(
    'NavOverview', 'NavRules', 'NavFilters', 'NavBackups', 'NavLog',
    'TxtAdminSide', 'BtnElevate', 'TxtBraveSide', 'BtnCloseBrave', 'TxtShieldsSide',
    'ViewOverview', 'ViewRules', 'ViewFilters', 'ViewBackups', 'ViewLog',
    'RadioOrigin', 'RadioClean', 'RadioStrict',
    'TxtOriginCount', 'TxtCleanCount', 'TxtStrictCount',
    'CmbDoh', 'ChkKeepSpeedreader', 'ChkKeepWayback', 'ChkKeepTor', 'ChkAllowLna',
    'ChkFixAdblockOnly', 'ChkCleanLayout',
    'SearchHint', 'TxtSearch', 'CmbCategory', 'TxtSelectedCount', 'ListPolicies',
    'BtnCopyHageziPro', 'BtnCopyHageziTif', 'BtnCopyBpc', 'BtnCopyFilters',
    'BtnOpenFilters', 'BtnOpenContainers', 'BtnPolicyPage',
    'TxtNoBackups', 'ListBackups', 'BtnRestoreSelected', 'BtnUndo',
    'TxtLog', 'BtnCopyLog', 'FooterDot', 'TxtFooterStatus', 'BtnPreview', 'BtnApply'
)) {
    $controls[$name] = $window.FindName($name)
    if ($null -eq $controls[$name]) { throw "XAML control missing: $name" }
}

# Dynamic preset rule counts straight from config/policies.json (zero UI drift)
$controls['TxtOriginCount'].Text = "$((Resolve-PresetPolicyMap -Manifest $manifest -PresetName 'Origin' -TargetPlatform 'Windows').Count) rules"
$controls['TxtCleanCount'].Text  = "$((Resolve-PresetPolicyMap -Manifest $manifest -PresetName 'Clean'  -TargetPlatform 'Windows').Count) rules"
$controls['TxtStrictCount'].Text = "$((Resolve-PresetPolicyMap -Manifest $manifest -PresetName 'Strict' -TargetPlatform 'Windows').Count) rules"

$script:currentPreset = 'Clean'
$script:allPolicyRows = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$script:policyView = [System.Windows.Data.CollectionViewSource]::GetDefaultView($script:allPolicyRows)
$script:searchQuery = ''
$script:selectedCategory = 'All Categories'
$script:brushConverter = New-Object System.Windows.Media.BrushConverter
$script:backupMap = @{}

$script:policyView.Filter = [Predicate[object]]{
    param($row)
    if ($script:selectedCategory -ne 'All Categories' -and $row.Category -ne $script:selectedCategory) { return $false }
    if ($script:searchQuery -ne '') {
        if (-not $row.SearchIndex.Contains($script:searchQuery)) { return $false }
    }
    return $true
}
$controls['ListPolicies'].ItemsSource = $script:policyView

function ConvertTo-Brush([string]$Hex) {
    return $script:brushConverter.ConvertFromString($Hex)
}

function Test-PolicyValueMatch {
    param($CurrentVal, $TargetVal, [string]$Type)
    if ($null -eq $CurrentVal) { return $false }
    if ($Type -eq 'List') {
        $a = @($CurrentVal | ForEach-Object { [string]$_ }) -join "`n"
        $b = @($TargetVal  | ForEach-Object { [string]$_ }) -join "`n"
        return ($a -ceq $b)
    }
    if ($Type -eq 'String') { return ([string]$CurrentVal -ceq [string]$TargetVal) }
    return ([int]$CurrentVal -eq [int]$TargetVal)
}

function Switch-ActiveView([string]$ViewKey) {
    foreach ($v in @('ViewOverview', 'ViewRules', 'ViewFilters', 'ViewBackups', 'ViewLog')) {
        $controls[$v].Visibility = if ($v -eq $ViewKey) { 'Visible' } else { 'Collapsed' }
    }
}

$controls['NavOverview'].Add_Checked({ Switch-ActiveView 'ViewOverview' })
$controls['NavRules'].Add_Checked({ Switch-ActiveView 'ViewRules' })
$controls['NavFilters'].Add_Checked({ Switch-ActiveView 'ViewFilters' })
$controls['NavBackups'].Add_Checked({ Refresh-BackupList; Switch-ActiveView 'ViewBackups' })
$controls['NavLog'].Add_Checked({ Switch-ActiveView 'ViewLog' })

function Get-SelectedDohTag {
    $item = $controls['CmbDoh'].SelectedItem
    if ($null -eq $item) { return 'Unmanaged' }
    return [string]$item.Tag
}

function Update-HeaderHealth {
    $health = Get-BraveProfileHealth
    $isAdmin = Test-IsAdmin

    if ($isAdmin) {
        $controls['TxtAdminSide'].Text = 'Administrator ready'
        $controls['TxtAdminSide'].Foreground = ConvertTo-Brush '#A1A1AA'
        $controls['BtnElevate'].Visibility = 'Collapsed'
    }
    else {
        $controls['TxtAdminSide'].Text = 'Preview mode (not admin)'
        $controls['TxtAdminSide'].Foreground = ConvertTo-Brush '#FBBF24'
        $controls['BtnElevate'].Visibility = 'Visible'
    }

    if ($health.BraveRunning) {
        $controls['TxtBraveSide'].Text = 'Brave is running'
        $controls['TxtBraveSide'].Foreground = ConvertTo-Brush '#FBBF24'
        $controls['BtnCloseBrave'].Visibility = 'Visible'
    }
    else {
        $controls['TxtBraveSide'].Text = if ($health.BraveInstalled) { 'Brave closed' } else { 'Brave not detected' }
        $controls['TxtBraveSide'].Foreground = ConvertTo-Brush '#71717A'
        $controls['BtnCloseBrave'].Visibility = 'Collapsed'
    }

    if ($health.AdblockOnlyMode) {
        $controls['TxtShieldsSide'].Text = 'Adblock-Only mode is ON'
        $controls['TxtShieldsSide'].Foreground = ConvertTo-Brush '#F87171'
        $controls['ChkFixAdblockOnly'].IsChecked = $true
    }
    else {
        $controls['TxtShieldsSide'].Text = 'Standard Shields active'
        $controls['TxtShieldsSide'].Foreground = ConvertTo-Brush '#71717A'
    }
}

function Refresh-BackupList {
    $controls['ListBackups'].Items.Clear()
    $script:backupMap = @{}
    if (-not (Test-Path -LiteralPath $BackupDir)) {
        $controls['TxtNoBackups'].Visibility = 'Visible'
        return
    }
    $files = Get-ChildItem -LiteralPath $BackupDir -Filter 'brave-policy-backup-*.json' | Sort-Object LastWriteTime -Descending
    $controls['TxtNoBackups'].Visibility = if (@($files).Count -eq 0) { 'Visible' } else { 'Collapsed' }
    foreach ($f in $files) {
        $label = "$($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))  —  $($f.Name)"
        [void]$controls['ListBackups'].Items.Add($label)
        $script:backupMap[$label] = $f.FullName
    }
    if ($controls['ListBackups'].Items.Count -gt 0) {
        $controls['ListBackups'].SelectedIndex = 0
    }
}

function Update-RuleCounters {
    $enabledCount = 0
    $activeCount = 0
    foreach ($r in $script:allPolicyRows) {
        if ($r.IsEnabled) { $enabledCount++ }
        if ($r.IsApplied) { $activeCount++ }
    }
    $shownCount = $controls['ListPolicies'].Items.Count
    $controls['TxtSelectedCount'].Text = "$enabledCount enabled ($shownCount shown)"
    $controls['TxtFooterStatus'].Text = "$($script:currentPreset) preset  ·  $enabledCount selected  ·  $activeCount currently applied"
}

function Update-FilteredView {
    $script:searchQuery = $controls['TxtSearch'].Text.Trim().ToLowerInvariant()
    $catItem = $controls['CmbCategory'].SelectedItem
    $script:selectedCategory = if ($null -ne $catItem) { [string]$catItem.Content } else { 'All Categories' }
    $script:policyView.Refresh()
    Update-RuleCounters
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
        $hasKey = $currentReg.Contains($pName)
        $isActive = ($hasKey -and (Test-PolicyValueMatch -CurrentVal $currentReg[$pName] -TargetVal $winVal -Type ([string]$def.type)))
        $risk = [string]$def.risk

        [void]$script:allPolicyRows.Add([pscustomobject]@{
            Name              = $pName
            Title             = [string]$def.title
            Description       = [string]$def.description
            Category          = [string]$def.category
            Type              = [string]$def.type
            Value             = $winVal
            IsEnabled         = $checked
            IsApplied         = $isActive
            AppliedVisibility = if ($isActive) { 'Visible' } else { 'Collapsed' }
            RiskVisibility    = if ($risk -eq 'Safe') { 'Collapsed' } else { 'Visible' }
            RiskText          = "· $risk"
            RiskColor         = if ($risk -eq 'Strict') { '#F87171' } else { '#FBBF24' }
            SearchIndex       = "$($def.title) $($def.description) $pName $($def.category)".ToLowerInvariant()
        })
    }

    foreach ($dohKey in @('DnsOverHttpsMode', 'DnsOverHttpsTemplates')) {
        if ($selectedMap.Contains($dohKey)) {
            $e = $selectedMap[$dohKey]
            $hasKey = $currentReg.Contains($dohKey)
            $isActive = ($hasKey -and (Test-PolicyValueMatch -CurrentVal $currentReg[$dohKey] -TargetVal $e.Value -Type $e.Type))
            [void]$script:allPolicyRows.Add([pscustomobject]@{
                Name              = $dohKey
                Title             = $e.Title
                Description       = $e.Description
                Category          = $e.Category
                Type              = $e.Type
                Value             = $e.Value
                IsEnabled         = $true
                IsApplied         = $isActive
                AppliedVisibility = if ($isActive) { 'Visible' } else { 'Collapsed' }
                RiskVisibility    = 'Collapsed'
                RiskText          = ''
                RiskColor         = '#A1A1AA'
                SearchIndex       = "$($e.Title) $($e.Description) $dohKey $($e.Category)".ToLowerInvariant()
            })
        }
    }

    Update-FilteredView
    Update-HeaderHealth
}

# Debounced search timer prevents UI lag when typing fast
$script:searchTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:searchTimer.Interval = [TimeSpan]::FromMilliseconds(75)
$script:searchTimer.Add_Tick({
    $script:searchTimer.Stop()
    Update-FilteredView
})

# Wire controls cleanly without rebuilding ItemsSource on toggles
$controls['RadioOrigin'].Add_Checked({ $script:currentPreset = 'Origin'; Rebuild-PolicyRows })
$controls['RadioClean'].Add_Checked({ $script:currentPreset = 'Clean'; Rebuild-PolicyRows })
$controls['RadioStrict'].Add_Checked({ $script:currentPreset = 'Strict'; Rebuild-PolicyRows })

$controls['CmbDoh'].Add_SelectionChanged({ if ($script:allPolicyRows.Count -gt 0) { Rebuild-PolicyRows } })
$controls['ChkKeepSpeedreader'].Add_Click({ Rebuild-PolicyRows })
$controls['ChkKeepWayback'].Add_Click({ Rebuild-PolicyRows })
$controls['ChkKeepTor'].Add_Click({ Rebuild-PolicyRows })
$controls['ChkAllowLna'].Add_Click({ Rebuild-PolicyRows })

$controls['TxtSearch'].Add_TextChanged({
    $controls['SearchHint'].Visibility = if ([string]::IsNullOrEmpty($controls['TxtSearch'].Text)) { 'Visible' } else { 'Collapsed' }
    $script:searchTimer.Stop()
    $script:searchTimer.Start()
})
$controls['CmbCategory'].Add_SelectionChanged({ if ($script:allPolicyRows.Count -gt 0) { Update-FilteredView } })
$controls['ListPolicies'].AddHandler(
    [System.Windows.Controls.Primitives.ToggleButton]::CheckedEvent,
    [System.Windows.RoutedEventHandler]{ Update-RuleCounters }
)
$controls['ListPolicies'].AddHandler(
    [System.Windows.Controls.Primitives.ToggleButton]::UncheckedEvent,
    [System.Windows.RoutedEventHandler]{ Update-RuleCounters }
)

function Close-BraveProcesses {
    Get-Process -Name 'brave' -ErrorAction SilentlyContinue | ForEach-Object { [void]$_.CloseMainWindow() }
    for ($i = 0; $i -lt 10; $i++) {
        if (-not (Test-BraveRunning)) { break }
        Start-Sleep -Milliseconds 150
    }
    if (Test-BraveRunning) {
        Get-Process -Name 'brave' -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Milliseconds 250
    }
    Update-HeaderHealth
}

$controls['BtnElevate'].Add_Click({
    $exe = (Get-Process -Id $PID).Path
    $argLine = "-STA -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    try {
        Start-Process -FilePath $exe -ArgumentList $argLine -Verb RunAs
        $window.Close()
    }
    catch {
        # User declined UAC prompt; stay cleanly in preview mode
    }
})

$controls['BtnCloseBrave'].Add_Click({
    Close-BraveProcesses
    $controls['TxtLog'].Text = 'Closed Brave processes cleanly.'
    $controls['TxtFooterStatus'].Text = 'Brave closed cleanly. Ready to apply.'
})

function Set-ClipboardWithFeedback([System.Windows.Controls.Button]$Btn, [string]$Text, [string]$DefaultLabel) {
    [System.Windows.Clipboard]::SetText($Text)
    $Btn.Content = 'Copied'
    $controls['TxtFooterStatus'].Text = 'Copied filter URL(s) to clipboard.'
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds(1.5)
    $timer.Add_Tick({
        param($sender, $e)
        $Btn.Content = $DefaultLabel
        $sender.Stop()
    }.GetNewClosure())
    $timer.Start()
}

$controls['BtnCopyHageziPro'].Add_Click({ Set-ClipboardWithFeedback $controls['BtnCopyHageziPro'] 'https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt' 'Copy URL' })
$controls['BtnCopyHageziTif'].Add_Click({ Set-ClipboardWithFeedback $controls['BtnCopyHageziTif'] 'https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/tif.txt' 'Copy URL' })
$controls['BtnCopyBpc'].Add_Click({ Set-ClipboardWithFeedback $controls['BtnCopyBpc'] 'https://gitflic.ru/project/magnolia1234/bypass-paywalls-clean-filters/blob/raw?file=bpc-paywall-filter.txt' 'Copy URL' })
$controls['BtnCopyFilters'].Add_Click({
    $urls = @(
        'https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt',
        'https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/tif.txt',
        'https://gitflic.ru/project/magnolia1234/bypass-paywalls-clean-filters/blob/raw?file=bpc-paywall-filter.txt'
    ) -join "`r`n"
    Set-ClipboardWithFeedback $controls['BtnCopyFilters'] $urls 'Copy All 3 URLs'
})

function Open-BraveInternalPage([string]$Url) {
    $braveExe = Resolve-BraveExePath
    if ($null -eq $braveExe) {
        [System.Windows.MessageBox]::Show("Brave browser was not found on this PC. Install Brave first, then visit: $Url", 'Brave Not Found', 'OK', 'Information') | Out-Null
        return
    }
    Start-Process -FilePath $braveExe -ArgumentList $Url
}

$controls['BtnOpenFilters'].Add_Click({ Open-BraveInternalPage 'brave://settings/shields/filters' })
$controls['BtnOpenContainers'].Add_Click({ Open-BraveInternalPage 'brave://settings/braveContent' })
$controls['BtnPolicyPage'].Add_Click({ Open-BraveInternalPage 'brave://policy' })
$controls['BtnCopyLog'].Add_Click({
    if (-not [string]::IsNullOrEmpty($controls['TxtLog'].Text)) {
        [System.Windows.Clipboard]::SetText($controls['TxtLog'].Text)
        $controls['TxtFooterStatus'].Text = 'Activity log copied to clipboard.'
    }
})

$controls['BtnPreview'].Add_Click({
    $selected = @($script:allPolicyRows | Where-Object { $_.IsEnabled })
    $curr = Get-CurrentRegistryPolicies -RegPath $regPath
    $lines = New-Object System.Collections.Generic.List[string]
    [void]$lines.Add("DRY-RUN PREVIEW ($($selected.Count) policies selected; nothing written)")
    [void]$lines.Add('----------------------------------------------------------------')
    $pending = 0
    foreach ($entry in $selected) {
        $match = ($curr.Contains($entry.Name) -and (Test-PolicyValueMatch -CurrentVal $curr[$entry.Name] -TargetVal $entry.Value -Type $entry.Type))
        if (-not $match) { $pending++ }
        $v = ConvertTo-Json -InputObject $entry.Value -Compress
        [void]$lines.Add("$(if ($match) { '[APPLIED]  ' } else { '[WILL SET] ' }) $($entry.Title) ($($entry.Name) = $v)")
    }
    $controls['TxtLog'].Text = ($lines -join "`r`n")
    $controls['NavLog'].IsChecked = $true
    $controls['TxtFooterStatus'].Text = "Preview complete: $pending new changes would be written ($($selected.Count - $pending) already active)."
})

$controls['BtnApply'].Add_Click({
    if (-not (Test-IsAdmin)) {
        $ans = [System.Windows.MessageBox]::Show(
            'Administrator rights are needed to write Brave system policies. Restart BraveClean as Administrator?',
            'Administrator Required', 'YesNo', 'Question'
        )
        if ($ans -eq [System.Windows.MessageBoxResult]::Yes) {
            $controls['BtnElevate'].RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Button]::ClickEvent)))
        }
        return
    }

    $wantJsonUpdate = ([bool]$controls['ChkFixAdblockOnly'].IsChecked -or [bool]$controls['ChkCleanLayout'].IsChecked)
    $applyJsonNow = $wantJsonUpdate

    if ($wantJsonUpdate -and (Test-BraveRunning)) {
        $ans = [System.Windows.MessageBox]::Show(
            "Brave is currently running. Close Brave now so Vertical Tabs and profile fixes can apply cleanly?`n`nYes = Close Brave and apply everything`nNo = Apply system policies only`nCancel = Do nothing",
            'Close Brave', 'YesNoCancel', 'Question'
        )
        if ($ans -eq [System.Windows.MessageBoxResult]::Cancel) { return }
        if ($ans -eq [System.Windows.MessageBoxResult]::Yes) {
            Close-BraveProcesses
        }
        else {
            $applyJsonNow = $false
        }
    }

    try {
        $selected = @($script:allPolicyRows | Where-Object { $_.IsEnabled })
        $backup = Save-RegistryBackup -RegPath $regPath -BackupDir $BackupDir -ManagedPolicyNames ($selected | ForEach-Object { $_.Name })
        $lines = New-Object System.Collections.Generic.List[string]
        [void]$lines.Add("Backup saved: $backup")
        foreach ($entry in $selected) {
            Set-RegistryPolicyValue -RegPath $regPath -PolicyDef $entry
            [void]$lines.Add("[APPLIED] $($entry.Title) ($($entry.Name))")
        }
        if ($applyJsonNow) {
            $jsonMsgs = Update-LocalBraveJsonFiles -BackupDir $BackupDir -DisableAdblockOnly:([bool]$controls['ChkFixAdblockOnly'].IsChecked) -CleanLayout:([bool]$controls['ChkCleanLayout'].IsChecked) -DoApply
            foreach ($m in $jsonMsgs) { [void]$lines.Add($m) }
        }
        elseif ($wantJsonUpdate) {
            [void]$lines.Add('[Skipped] Vertical Tabs / Adblock-Only profile update skipped because Brave remained open.')
        }
        [void]$lines.Add('')
        [void]$lines.Add('DONE. Open Brave and visit brave://policy to verify Status: OK.')
        $controls['TxtLog'].Text = ($lines -join "`r`n")
        Rebuild-PolicyRows
        $controls['FooterDot'].Fill = ConvertTo-Brush '#4ADE80'
        $controls['TxtFooterStatus'].Text = "Applied $($selected.Count) rules cleanly. Open Brave to verify."
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'BraveClean', 'OK', 'Warning') | Out-Null
    }
})

function Invoke-RestoreFromPath([string]$Selector) {
    try {
        Assert-AdminForWrite
        $res = Invoke-RestoreBackup -RegPath $regPath -BackupDir $BackupDir -BackupSelector $Selector -DoApply
        $controls['TxtLog'].Text = ($res.Lines -join "`r`n")
        Rebuild-PolicyRows
        Refresh-BackupList
        $controls['TxtFooterStatus'].Text = 'Restored snapshot cleanly. Restart Brave to reload prior policies.'
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Restore Backup', 'OK', 'Warning') | Out-Null
    }
}

$controls['BtnUndo'].Add_Click({ Invoke-RestoreFromPath 'Latest' })
$controls['BtnRestoreSelected'].Add_Click({
    $sel = $controls['ListBackups'].SelectedItem
    if ($null -eq $sel -or -not $script:backupMap.ContainsKey([string]$sel)) {
        [System.Windows.MessageBox]::Show('Select a backup snapshot from the list first.', 'Restore Backup', 'OK', 'Information') | Out-Null
        return
    }
    Invoke-RestoreFromPath $script:backupMap[[string]$sel]
})

Rebuild-PolicyRows
Refresh-BackupList
$controls['TxtLog'].Text = 'Ready. Use Quick Setup to apply a preset, or open All Rules to adjust individual policies.'

if ($HeadlessSelfTest) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $controls['NavRules'].IsChecked = $true
    $controls['NavFilters'].IsChecked = $true
    $controls['NavBackups'].IsChecked = $true
    $controls['NavLog'].IsChecked = $true
    $controls['NavOverview'].IsChecked = $true

    if (-not $controls['ChkCleanLayout'].IsChecked -or -not $controls['ChkFixAdblockOnly'].IsChecked) {
        throw 'Expected vertical layout and Adblock-Only protection defaults to be checked.'
    }

    $controls['RadioOrigin'].IsChecked = $true
    $originCount = @($script:allPolicyRows | Where-Object { $_.IsEnabled }).Count
    $controls['RadioStrict'].IsChecked = $true
    $strictCount = @($script:allPolicyRows | Where-Object { $_.IsEnabled }).Count
    $controls['RadioClean'].IsChecked = $true

    $controls['TxtSearch'].Text = 'WebRTC'
    Update-FilteredView
    $searchMatchCount = $controls['ListPolicies'].Items.Count
    $controls['TxtSearch'].Text = ''
    Update-FilteredView

    # Exercise Preview Changes handler
    $controls['BtnPreview'].RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Button]::ClickEvent)))
    $previewLen = $controls['TxtLog'].Text.Length
    $sw.Stop()

    if ($originCount -lt 15 -or $strictCount -lt 60 -or $searchMatchCount -lt 1 -or $previewLen -lt 100) {
        throw "Self-test assertion failed: origin=$originCount strict=$strictCount search=$searchMatchCount previewLen=$previewLen"
    }
    Write-Output "[OK WPF GUI] Native dark console verified in $($sw.ElapsedMilliseconds)ms (Origin=$originCount, Strict=$strictCount, SearchWebRTC=$searchMatchCount)."
    $window.Close()
    return
}

[void]$window.ShowDialog()
