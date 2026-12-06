# spotify-lite

Lightweight Windows RAM optimizer and minimize trimmer for the official Win32 Spotify desktop app.
Works for both Free and Premium accounts without API keys, third-party audio streams, or DRM workarounds.

![Spotify Lite RAM benchmark](docs/assets/benchmark-comparison.svg)

---

## Ringkasan Singkat Bahasa Indonesia

- **Fungsi utama** menekan pemakaian RAM aplikasi resmi Spotify Windows dari ~1,18 GB menjadi ~1,06 GB saat aktif, dan otomatis memangkas working set menjadi **26,4 MB** sesaat setelah minimize (stabil di **~200 MB** saat berjalan di background).
- **Cara kerja aman** hanya mengatur preferensi `ui.hardware_acceleration=false` secara aman tanpa menyentuh `autologin`, membatasi JS heap V8 (`--max-old-space-size=256`), menurunkan prioritas renderer ke `BelowNormal`, memanggil `EmptyWorkingSet` saat transisi minimize, serta melakukan re-trim berkala khusus proses `renderer` jika melebihi `220 MB` (jeda 10 menit).
- **Watcher super ringan** dikompilasi ke native C# (`spotify-optimizer.exe`, ~14,7 MB RAM) dan otomatis berhenti 30 detik setelah Spotify ditutup.
- **Cara pasang cepat** clone repo ini lalu jalankan `.\install.bat`, kemudian cari **Spotify Lite** di Start Menu dan klik kanan **Pin to taskbar**.

---

## Benchmarks and Comparisons

Measured on Windows 11 with the official Win32 Spotify desktop installer (`1.3.12.2781`) across all 7 child processes:

| Process Type | Vanilla Active (HW Accel ON) | Spotify Lite Active | Minimized (On Trim / Settled +5s) |
| :--- | :--- | :--- | :--- |
| **`renderer`** | `407.0 MB` | `452.5 MB` | `8.8 MB` / `133.3 MB` (`BelowNormal`) |
| **`main/browser`** | `373.1 MB` | `321.9 MB` | `13.8 MB` / `46.9 MB` |
| **`gpu-process`** | `209.8 MB` | `94.1 MB` | `2.2 MB` / `6.2 MB` |
| **`utility` (x3)** | `177.3 MB` | `177.4 MB` | `1.6 MB` / `13.7 MB` |
| **`crashpad-handler`** | `12.2 MB` | `12.3 MB` | `0.0 MB` / `0.2 MB` |
| **Total Spotify Working Set** | **`1,179.5 MB`** | **`1,058.3 MB`** (`-121.2 MB`) | **`26.4 MB`** / **`200.4 MB`** (`-83.0%`) |

### Engineering Notes from A/B Testing

- **Why `--disable-gpu-compositing` is excluded:** A/B testing showed that forcing `--disable-gpu-compositing` pushed software raster tiles into the `renderer` process, inflating `renderer` to `557.7 MB` and raising total RAM to `1,159.8 MB`.
- **Why `spotify-optimizer.exe` is compiled C# instead of PowerShell:** A persistent PowerShell background watcher with CIM/WMI assemblies consumed `89.1 MB` on its own, whereas the compiled `.NET` Win32 binary uses only `~14.7 MB` and zero WMI queries.
- **Why keeping the Now Playing right sidebar is worth it:** Restoring the right-hand Now Playing panel and UI animations only added `~27.4 MB` (`1,030.9 MB` -> `1,058.3 MB`) while active, preserving the full desktop UX while keeping minimized settled memory at `~200.4 MB` (`83.0%` lower than vanilla).
- **Why trimming runs on minimize transitions plus threshold-guarded cooldown:** Calling `EmptyWorkingSet` continuously every second causes audio/UI page faults, so `spotify-optimizer.exe` trims once when the Chromium window transitions to minimized or tray, then only re-trims heavy `renderer` processes (`>220 MB`) with a `10-minute` cooldown while minimized (leaving `main/browser` and audio utility processes untouched) and restores `Normal` priority immediately when reopened.
- **Working set vs private commit:** `EmptyWorkingSet` moves idle UI pages out of active physical RAM into standby/pagefile so other apps can use that physical memory immediately without crashing Spotify playback.

---

## Quick Install

Requires Windows 10 or Windows 11 with the standard Win32 Spotify installer (`%APPDATA%\Spotify\Spotify.exe`, not the Microsoft Store UWP package).

