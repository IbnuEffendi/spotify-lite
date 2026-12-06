param(
    [switch]$Reset,
    [int]$AutoResetThresholdMB = 0
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$launcher = Join-Path $scriptDir "launch-spotify-lite.ps1"

function Get-SpotifyBreakdown {
    $procs = Get-CimInstance Win32_Process -Filter "Name='Spotify.exe'" -ErrorAction SilentlyContinue
    if (-not $procs) {
        return [PSCustomObject]@{
            Count   = 0
            TotalMB = 0
            Items   = @()
        }
    }

    $items = foreach ($p in $procs) {
        $type = "main/browser"
        if ($p.CommandLine -match '--type=([^\s]+)') {
            $type = $matches[1]
        }
        [PSCustomObject]@{
            PID    = $p.ProcessId
            Type   = $type
            RAM_MB = [math]::Round($p.WorkingSetSize / 1MB, 1)
        }
    }

    $totalMB = [math]::Round((($procs | Measure-Object WorkingSetSize -Sum).Sum / 1MB), 1)
    return [PSCustomObject]@{
        Count   = $procs.Count
        TotalMB = $totalMB
        Items   = ($items | Sort-Object RAM_MB -Descending)
    }
}

$spInfo = Get-SpotifyBreakdown

Write-Output "=== SPOTIFY HEALTH ==="
if ($spInfo.Count -eq 0) {
    Write-Output "Spotify is not currently running."
} else {
    $spInfo.Items | Format-Table -AutoSize
    Write-Output ("Spotify_Count=" + $spInfo.Count + " Total_RAM_MB=" + $spInfo.TotalMB)
}

Write-Output "=== NPSMSvc ==="
$npsms = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^NPSMSvc' }
foreach ($svc in $npsms) {
    $svcRam = 0
    $svcCpu = 0
    if ($svc.ProcessId -gt 0) {
        $p = Get-Process -Id $svc.ProcessId -ErrorAction SilentlyContinue
        if ($p) {
            $svcRam = [math]::Round($p.WorkingSet64 / 1MB, 1)
            $svcCpu = [math]::Round($p.CPU, 2)
        }
    }
    Write-Output ("Service=" + $svc.Name + " State=" + $svc.State + " PID=" + $svc.ProcessId + " RAM_MB=" + $svcRam + " CPU_s=" + $svcCpu)
}

$storageDir = Join-Path $env:LOCALAPPDATA "Spotify\Storage"
$storageMB = 0
if (Test-Path $storageDir) {
    $sumBytes = (Get-ChildItem -Path $storageDir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    if ($sumBytes) {
        $storageMB = [math]::Round($sumBytes / 1MB, 1)
    }
}
Write-Output ("=== STORAGE ===`nStorage_MB=" + $storageMB)

$shouldReset = $Reset -or ($AutoResetThresholdMB -gt 0 -and $spInfo.TotalMB -gt $AutoResetThresholdMB)

if ($shouldReset) {
    Write-Output "`n=== RESETTING SPOTIFY LITE ==="
    $existing = Get-Process -Name "Spotify" -ErrorAction SilentlyContinue
    if ($existing) {
        $existing | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 1500
    }

    $cachePaths = @(
        (Join-Path $env:LOCALAPPDATA "Spotify\Browser\Cache"),
        (Join-Path $env:LOCALAPPDATA "Spotify\Browser\Code Cache"),
        (Join-Path $env:LOCALAPPDATA "Spotify\Browser\GPUCache")
    )
    foreach ($cp in $cachePaths) {
        if (Test-Path $cp) {
            Remove-Item -Path $cp -Recurse -Force -ErrorAction SilentlyContinue
            Write-Output "Cleared cache: $cp"
        }
    }

    try {
        Restart-Service -Name "NPSMSvc_*" -Force -ErrorAction Stop
        Write-Output "Restarted NPSMSvc_* service."
    } catch {
        Write-Output "Note: Could not restart NPSMSvc_* (requires Administrator privileges): $($_.Exception.Message)"
    }

    if (Test-Path $launcher) {
        & $launcher
        Write-Output "Relaunched Spotify Lite."
    } else {
        Write-Warning "Launcher not found: $launcher"
    }
}
