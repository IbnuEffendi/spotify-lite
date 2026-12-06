param(
    [switch]$Restart,
    [switch]$Minimized
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$spotifyExe = Join-Path $env:APPDATA "Spotify\Spotify.exe"
$prefsPath = Join-Path $env:APPDATA "Spotify\prefs"
$optimizerExe = Join-Path $scriptDir "spotify-optimizer.exe"

if (-not (Test-Path $spotifyExe)) {
    throw "Spotify executable not found at: $spotifyExe"
}

if ($Restart) {
    $existing = Get-Process -Name "Spotify" -ErrorAction SilentlyContinue
    if ($existing) {
        $existing | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 1200
    }
}

# Safely set ui.hardware_acceleration=false without touching autologin.*
if (Test-Path $prefsPath) {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $lines = [System.IO.File]::ReadAllLines($prefsPath, $utf8NoBom)
    $found = $false
    $updated = New-Object System.Collections.Generic.List[string]
    foreach ($line in $lines) {
        if ($line -match '^ui\.hardware_acceleration=') {
            $updated.Add('ui.hardware_acceleration=false')
            $found = $true
        } else {
            $updated.Add($line)
        }
    }
    if (-not $found) {
        $updated.Add('ui.hardware_acceleration=false')
    }
    [System.IO.File]::WriteAllLines($prefsPath, $updated, $utf8NoBom)
}

# Cap V8 JS heap without --disable-gpu-compositing (which inflates renderer memory)
$argString = '--js-flags="--max-old-space-size=256"'
if ($Minimized) {
    $argString += ' --minimized'
}

Start-Process -FilePath $spotifyExe -ArgumentList $argString | Out-Null

# Start lightweight C# minimize optimizer if not already running
$optRunning = Get-Process -Name "spotify-optimizer" -ErrorAction SilentlyContinue
if (-not $optRunning -and (Test-Path $optimizerExe)) {
    Start-Process -FilePath $optimizerExe -WindowStyle Hidden | Out-Null
}
