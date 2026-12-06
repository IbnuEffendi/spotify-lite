param(
    [switch]$RestoreSpicetify
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$optExePath = Join-Path $scriptDir "spotify-optimizer.exe"
$prefsPath = Join-Path $env:APPDATA "Spotify\prefs"

$runningOpt = Get-Process -Name "spotify-optimizer" -ErrorAction SilentlyContinue
if ($runningOpt) {
    $runningOpt | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 400
    Write-Output "Stopped spotify-optimizer.exe."
}

$shortcuts = @(
    (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Spotify Lite.lnk"),
    (Join-Path ([Environment]::GetFolderPath("Desktop")) "Spotify Lite.lnk")
)
foreach ($lnk in $shortcuts) {
    if (Test-Path $lnk) {
        Remove-Item -Path $lnk -Force -ErrorAction SilentlyContinue
        Write-Output "Removed shortcut: $lnk"
    }
}

if (Test-Path $optExePath) {
    Remove-Item -Path $optExePath -Force -ErrorAction SilentlyContinue
    Write-Output "Removed compiled binary: $optExePath"
}

# Remove ui.hardware_acceleration=false from prefs without touching autologin.*
if (Test-Path $prefsPath) {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $lines = [System.IO.File]::ReadAllLines($prefsPath, $utf8NoBom)
    $filtered = New-Object System.Collections.Generic.List[string]
    $changed = $false
    foreach ($line in $lines) {
        if ($line -match '^ui\.hardware_acceleration=false$') {
            $changed = $true
            continue
        }
        $filtered.Add($line)
    }
    if ($changed) {
        [System.IO.File]::WriteAllLines($prefsPath, $filtered, $utf8NoBom)
        Write-Output "Restored Spotify hardware acceleration preference."
    }
}

if ($RestoreSpicetify) {
    $cmd = Get-Command spicetify -ErrorAction SilentlyContinue
    $spicetifyExe = if ($cmd) { $cmd.Source } else { Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links\spicetify.exe" }
    if (Test-Path $spicetifyExe) {
        $spRunning = Get-Process -Name "Spotify" -ErrorAction SilentlyContinue
        if ($spRunning) {
            $spRunning | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 1200
        }
        & $spicetifyExe restore
        Write-Output "Restored vanilla Spotify via Spicetify."
    }
}

Write-Output "Uninstall complete."
