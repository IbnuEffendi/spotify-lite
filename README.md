# spotify-lite

Lightweight Windows RAM optimizer and minimize trimmer for the **official Spotify desktop app**.
It does **not** replace, crack, or patch Spotify's files - instead, it launches your existing official Spotify installation with memory-friendly Chromium flags and trims idle UI RAM automatically when minimized.

![Spotify Lite RAM benchmark](docs/assets/benchmark-comparison.svg)

---

## Panduan & Penjelasan Bahasa Indonesia

### Apa itu Spotify Lite?

- **Bukan aplikasi bajakan atau pemutar pihak ketiga:** `spotify-lite` hanya bertindak sebagai peluncur (*launcher*) dan penghemat RAM tingkat Windows untuk aplikasi **Spotify Desktop resmi** yang sudah terpasang di laptop/PC kamu.
- **Efek penghematan RAM:** Mengurangi pemakaian RAM Spotify dari **~1,18 GB** menjadi **~1,08 GB** saat jendela dibuka, dan memangkasnya otomatis menjadi **46,2 MB** sesaat setelah di-minimize (stabil di **~208 MB** saat memutar musik di background - hemat **82,3%**).
- **Watcher super ringan:** Dijalankan oleh program native C# (`spotify-optimizer.exe`, hanya ~14,6 MB RAM) yang otomatis mati sendiri 30 detik setelah Spotify ditutup.

### Syarat Wajib Sebelum Pasang