### Option 1 - Automatic Installer (Recommended)

Clone the repository and run `install.bat` to compile `spotify-optimizer.exe` locally with Windows' built-in `.NET Framework 4.0` compiler and create the Start Menu shortcut:

```powershell
git clone https://github.com/IbnuEffendi/spotify-lite.git
cd spotify-lite
.\install.bat
```

### Option 2 - Custom PowerShell Install

Use `install.ps1` directly if you also want a Desktop shortcut or want to apply the optional Spicetify CSS tweak during setup:

```powershell
# Start Menu shortcut only (ideal if you hide Desktop icons)
powershell -ExecutionPolicy Bypass -File .\install.ps1

# Also create Desktop shortcut and apply Spicetify LiteClean theme
powershell -ExecutionPolicy Bypass -File .\install.ps1 -DesktopShortcut -ApplySpicetify
```

### Pinning to Taskbar (No Desktop Icons Needed)

1. Press the `Windows` key and search for **Spotify Lite**.
2. Right-click **Spotify Lite** in the Windows Apps list and select **Pin to taskbar** (or **Pin to Start**).
3. Launch **Spotify Lite** from the Taskbar or Start Menu whenever you listen to music.

---

## Included Scripts

- `install.ps1` / `install.bat` - Compiles `SpotifyOptimizer.cs` into `spotify-optimizer.exe` and installs the **Spotify Lite** shortcut into `%APPDATA%\Microsoft\Windows\Start Menu\Programs\`.
- `Spotify-Lite.bat` / `launch-spotify-lite.ps1` - Safely ensures `ui.hardware_acceleration=false` in `%APPDATA%\Spotify\prefs`, launches Spotify with `--js-flags="--max-old-space-size=256"` (supports `-Restart` and `-Minimized`), and starts `spotify-optimizer.exe` if not already running.
- `SpotifyOptimizer.cs` - Lightweight native C# watcher that monitors Spotify's `Chrome_WidgetWin_1` / `Chrome_WidgetWin_0` window every 3 seconds, trims working set and lowers heavy child priority on minimize, performs threshold-guarded (`>220 MB`, 10-minute cooldown) renderer-only periodic trims while minimized, restores `Normal` priority on unminimize, supports `--trim-now` for one-shot trimming, and exits 30 seconds after Spotify closes.
- `spotify-health.ps1` - Prints per-process RAM breakdown, `NPSMSvc_*` service RAM/CPU, and `%LOCALAPPDATA%\Spotify\Storage` cache size; supports `-Reset` and `-AutoResetThresholdMB <MB>` to clear Browser/GPU caches and relaunch cleanly.
- `apply-spicetify-lite.ps1` - Optional script that configures a minimal `LiteClean` Spicetify theme (`inject_css=1`, `replace_colors=0`, `inject_theme_js=0`) to hide Canvas looping videos and heavy promo cards while keeping the right-hand Now Playing panel and UI animations intact.
- `uninstall.ps1` - Stops `spotify-optimizer.exe`, removes Start Menu and Desktop shortcuts, deletes compiled binaries, restores hardware acceleration preference, and optionally restores vanilla Spotify via `-RestoreSpicetify`.

---

## Optional Minimal UI via Spicetify

If you want to trim visual elements such as Canvas looping videos and heavy promo banners without removing the right-hand Now Playing panel, install Spicetify CLI (`winget install Spicetify.Spicetify`) and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\apply-spicetify-lite.ps1
```

Re-run `apply-spicetify-lite.ps1` whenever Spotify updates itself.
If a future Spotify update breaks compatibility, run `spicetify restore` or `.\uninstall.ps1 -RestoreSpicetify` to revert to untouched vanilla files.

---

## Privacy and Safety

- No binaries (`.exe`) are committed to this repository; `install.bat` compiles `SpotifyOptimizer.cs` directly from readable source on your machine using built-in Windows `csc.exe`.
- `launch-spotify-lite.ps1` and `uninstall.ps1` only toggle `ui.hardware_acceleration` in `%APPDATA%\Spotify\prefs` and never read, log, or alter `autologin.*` credential lines.
- All file paths are resolved dynamically via `%APPDATA%`, `%LOCALAPPDATA%`, and script-relative directories.

---

## Uninstall

Run `uninstall.ps1` to remove all shortcuts, compiled files, and preference changes:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1

# Also revert Spicetify modifications if applied
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -RestoreSpicetify
```

---

## License

MIT License - see [LICENSE](LICENSE).
