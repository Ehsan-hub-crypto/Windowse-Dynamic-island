param(
    [string]$BuildDir = "",
    [string]$DistDir = ""
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$dist = if ([string]::IsNullOrEmpty($DistDir)) { Join-Path $root "dist" } else { $DistDir }
$build = if ([string]::IsNullOrEmpty($BuildDir)) { Join-Path $root "build" } else { $BuildDir }
if (Test-Path $build) { Remove-Item $build -Recurse -Force -ErrorAction SilentlyContinue }
if (Test-Path $dist) {
    Get-ChildItem -Path $dist -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Path $build -Force | Out-Null
New-Item -ItemType Directory -Path $dist -Force | Out-Null

$csc = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$fw = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319"
$wpf = "$fw\WPF"
$winmd = "C:\Windows\System32\WinMetadata"

$appSources = @(
    "$root\src\AssemblyInfo.cs",
    "$root\src\Program.cs",
    "$root\src\Core\Logger.cs",
    "$root\src\Core\Models.cs",
    "$root\src\Core\EventBus.cs",
    "$root\src\Core\SingleInstance.cs",
    "$root\src\Core\StartupHelper.cs",
    "$root\src\Core\WinRtHelper.cs",
    "$root\src\Core\Win32Interop.cs",
    "$root\src\Core\SecurityHelpers.cs",
    "$root\src\Modules\SettingsManager.cs",
    "$root\src\Modules\NotificationManager.cs",
    "$root\src\Modules\MediaManager.cs",
    "$root\src\Modules\BrowserManager.cs",
    "$root\src\Modules\TimerManager.cs",
    "$root\src\Modules\SystemMonitor.cs",
    "$root\src\Modules\OverlayManager.cs",
    "$root\src\Modules\WifiService.cs",
    "$root\src\Modules\PerAppAudio.cs",
    "$root\src\Modules\LyricsService.cs",
    "$root\src\Modules\ScreenCaptureService.cs",
    "$root\src\Modules\ClipboardManager.cs",
    "$root\src\Modules\ExpressionEvaluator.cs",
    "$root\src\Modules\UnitConverter.cs",
    "$root\src\Modules\SpotlightService.cs",
    "$root\src\Modules\FileDropService.cs",
    "$root\src\Modules\AdaptiveThemeService.cs",
    "$root\src\Modules\PluginManager.cs",
    "$root\src\Modules\LiveActivityManager.cs",
    "$root\src\Modules\GeminiService.cs",
    "$root\src\UI\ThemeAndIcons.cs",
    "$root\src\UI\AnimationEngine.cs",
    "$root\src\UI\IconGenerator.cs",
    "$root\src\UI\IslandWindow.cs",
    "$root\src\UI\ClipboardWindow.cs",
    "$root\src\UI\SpotlightWindow.cs",
    "$root\src\UI\CommandCenterWindow.cs",
    "$root\src\UI\NotesWindow.cs",
    "$root\src\UI\RegionSelectWindow.cs",
    "$root\src\UI\WorkspaceWindow.cs",
    "$root\src\UI\SettingsWindow.cs"
)

$appRefs = @(
    "/r:$fw\System.dll",
    "/r:$fw\System.Core.dll",
    "/r:$fw\System.Drawing.dll",
    "/r:$fw\System.Windows.Forms.dll",
    "/r:$fw\System.Management.dll",
    "/r:$fw\System.Security.dll",
    "/r:$fw\System.Data.dll",
    "/r:$fw\System.Runtime.Serialization.dll",
    "/r:$fw\System.Xml.dll",
    "/r:$fw\System.Runtime.dll",
    "/r:$fw\System.Runtime.InteropServices.WindowsRuntime.dll",
    "/r:$fw\System.Threading.Tasks.dll",
    "/r:$fw\System.Xaml.dll",
    "/r:$wpf\WindowsBase.dll",
    "/r:$wpf\PresentationCore.dll",
    "/r:$wpf\PresentationFramework.dll",
    "/r:$wpf\UIAutomationClient.dll",
    "/r:$wpf\UIAutomationTypes.dll",
    "/r:$winmd\Windows.Media.winmd",
    "/r:$winmd\Windows.Foundation.winmd",
    "/r:$winmd\Windows.Storage.winmd",
    "/r:$winmd\Windows.UI.winmd",
    "/r:$winmd\Windows.Devices.winmd",
    "/r:$winmd\Windows.ApplicationModel.winmd"
)

Write-Host "[1/4] Building bootstrap compiler pass to generate multi-size nova-island.ico..." -ForegroundColor Cyan
$bootExe = "$build\nova-boot.exe"
$icoPath = "$build\nova-island.ico"
& $csc /nologo /optimize+ /platform:x64 /target:winexe "/out:$bootExe" $appRefs $appSources
if ($LASTEXITCODE -ne 0) { throw "Bootstrap compilation failed." }

& $bootExe --gen-icon $icoPath | Out-Null
Start-Sleep -Milliseconds 300
if (!(Test-Path $icoPath)) { throw "Icon generation failed." }

Write-Host "[2/4] Building production NOVA-ISLAND.exe (with embedded icon)..." -ForegroundColor Cyan
$appExe = "$build\NOVA-ISLAND.exe"
& $csc /nologo /optimize+ /platform:x64 /target:winexe "/win32icon:$icoPath" "/out:$appExe" $appRefs $appSources
if ($LASTEXITCODE -ne 0) { throw "NOVA-ISLAND compilation failed." }

Write-Host "[3/4] Building NOVA-ISLAND-Uninstall.exe..." -ForegroundColor Cyan
$uninstExe = "$build\NOVA-ISLAND-Uninstall.exe"
$instRefs = @(
    "/r:$fw\System.dll",
    "/r:$fw\System.Core.dll",
    "/r:$fw\System.Xaml.dll",
    "/r:$fw\Microsoft.CSharp.dll",
    "/r:$wpf\WindowsBase.dll",
    "/r:$wpf\PresentationCore.dll",
    "/r:$wpf\PresentationFramework.dll"
)
& $csc /nologo /optimize+ /platform:x64 /target:winexe "/win32icon:$icoPath" "/out:$uninstExe" $instRefs `
    "$root\installer\UninstallerAssemblyInfo.cs" "$root\installer\UninstallApp.cs"
if ($LASTEXITCODE -ne 0) { throw "Uninstaller compilation failed." }

Write-Host "[4/4] Packaging self-contained NOVA-ISLAND-Setup.exe..." -ForegroundColor Cyan
$setupExe = "$dist\NOVA-ISLAND-Setup.exe"
& $csc /nologo /optimize+ /platform:x64 /target:winexe "/win32icon:$icoPath" "/out:$setupExe" $instRefs `
    "/res:$appExe,NOVA-ISLAND.exe" `
    "/res:$uninstExe,NOVA-ISLAND-Uninstall.exe" `
    "/res:$icoPath,nova-island.ico" `
    "$root\installer\InstallerAssemblyInfo.cs" "$root\installer\SetupApp.cs"
if ($LASTEXITCODE -ne 0) { throw "Setup installer compilation failed." }

Copy-Item $appExe "$dist\NOVA-ISLAND.exe" -Force
Copy-Item $uninstExe "$dist\NOVA-ISLAND-Uninstall.exe" -Force
Copy-Item $icoPath "$dist\nova-island.ico" -Force

Write-Host ""
Write-Host "BUILD SUCCEEDED!" -ForegroundColor Green
Get-ChildItem $dist | Select-Object Name, @{Name="SizeKB";Expression={[Math]::Round($_.Length/1KB,1)}} | Format-Table -AutoSize
