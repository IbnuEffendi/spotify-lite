param(
    [switch]$DesktopShortcut,
    [switch]$ApplySpicetify
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$spotifyExe = Join-Path $env:APPDATA "Spotify\Spotify.exe"
$batPath = Join-Path $scriptDir "Spotify-Lite.bat"
$csPath = Join-Path $scriptDir "SpotifyOptimizer.cs"
$optExePath = Join-Path $scriptDir "spotify-optimizer.exe"

if (-not (Test-Path $spotifyExe)) {
    Write-Warning "Spotify desktop app was not found at $spotifyExe. Make sure the standard Win32 Spotify installer is installed before launching."
}

# Resolve built-in .NET C# compiler
$cscCandidates = @(
    "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
    "C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)
$cscExe = $cscCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $cscExe) {
    throw "Could not find .NET Framework 4.0 csc.exe on this system."
}

# Stop running optimizer before recompiling
$runningOpt = Get-Process -Name "spotify-optimizer" -ErrorAction SilentlyContinue
if ($runningOpt) {
    $runningOpt | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 400
}

Write-Output "Compiling spotify-optimizer.exe..."
& $cscExe /nologo /target:winexe /optimize+ "/out:$optExePath" "$csPath"
if ($LASTEXITCODE -ne 0) {
    throw "Compilation failed with exit code $LASTEXITCODE"
}

$ws = New-Object -ComObject WScript.Shell
$iconLoc = if (Test-Path $spotifyExe) { "$spotifyExe,0" } else { "shell32.dll,137" }

# Create Start Menu shortcut (appears in Windows Apps list and can be pinned to Taskbar)
$startMenuDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
if (-not (Test-Path $startMenuDir)) {
    New-Item -ItemType Directory -Path $startMenuDir -Force | Out-Null
}
$startShortcut = Join-Path $startMenuDir "Spotify Lite.lnk"
$sc = $ws.CreateShortcut($startShortcut)
$sc.TargetPath = $batPath
$sc.WorkingDirectory = $scriptDir
$sc.IconLocation = $iconLoc
$sc.WindowStyle = 7
$sc.Description = "Launch Spotify with RAM and CPU optimizations"
$sc.Save()
Write-Output "Created Start Menu shortcut: $startShortcut"

if ($DesktopShortcut) {
    $desktopDir = [Environment]::GetFolderPath("Desktop")
    $deskShortcut = Join-Path $desktopDir "Spotify Lite.lnk"
    $dsc = $ws.CreateShortcut($deskShortcut)
    $dsc.TargetPath = $batPath
    $dsc.WorkingDirectory = $scriptDir
    $dsc.IconLocation = $iconLoc
    $dsc.WindowStyle = 7
    $dsc.Description = "Launch Spotify with RAM and CPU optimizations"
    $dsc.Save()
    Write-Output "Created Desktop shortcut: $deskShortcut"
}

if ($ApplySpicetify) {
    $spicetifyScript = Join-Path $scriptDir "apply-spicetify-lite.ps1"
    if (Test-Path $spicetifyScript) {
        & $spicetifyScript
    }
}

Write-Output ""
Write-Output "Installation complete!"
Write-Output "Next steps:"
Write-Output "1. Open Windows Start Menu and search for 'Spotify Lite'."
Write-Output "2. Right-click 'Spotify Lite' -> 'Pin to taskbar' (or 'Pin to Start') for 1-click access."
