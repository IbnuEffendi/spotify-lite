$ErrorActionPreference = "Stop"

function Resolve-SpicetifyExe {
    $cmd = Get-Command spicetify -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links\spicetify.exe"),
        (Join-Path $env:LOCALAPPDATA "spicetify\spicetify.exe"),
        (Join-Path $env:APPDATA "spicetify\spicetify.exe")
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { return $c }
    }

    $wingetPkg = Get-ChildItem (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages") -Filter "spicetify.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($wingetPkg) { return $wingetPkg.FullName }

    return $null
}

$spicetifyExe = Resolve-SpicetifyExe
if (-not $spicetifyExe) {
    throw "spicetify.exe not found. Install Spicetify CLI first."
}

Write-Output "Using Spicetify: $spicetifyExe"
& $spicetifyExe --version

# Initialize config if missing
$spicetifyConfigDir = Join-Path $env:APPDATA "spicetify"
$configIni = Join-Path $spicetifyConfigDir "config-xpui.ini"
if (-not (Test-Path $configIni)) {
    & $spicetifyExe | Out-Null
}

# Create lightweight CSS theme
$themeDir = Join-Path $spicetifyConfigDir "Themes\LiteClean"
if (-not (Test-Path $themeDir)) {
    New-Item -ItemType Directory -Path $themeDir -Force | Out-Null
}

$liteCss = @"
/* Spotify LiteClean - minimize GPU/memory heavy visual components */
*, *::before, *::after {
    transition-duration: 0.01ms !important;
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
}

/* Hide Canvas looping video & Now Playing right-hand video/promo panel */
[data-testid="canvas-video"],
[data-testid="NPV_video"],
aside[aria-label="Now playing view"],
[data-testid="right-sidebar"] {
    display: none !important;
}

/* Hide heavy promo banners and upsell cards */
[data-testid="upgrade-button"],
.main-leaderboardComponent-container,
[data-testid="home-page"] [data-testid="billboard-slot"],
[data-testid="hpto-slot"] {
    display: none !important;
}
"@

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $themeDir "user.css"), $liteCss, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $themeDir "color.ini"), "", $utf8NoBom)

& $spicetifyExe config current_theme LiteClean inject_css 1 replace_colors 0 inject_theme_js 0 sidebar_config 0 home_config 1

# Stop Spotify before patching xpui.spa
$wasRunning = Get-Process -Name "Spotify" -ErrorAction SilentlyContinue
if ($wasRunning) {
    $wasRunning | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 1200
}

try {
    & $spicetifyExe restore backup | Out-Null
    & $spicetifyExe backup apply --no-restart
    if ($LASTEXITCODE -ne 0) {
        throw "spicetify exited with code $LASTEXITCODE"
    }
    Write-Output "Spicetify LiteClean theme applied successfully."
} catch {
    Write-Warning "Spicetify apply failed ($($_.Exception.Message)). Restoring original Spotify files to stay safe..."
    try {
        & $spicetifyExe restore
    } catch {
        # Ignore restore errors if backup did not complete
    }
    exit 1
}