1. **Install Spotify Desktop resmi terlebih dahulu** dari website Spotify: [Download Spotify for Windows](https://www.spotify.com/download/windows/).
2. **Jangan gunakan versi Microsoft Store** - pastikan yang terpasang adalah installer standar dari website Spotify (file aplikasinya berada di `%APPDATA%\Spotify\Spotify.exe`).
3. **Login ke akun Spotify kamu** (akun Free maupun Premium sama-sama bisa) di aplikasi Spotify seperti biasa.
4. **Matikan auto-start bawaan Spotify:** Buka **Settings** di Spotify -> matikan opsi **Open Spotify automatically after you log into the computer**, agar Windows tidak menjalankan Spotify biasa secara diam-diam tanpa optimizer.

### Cara Pasang Cepat

1. Download repo ini (klik tombol **Code -> Download ZIP** lalu ekstrak, atau `git clone https://github.com/IbnuEffendi/spotify-lite.git`).
2. Buka folder hasil ekstrak lalu klik dua kali **`install.bat`**.
3. Tunggu sampai muncul pesan `Installation complete!`, lalu tekan tombol apa saja untuk menutup jendela.

### PENTING - Cara Menjalankan (Jangan Salah Klik Ikon!)

Banyak pengguna baru mengira setelah pasang, mereka cukup membuka ikon **Spotify** yang lama - **itu keliru**.
Kalau kamu membuka ikon **Spotify** biasa, optimizer tidak ikut berjalan dan RAM tetap ~1,18 GB.

Agar penghematan RAM aktif setiap hari:
1. Jika di Taskbar kamu sudah tersemat ikon **Spotify** lama, klik kanan ikon tersebut lalu pilih **Unpin from taskbar**.
2. Tekan tombol **Windows** (Start Menu), ketik **`Spotify Lite`**.
3. Klik kanan **`Spotify Lite`** -> pilih **Pin to taskbar** (atau **Pin to Start**).
4. Selanjutnya, **selalu buka Spotify lewat shortcut `Spotify Lite`** tersebut, lalu minimize seperti biasa saat mendengarkan musik atau podcast.

### Keamanan Akun, Stream Count, Iklan & Aturan Spotify

- **100% Patuh Aturan (*Terms of Service*):** Tidak ada satu pun file aplikasi Spotify yang dimodifikasi atau di-patch.
- **Akun & Login Aman:** Skrip hanya mengubah preferensi resmi `ui.hardware_acceleration=false` di file `prefs` dan tidak pernah membaca atau mengubah data login (`autologin.*`).
- **Stream Count & Spotify Wrapped Tetap Terhitung:** Audio tetap diputar langsung oleh aplikasi resmi Spotify ke server Spotify dengan prioritas proses audio normal.
- **Iklan Akun Free Tetap Jalan Normal:** Tidak ada pemblokiran iklan, tidak ada bypass DRM, dan tidak ada manipulasi fitur Premium.

---

## Account, Stream Count, Ads, and ToS Safety

`spotify-lite` is built strictly as an **OS-level wrapper** around the untouched official Spotify desktop client:

- **Zero Client File Modification:** No files inside Spotify's installation or `.spa` bundles are extracted, patched, or replaced.
- **Account Safety:** Launch and uninstall scripts only toggle Spotify's own `ui.hardware_acceleration` preference in `%APPDATA%\Spotify\prefs` and never read, log, or touch `autologin.*` credentials.
- **Stream Counts & Wrapped Intact:** Playback runs natively inside the official Spotify app with `main/browser` and audio utility processes kept at `Normal` priority.
- **Ads Unmodified:** Free-tier audio ads and visual slots play normally without any ad-blocking, network filtering, or DRM circumvention.
- **Standard Windows APIs Only:** `spotify-optimizer.exe` solely uses documented Windows process management APIs (`PriorityClass` and `EmptyWorkingSet`) when the Spotify window is minimized.

---

## Prerequisites

1. **Windows 10 or Windows 11** (64-bit or 32-bit; `.NET Framework 4.0` compiler `csc.exe` is built into Windows).
2. **Official Win32 Spotify Desktop App** installed and logged in from [spotify.com/download/windows](https://www.spotify.com/download/windows/).
   The Microsoft Store (UWP) edition is **not** supported because Windows restricts process/flag launching inside UWP sandboxes (`%APPDATA%\Spotify\Spotify.exe` must exist).
3. **Disable Spotify's built-in startup launch:** In Spotify **Settings -> Startup and Window Behavior**, set **Open Spotify automatically after you log into the computer** to **No** so Windows does not launch an unoptimized Spotify instance in the background.

---

## Quick Install and How to Use

### Option 1 - Download ZIP (Beginner Friendly)

1. Click **Code -> Download ZIP** at the top of this repository and extract the folder somewhere permanent (for example `Documents\spotify-lite`).
2. Double-click **`install.bat`** to compile `spotify-optimizer.exe` locally and register **Spotify Lite** in your Windows Start Menu.

### Option 2 - Git Clone

```powershell
git clone https://github.com/IbnuEffendi/spotify-lite.git
cd spotify-lite
.\install.bat
```

To also create a Desktop shortcut:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -DesktopShortcut
```

### Important - Always Open "Spotify Lite", Not Regular "Spotify"

Opening the original **Spotify** shortcut launches Spotify without Chromium memory flags or the minimize watcher.

1. Right-click the regular **Spotify** icon on your Taskbar (if pinned) and click **Unpin from taskbar**.
2. Press the `Windows` key and search for **`Spotify Lite`**.
3. Right-click **`Spotify Lite`** and select **Pin to taskbar** (or **Pin to Start**).
4. Always launch Spotify from **`Spotify Lite`**, and simply minimize it while listening.

---

## Benchmarks and Comparisons

Measured on Windows 11 with the untouched official Win32 Spotify desktop installer (`1.3.12.2781`) across all 7 child processes:

| Process Type | Vanilla Active (HW Accel ON) | Spotify Lite Active | Minimized (On Trim / Settled +5s) |
| :--- | :--- | :--- | :--- |
| **`renderer`** | `407.0 MB` | `424.7 MB` | `16.2 MB` / `134.9 MB` (`BelowNormal`) |
| **`main/browser`** | `373.1 MB` | `369.1 MB` | `18.8 MB` / `50.5 MB` |
| **`gpu-process`** | `209.8 MB` | `94.5 MB` | `2.2 MB` / `6.2 MB` |
| **`utility` (x3)** | `177.3 MB` | `178.5 MB` | `9.0 MB` / `16.5 MB` |
| **`crashpad-handler`** | `12.2 MB` | `12.3 MB` | `0.0 MB` / `0.2 MB` |
| **Total Spotify Working Set** | **`1,179.5 MB`** | **`1,079.1 MB`** (`-100.4 MB`) | **`46.2 MB`** / **`208.3 MB`** (`-82.3%`) |

### Engineering Notes from A/B Testing

- **Why `--disable-gpu-compositing` is excluded:** A/B testing showed that forcing `--disable-gpu-compositing` pushed software raster tiles into the `renderer` process, inflating `renderer` to `557.7 MB` and raising total RAM to `1,159.8 MB`.
- **Why `spotify-optimizer.exe` is compiled C# instead of PowerShell:** A persistent PowerShell background watcher with CIM/WMI assemblies consumed `89.1 MB` on its own, whereas the compiled `.NET` Win32 binary uses only `~14.6 MB` and zero WMI queries.
- **Why trimming runs on minimize transitions plus a 10-minute threshold cooldown:** Calling `EmptyWorkingSet` continuously every second causes audio/UI page faults, so `spotify-optimizer.exe` trims once when the Chromium window transitions to minimized or tray, then only re-trims heavy `renderer` processes (`>220 MB`) with a `10-minute` cooldown while minimized (leaving `main/browser` and audio utility processes untouched) and restores `Normal` priority immediately when reopened.
- **Working set vs private commit:** `EmptyWorkingSet` moves idle UI pages out of active physical RAM into standby/pagefile so other apps can use that physical memory immediately without interrupting Spotify playback.

---

## Included Files

- `install.ps1` / `install.bat` - Compiles `SpotifyOptimizer.cs` into `spotify-optimizer.exe` and installs the **Spotify Lite** shortcut into `%APPDATA%\Microsoft\Windows\Start Menu\Programs\`.
- `Spotify-Lite.bat` / `launch-spotify-lite.ps1` - Safely ensures `ui.hardware_acceleration=false` in `%APPDATA%\Spotify\prefs`, launches official Spotify with `--js-flags="--max-old-space-size=256"` (supports `-Restart` and `-Minimized`), and starts `spotify-optimizer.exe` if not already running.
- `SpotifyOptimizer.cs` - Lightweight native C# watcher that monitors Spotify's `Chrome_WidgetWin_1` / `Chrome_WidgetWin_0` window every 3 seconds, trims working set and lowers heavy child priority on minimize, performs threshold-guarded (`>220 MB`, 10-minute cooldown) renderer-only periodic trims while minimized, restores `Normal` priority on unminimize, supports `--trim-now` for one-shot trimming, and exits 30 seconds after Spotify closes.
- `spotify-health.ps1` - Prints per-process RAM breakdown, `NPSMSvc_*` service RAM/CPU, and `%LOCALAPPDATA%\Spotify\Storage` cache size; supports `-Reset` and `-AutoResetThresholdMB <MB>` to clear Browser/GPU caches and relaunch cleanly.
- `uninstall.ps1` - Stops `spotify-optimizer.exe`, removes Start Menu and Desktop shortcuts, deletes compiled binaries, and restores the hardware acceleration preference.

---

## Privacy and Safety

- No compiled `.exe` binaries are committed to this repository; `install.bat` compiles `SpotifyOptimizer.cs` directly from readable source on your machine using built-in Windows `csc.exe`.
- All file paths are resolved dynamically via `%APPDATA%`, `%LOCALAPPDATA%`, and script-relative directories.

---

## Uninstall

Run `uninstall.ps1` to remove all shortcuts, compiled files, and preference changes:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

---

## License

MIT License - see [LICENSE](LICENSE).
