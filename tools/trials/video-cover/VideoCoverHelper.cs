// Trial only: a helper that floats the picture-in-picture video over the cover of
// a running Media skin. Built and started by Start-Helper.ps1 with the inbox
// csc.exe (C# 5). It only looks at the skin's window: nothing is sent to
// Rainmeter and no setting changes. Clicks pass through it. No titles are printed
// and no image is saved: it only compares hashes of the screen where it sits.
//
//   VideoCoverHelper <skin title end> <x> <y> <size> <radius> <seconds>
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

static class Native
{
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
    [StructLayout(LayoutKind.Sequential)] public struct SIZE { public int W, H; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct PROPS { public uint Flags; public RECT Dest; public RECT Source; public byte Opacity; public int Visible; public int ClientOnly; }
    [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct BLEND { public byte Op, Flags, Alpha, Format; }
    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("dwmapi")] public static extern int DwmRegisterThumbnail(IntPtr dest, IntPtr src, out IntPtr thumb);
    [DllImport("dwmapi")] public static extern int DwmUnregisterThumbnail(IntPtr thumb);
    [DllImport("dwmapi")] public static extern int DwmUpdateThumbnailProperties(IntPtr thumb, ref PROPS props);
    [DllImport("user32")] public static extern bool UpdateLayeredWindow(IntPtr h, IntPtr dstDc, ref POINT dst, ref SIZE size, IntPtr srcDc, ref POINT src, int key, ref BLEND blend, int flags);
    [DllImport("user32")] public static extern IntPtr GetDC(IntPtr h);
    [DllImport("user32")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
    [DllImport("gdi32")] public static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32")] public static extern IntPtr SelectObject(IntPtr dc, IntPtr obj);
    [DllImport("gdi32")] public static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32")] public static extern bool DeleteObject(IntPtr obj);
    [DllImport("user32")] public static extern bool SetProcessDpiAwarenessContext(IntPtr context);
    [DllImport("user32")] public static extern bool EnumWindows(EnumProc proc, IntPtr l);
    [DllImport("user32", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int max);
    [DllImport("user32", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int max);
    [DllImport("user32")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32")] public static extern bool IsWindow(IntPtr h);
    [DllImport("user32")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32")] public static extern IntPtr GetWindow(IntPtr h, uint cmd);
    [DllImport("user32")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int index);
    [DllImport("gdi32")] public static extern bool BitBlt(IntPtr dst, int x, int y, int w, int h, IntPtr src, int sx, int sy, int rop);
    [DllImport("user32")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
}

// Layered, click-through, never focused and not topmost: it keeps its place just
// above the skin in the window order.
class Overlay : Form
{
    public Overlay(int size)
    {
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        // Not ShowInTaskbar=false: WinForms would give the window a hidden owner,
        // which moves with it in the window order. TOOLWINDOW keeps it off the taskbar.
        AutoScaleMode = AutoScaleMode.None;
        Bounds = new Rectangle(-32000, -32000, size, size);
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams
    {
        get
        {
            CreateParams p = base.CreateParams;
            p.ExStyle |= 0x08000000 | 0x80 | 0x80000 | 0x20;   // NOACTIVATE, TOOLWINDOW, LAYERED, TRANSPARENT
            return p;
        }
    }
    // The cover's rounded square and white edge. The video is fitted inside it,
    // so a wide picture leaves the corners as drawn here.
    public void Paint0(Point at, int radius)
    {
        using (Bitmap bmp = new Bitmap(Width, Height, PixelFormat.Format32bppPArgb))
        {
            using (Graphics g = Graphics.FromImage(bmp))
            using (GraphicsPath path = new GraphicsPath())
            using (SolidBrush fill = new SolidBrush(Color.FromArgb(255, 16, 16, 18)))
            {
                g.SmoothingMode = SmoothingMode.AntiAlias;
                float d = radius * 2, e = Width - 1.5f;
                path.AddArc(0.5f, 0.5f, d, d, 180, 90);
                path.AddArc(e - d, 0.5f, d, d, 270, 90);
                path.AddArc(e - d, e - d, d, d, 0, 90);
                path.AddArc(0.5f, e - d, d, d, 90, 90);
                path.CloseFigure();
                g.FillPath(fill, path);
                g.DrawPath(Pens.White, path);
            }
            IntPtr screen = Native.GetDC(IntPtr.Zero), mem = Native.CreateCompatibleDC(screen);
            IntPtr h = bmp.GetHbitmap(Color.FromArgb(0)), old = Native.SelectObject(mem, h);
            Native.POINT to = new Native.POINT { X = at.X, Y = at.Y }, zero = new Native.POINT();
            Native.SIZE size = new Native.SIZE { W = Width, H = Height };
            Native.BLEND blend = new Native.BLEND { Alpha = 255, Format = 1 };
            Native.UpdateLayeredWindow(Handle, screen, ref to, ref size, mem, ref zero, 0, ref blend, 2);
            Native.SelectObject(mem, old); Native.DeleteObject(h); Native.DeleteDC(mem); Native.ReleaseDC(IntPtr.Zero, screen);
        }
    }
}

static class Program
{
    static IntPtr Find(Predicate<IntPtr> match)
    {
        IntPtr found = IntPtr.Zero;
        Native.EnumWindows(delegate(IntPtr h, IntPtr l)
        {
            if (!Native.IsWindowVisible(h) || !match(h)) return true;
            found = h; return false;
        }, IntPtr.Zero);
        return found;
    }
    // A hash of the screen where the helper sits, compared in memory only.
    static long Look(Point at, int size)
    {
        using (Bitmap bmp = new Bitmap(size, size, PixelFormat.Format32bppRgb))
        {
            using (Graphics g = Graphics.FromImage(bmp))
            {
                IntPtr screen = Native.GetDC(IntPtr.Zero), dc = g.GetHdc();
                Native.BitBlt(dc, 0, 0, size, size, screen, at.X, at.Y, 0x00CC0020 | 0x40000000);
                g.ReleaseHdc(dc); Native.ReleaseDC(IntPtr.Zero, screen);
            }
            long hash = 17;
            for (int y = 4; y < size; y += 8) for (int x = 4; x < size; x += 8) hash = hash * 31 + bmp.GetPixel(x, y).ToArgb();
            return hash;
        }
    }

    // Is `top` anywhere above `bottom` in the window order?
    static bool Above(IntPtr top, IntPtr bottom)
    {
        for (IntPtr h = Native.GetWindow(top, 2); h != IntPtr.Zero; h = Native.GetWindow(h, 2)) if (h == bottom) return true;
        return false;
    }

    static string Describe(IntPtr h)
    {
        if (h == IntPtr.Zero) return "nothing";
        uint pid; Native.GetWindowThreadProcessId(h, out pid);
        string n; try { n = Process.GetProcessById((int)pid).ProcessName; } catch (ArgumentException) { n = "?"; }
        return n + " " + Class(h) + (Native.IsWindowVisible(h) ? "" : " (invisible)");
    }

    static string Title(IntPtr h) { StringBuilder s = new StringBuilder(1024); Native.GetWindowText(h, s, s.Capacity); return s.ToString(); }
    static string Class(IntPtr h) { StringBuilder s = new StringBuilder(128); Native.GetClassName(h, s, s.Capacity); return s.ToString(); }

    static bool IsPip(IntPtr h)
    {
        if (!Title(h).Replace('-', ' ').Equals("picture in picture", StringComparison.OrdinalIgnoreCase)) return false;
        uint pid; Native.GetWindowThreadProcessId(h, out pid);
        try
        {
            string n = Process.GetProcessById((int)pid).ProcessName.ToLowerInvariant();
            return n == "chrome" || n == "msedge" || n == "brave" || n == "firefox";
        }
        catch (ArgumentException) { return false; }
    }

    [STAThread]
    static int Main(string[] args)
    {
        if (args.Length != 6) { Console.WriteLine("usage: VideoCoverHelper <skin title end> <x> <y> <size> <radius> <seconds>"); return 2; }
        Native.SetProcessDpiAwarenessContext(new IntPtr(-4));
        string end = args[0];
        int x = int.Parse(args[1]), y = int.Parse(args[2]), size = int.Parse(args[3]), radius = int.Parse(args[4]), seconds = int.Parse(args[5]);
        Predicate<IntPtr> isSkin = h => Class(h) == "RainmeterMeterWindow" && Title(h).EndsWith(end, StringComparison.OrdinalIgnoreCase);
        IntPtr skin = Find(isSkin), pip = IntPtr.Zero, thumb = IntPtr.Zero;
        if (skin == IntPtr.Zero) { Console.WriteLine("No such skin window."); return 1; }

        using (Overlay overlay = new Overlay(size))
        using (Timer timer = new Timer())
        {
            Point at = Point.Empty;
            Size source = Size.Empty;
            bool shown = false;
            int ticks = 0, shows = 0, hides = 0, moves = 0, reorders = 0, behind = 0, failed = 0, looks = 0, changed = 0;
            long seen = 0;
            Dictionary<string, int> between = new Dictionary<string, int>();
            Stopwatch clock = Stopwatch.StartNew();

            Action drop = delegate
            {
                if (thumb != IntPtr.Zero) Native.DwmUnregisterThumbnail(thumb);
                thumb = IntPtr.Zero; source = Size.Empty;
                if (shown) { overlay.Hide(); shown = false; hides++; Console.WriteLine("{0,6:0.0}s hidden", clock.Elapsed.TotalSeconds); }
            };

            timer.Interval = 100;
            timer.Tick += delegate
            {
                if (clock.Elapsed.TotalSeconds >= seconds || !Native.IsWindow(skin)) { drop(); Application.ExitThread(); return; }
                // Look for the little window once a second; the rest is a few cheap calls.
                if (pip != IntPtr.Zero && !(Native.IsWindow(pip) && Native.IsWindowVisible(pip))) { drop(); pip = IntPtr.Zero; }
                if (pip == IntPtr.Zero && ticks % 10 == 0) pip = Find(IsPip);
                ticks++;
                if (pip == IntPtr.Zero || !Native.IsWindowVisible(skin)) { drop(); return; }

                Native.RECT s; Native.GetWindowRect(skin, out s);
                Point want = new Point(s.L + x, s.T + y);
                if (!shown)
                {
                    overlay.Show(); at = want; overlay.Paint0(at, radius);
                    if (Native.DwmRegisterThumbnail(overlay.Handle, pip, out thumb) != 0) { Console.WriteLine("register failed"); Application.ExitThread(); return; }
                    shown = true; shows++;
                    Console.WriteLine("{0,6:0.0}s shown", clock.Elapsed.TotalSeconds);
                }
                else if (want != at) { at = want; overlay.Paint0(at, radius); moves++; }

                Native.RECT c; Native.GetClientRect(pip, out c);
                if (c.R > 0 && c.B > 0 && source != new Size(c.R, c.B))
                {
                    source = new Size(c.R, c.B);
                    int w = size - 2, h = (int)Math.Round(w * (double)c.B / c.R);
                    if (h > size - 2) { h = size - 2; w = (int)Math.Round(h * (double)c.R / c.B); }
                    Native.PROPS p = new Native.PROPS
                    {
                        Flags = 0x1 | 0x2 | 0x4 | 0x8 | 0x10,
                        Dest = new Native.RECT { L = (size - w) / 2, T = (size - h) / 2, R = (size + w) / 2, B = (size + h) / 2 },
                        Source = new Native.RECT { L = 0, T = 0, R = c.R, B = c.B },
                        Opacity = 255, Visible = 1, ClientOnly = 1
                    };
                    Native.DwmUpdateThumbnailProperties(thumb, ref p);
                }

                if (ticks % 5 == 0)
                {
                    long now = Look(at, size);
                    if (seen != 0) { looks++; if (now != seen) changed++; }
                    seen = now;
                }

                // Stay just above the skin. The window over the skin may be a
                // topmost one; going after it would make this one topmost too.
                IntPtr above = Native.GetWindow(skin, 3);
                if (above != overlay.Handle)
                {
                    if (!Above(overlay.Handle, skin)) behind++;
                    string what = Describe(above);
                    between[what] = (between.ContainsKey(what) ? between[what] : 0) + 1;
                    bool aboveTop = above != IntPtr.Zero && (Native.GetWindowLongPtr(above, -20).ToInt64() & 8) != 0;
                    bool skinTop = (Native.GetWindowLongPtr(skin, -20).ToInt64() & 8) != 0;
                    IntPtr after = above == IntPtr.Zero || (aboveTop && !skinTop) ? IntPtr.Zero : above;
                    // An overlay already first among the ordinary windows needs no move.
                    if (!(after == IntPtr.Zero && Native.GetWindow(overlay.Handle, 2) == skin))
                    {
                        Native.SetWindowPos(overlay.Handle, after, 0, 0, 0, 0, 0x213);   // NOSIZE, NOMOVE, NOACTIVATE, NOOWNERZORDER
                        reorders++;
                        if (Native.GetWindow(skin, 3) != overlay.Handle) failed++;
                    }
                }
            };

            Process me = Process.GetCurrentProcess();
            timer.Start();
            Application.Run();
            me.Refresh();
            Console.WriteLine("ran {0:0}s: shown {1}, hidden {2}, followed moves {3}, reordered {4}; helper used {5:0.00}% of one core, {6:0} MB",
                clock.Elapsed.TotalSeconds, shows, hides, moves, reorders,
                me.TotalProcessorTime.TotalMilliseconds / (clock.Elapsed.TotalMilliseconds / 100), me.WorkingSet64 / 1048576.0);
            Console.WriteLine("behind the skin at {0} of {1} ticks; {2} moves did not land directly above it", behind, ticks, failed);
            Console.WriteLine("picture on screen changed {0}/{1} looks", changed, looks);
            foreach (KeyValuePair<string, int> b in between) Console.WriteLine("  directly above the skin instead, {0}x: {1}", b.Value, b.Key);
        }
        return 0;
    }
}
