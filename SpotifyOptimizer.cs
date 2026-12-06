using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace SpotifyLiteOptimizer
{
    internal static class Program
    {
        private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

        [StructLayout(LayoutKind.Sequential)]
        private struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool IsIconic(IntPtr hWnd);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool IsWindowVisible(IntPtr hWnd);

        [DllImport("psapi.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool EmptyWorkingSet(IntPtr hProcess);

        private const long HeavyChildThresholdBytes = 120L * 1024L * 1024L;
        private const long PeriodicRendererThresholdBytes = 220L * 1024L * 1024L;
        private static readonly TimeSpan PeriodicTrimCooldown = TimeSpan.FromMinutes(10);

        private static bool HasVisibleSpotifyWindow(Process[] spotifyProcs)
        {
            var pids = new HashSet<uint>();
            foreach (Process p in spotifyProcs)
            {
                pids.Add((uint)p.Id);
            }

            bool foundVisible = false;
            var sb = new StringBuilder(128);
            EnumWindows((hWnd, lParam) =>
            {
                uint pid;
                GetWindowThreadProcessId(hWnd, out pid);
                if (!pids.Contains(pid))
                {
                    return true;
                }

                if (!IsWindowVisible(hWnd) || IsIconic(hWnd))
                {
                    return true;
                }

                sb.Clear();
                if (GetClassName(hWnd, sb, sb.Capacity) <= 0)
                {
                    return true;
                }
                string cls = sb.ToString();
                if (cls != "Chrome_WidgetWin_1" && cls != "Chrome_WidgetWin_0")
                {
                    return true;
                }

                RECT rect;
                if (GetWindowRect(hWnd, out rect))
                {
                    int width = rect.Right - rect.Left;
                    int height = rect.Bottom - rect.Top;
                    if (width >= 300 && height >= 200)
                    {
                        foundVisible = true;
                        return false;
                    }
                }
                return true;
            }, IntPtr.Zero);

            return foundVisible;
        }

        private static void TrimSpotifyProcesses(Process[] spotifyProcs)
        {
            foreach (Process sp in spotifyProcs)
            {
                try
                {
                    if (sp.MainWindowHandle == IntPtr.Zero && sp.WorkingSet64 > HeavyChildThresholdBytes)
                    {
                        sp.PriorityClass = ProcessPriorityClass.BelowNormal;
                    }
                    EmptyWorkingSet(sp.Handle);
                }
                catch
                {
                    // Ignore access or transient exit errors
                }
            }
        }

        private static bool TrimHeavyRenderersOnly(Process[] spotifyProcs)
        {
            bool trimmedAny = false;
            foreach (Process sp in spotifyProcs)
            {
                try
                {
                    if (sp.MainWindowHandle == IntPtr.Zero && sp.WorkingSet64 > PeriodicRendererThresholdBytes)
                    {
                        sp.PriorityClass = ProcessPriorityClass.BelowNormal;
                        EmptyWorkingSet(sp.Handle);
                        trimmedAny = true;
                    }
                }
                catch
                {
                    // Ignore access or transient exit errors
                }
            }
            return trimmedAny;
        }

        [STAThread]
        private static void Main(string[] args)
        {
            if (args != null && args.Length > 0 && string.Equals(args[0], "--trim-now", StringComparison.OrdinalIgnoreCase))
            {
                Process[] procs = Process.GetProcessesByName("Spotify");
                if (procs != null)
                {
                    TrimSpotifyProcesses(procs);
                    foreach (Process sp in procs)
                    {
                        sp.Dispose();
                    }
                }
                return;
            }

            bool createdNew;
            using (var mutex = new Mutex(true, @"Global\SpotifyLiteMinimizeOptimizer", out createdNew))
            {
                if (!createdNew)
                {
                    return;
                }

                try
                {
                    EmptyWorkingSet(Process.GetCurrentProcess().Handle);
                }
                catch
                {
                    // Ignore self-trim errors
                }

                int missingCount = 0;
                bool? wasVisible = null;
                DateTime lastTrimUtc = DateTime.MinValue;

                while (true)
                {
                    Process[] spotifyProcs = Process.GetProcessesByName("Spotify");
                    if (spotifyProcs == null || spotifyProcs.Length == 0)
                    {
                        missingCount++;
                        if (missingCount >= 10)
                        {
                            break;
                        }
                        Thread.Sleep(3000);
                        continue;
                    }

                    missingCount = 0;
                    bool isVisible = HasVisibleSpotifyWindow(spotifyProcs);

                    if (!wasVisible.HasValue)
                    {
                        wasVisible = isVisible;
                    }
                    else if (wasVisible.Value && !isVisible)
                    {
                        TrimSpotifyProcesses(spotifyProcs);
                        lastTrimUtc = DateTime.UtcNow;
                        wasVisible = false;
                    }
                    else if (!wasVisible.Value && !isVisible && (DateTime.UtcNow - lastTrimUtc) >= PeriodicTrimCooldown)
                    {
                        if (TrimHeavyRenderersOnly(spotifyProcs))
                        {
                            lastTrimUtc = DateTime.UtcNow;
                        }
                    }
                    else if (!wasVisible.Value && isVisible)
                    {
                        foreach (Process sp in spotifyProcs)
                        {
                            try
                            {
                                if (sp.PriorityClass != ProcessPriorityClass.Normal)
                                {
                                    sp.PriorityClass = ProcessPriorityClass.Normal;
                                }
                            }
                            catch
                            {
                                // Ignore access or transient exit errors
                            }
                        }
                        wasVisible = true;
                    }

                    foreach (Process sp in spotifyProcs)
                    {
                        sp.Dispose();
                    }

                    Thread.Sleep(3000);
                }
            }
        }
    }
}
