// Trial only: can a square "cover" window show another window live through a DWM
// thumbnail? Built by Run-Trial.ps1 with the csc.exe that ships with Windows
// (C# 5). Opens windows on screen. Saves no images and prints no window titles:
// it compares hashes of the pixels inside its own cover window.
//
//   synthetic           our own animated window as the source
//   browser | pip       a YouTube browser window / the picture-in-picture window
//   cover               the covered case again, longer, plus load
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

static class Native
{
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; public RECT(int l, int t, int r, int b) { L = l; T = t; R = r; B = b; } public int W { get { return R - L; } } public int H { get { return B - T; } } }
    [StructLayout(LayoutKind.Sequential)] public struct SIZE { public int W, H; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    // dwmapi.h packs its structures to 1 byte.
    [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct PROPS { public uint Flags; public RECT Dest; public RECT Source; public byte Opacity; public int Visible; public int ClientOnly; }
    [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct BLEND { public byte Op, Flags, Alpha, Format; }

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
    [DllImport("gdi32")] public static extern bool BitBlt(IntPtr dst, int x, int y, int w, int h, IntPtr src, int sx, int sy, int rop);
    [DllImport("user32")] public static extern bool SetProcessDpiAwarenessContext(IntPtr context);
    [DllImport("user32")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32")] public static extern bool IsZoomed(IntPtr h);
    [DllImport("user32")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32")] public static extern bool EnumWindows(EnumProc proc, IntPtr l);
    [DllImport("user32", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int max);
    [DllImport("user32")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
}

// A borderless, always-on-top window that never takes focus.
class Panel0 : Form
{
    readonly bool layered, occluder;
    // occluder: a window Chrome counts as covering it. Its occlusion tracker
    // skips tool windows, so such a lid must not be one.
    public Panel0(Rectangle bounds, bool layered, bool occluder = false)
    {
        this.layered = layered;
        this.occluder = occluder;
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        ShowInTaskbar = false;
        AutoScaleMode = AutoScaleMode.None;
        Bounds = bounds;
        BackColor = Color.FromArgb(24, 24, 28);
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams
    {
        get
        {
            CreateParams p = base.CreateParams;
            p.ExStyle |= 0x08000000 | 0x8;             // NOACTIVATE, TOPMOST
            if (!occluder) p.ExStyle |= 0x80;          // TOOLWINDOW
            if (layered) p.ExStyle |= 0x80000;         // LAYERED, as Rainmeter skins are
            return p;
        }
    }
    // Paints the way Rainmeter does: UpdateLayeredWindow with per-pixel alpha.
    public void PaintLayered(int alpha)
    {
        using (Bitmap bmp = new Bitmap(Width, Height, PixelFormat.Format32bppPArgb))
        {
            using (Graphics g = Graphics.FromImage(bmp)) g.Clear(Color.FromArgb(alpha, 24, 24, 28));
            IntPtr screen = Native.GetDC(IntPtr.Zero), mem = Native.CreateCompatibleDC(screen);
            IntPtr h = bmp.GetHbitmap(Color.FromArgb(0)), old = Native.SelectObject(mem, h);
            Native.POINT at = new Native.POINT { X = Left, Y = Top }, zero = new Native.POINT();
            Native.SIZE size = new Native.SIZE { W = Width, H = Height };
            Native.BLEND blend = new Native.BLEND { Alpha = 255, Format = 1 };
            if (!Native.UpdateLayeredWindow(Handle, screen, ref at, ref size, mem, ref zero, 0, ref blend, 2))
                Console.WriteLine("UpdateLayeredWindow failed");
            Native.SelectObject(mem, old); Native.DeleteObject(h); Native.DeleteDC(mem); Native.ReleaseDC(IntPtr.Zero, screen);
        }
    }
}

// The synthetic source: a 16:9 picture whose colour and bar move ten times a second.
class Source : Form
{
    int frame;
    readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
    public Source(Point at)
    {
        Text = "Parallax video-cover trial source";
        StartPosition = FormStartPosition.Manual;
        Location = at;
        ClientSize = new Size(640, 360);
        DoubleBuffered = true;
        timer.Interval = 100;
        timer.Tick += delegate { frame++; Invalidate(); };
        timer.Start();
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.Clear(Color.FromArgb(40, (frame * 9) % 256, 200));
        int w = ClientSize.Width, h = ClientSize.Height;
        e.Graphics.FillRectangle(Brushes.White, (frame * 17) % w, 0, w / 12, h);
        e.Graphics.FillRectangle(Brushes.Orange, 0, 0, w / 8, h);       // edge markers show cropping
        e.Graphics.FillRectangle(Brushes.Lime, w - w / 8, 0, w / 8, h);
    }
}

class Thumb : IDisposable
{
    IntPtr id;
    public readonly int Error;
    readonly IntPtr source;
    Size last;
    public Thumb(IntPtr dest, IntPtr src) { source = src; Error = Native.DwmRegisterThumbnail(dest, src, out id); }
    // The client area, which Source below is measured in. DwmQueryThumbnailSourceSize
    // reports the whole window until ClientOnly is set. A minimized window has
    // no client area, so the size from before is kept.
    public Size SourceSize()
    {
        Native.RECT r;
        if (!Native.IsIconic(source) && Native.GetClientRect(source, out r) && r.W > 0) last = new Size(r.W, r.H);
        return last;
    }
    // crop: the video's rectangle as fractions of the source. fill=true crops it
    // to a square (what PreserveAspectRatio=2 does); false letterboxes it.
    public int Show(int side, RectangleF crop, bool fill)
    {
        Size s = SourceSize();
        float x = crop.X * s.Width, y = crop.Y * s.Height, w = crop.Width * s.Width, h = crop.Height * s.Height;
        Native.RECT dest = new Native.RECT(0, 0, side, side);
        if (w > 0 && h > 0)
        {
            if (fill) { float e = Math.Min(w, h); x += (w - e) / 2; y += (h - e) / 2; w = h = e; }
            else
            {
                int dw = side, dh = (int)Math.Round(side * h / w);
                if (dh > side) { dh = side; dw = (int)Math.Round(side * w / h); }
                dest = new Native.RECT((side - dw) / 2, (side - dh) / 2, (side + dw) / 2, (side + dh) / 2);
            }
        }
        Native.PROPS p = new Native.PROPS
        {
            Flags = 0x1 | 0x2 | 0x4 | 0x8 | 0x10, Dest = dest,
            Source = new Native.RECT((int)x, (int)y, (int)(x + w), (int)(y + h)),
            Opacity = 255, Visible = 1, ClientOnly = 1
        };
        return Native.DwmUpdateThumbnailProperties(id, ref p);
    }
    public void Dispose() { if (id != IntPtr.Zero) Native.DwmUnregisterThumbnail(id); id = IntPtr.Zero; }
}

static class Program
{
    const int Side = 300;

    static void Pump(int ms)
    {
        Stopwatch w = Stopwatch.StartNew();
        while (w.ElapsedMilliseconds < ms) { Application.DoEvents(); Thread.Sleep(10); }
    }

    // Pixels of one point-grid inside our own cover window, straight off the screen.
    static int[] Sample(Form f)
    {
        using (Bitmap bmp = new Bitmap(Side, Side, PixelFormat.Format32bppRgb))
        {
            using (Graphics g = Graphics.FromImage(bmp))
            {
                IntPtr screen = Native.GetDC(IntPtr.Zero), dc = g.GetHdc();
                Native.BitBlt(dc, 0, 0, Side, Side, screen, f.Left, f.Top, 0x00CC0020 | 0x40000000);
                g.ReleaseHdc(dc); Native.ReleaseDC(IntPtr.Zero, screen);
            }
            List<int> px = new List<int>();
            for (int y = 5; y < Side; y += 10) for (int x = 5; x < Side; x += 10) px.Add(bmp.GetPixel(x, y).ToArgb() & 0xFFFFFF);
            return px.ToArray();
        }
    }

    // Over `ms`: how many of the looks differed from the one before, and whether
    // anything but the window's own background was ever there.
    static string Watch(Form f, int ms)
    {
        int[] last = Sample(f);
        int looks = 0, changed = 0, content = 0;
        Stopwatch w = Stopwatch.StartNew();
        while (w.ElapsedMilliseconds < ms)
        {
            Pump(250);
            int[] now = Sample(f);
            looks++;
            if (!now.SequenceEqual(last)) changed++;
            content = Math.Max(content, now.Count(p => p != 0x18181C && p != 0));
            last = now;
        }
        return string.Format("picture={0,-3} changed {1}/{2} looks", content > 20 ? "yes" : "NO", changed, looks);
    }

    // Rough load: this process and dwm.exe CPU, and dwm's busiest GPU engines.
    static string Load(int seconds)
    {
        PerformanceCounter dwm = new PerformanceCounter("Process", "% Processor Time", "dwm", true);
        List<PerformanceCounter> gpu = new List<PerformanceCounter>();
        try
        {
            string pid = "pid_" + Process.GetProcessesByName("dwm")[0].Id + "_";
            PerformanceCounterCategory cat = new PerformanceCounterCategory("GPU Engine");
            foreach (string name in cat.GetInstanceNames().Where(n => n.StartsWith(pid)))
                gpu.Add(new PerformanceCounter("GPU Engine", "Utilization Percentage", name, true));
        }
        catch (Exception e) { Console.WriteLine("  (GPU counters unavailable: " + e.GetType().Name + ")"); }
        try { dwm.NextValue(); foreach (PerformanceCounter c in gpu) c.NextValue(); }
        catch (Exception e) { return "counters unavailable: " + e.GetType().Name; }
        TimeSpan before = Process.GetCurrentProcess().TotalProcessorTime;
        Pump(seconds * 1000);
        TimeSpan used = Process.GetCurrentProcess().TotalProcessorTime - before;
        float d = dwm.NextValue(), g = 0;
        foreach (PerformanceCounter c in gpu) { try { g += c.NextValue(); } catch (InvalidOperationException) { } }
        return string.Format("trial {0:0.0}% of one core, dwm {1:0.0}% of one core, dwm GPU {2:0.0}%",
            used.TotalMilliseconds / (seconds * 10.0), d, g);
    }

    static void Synthetic()
    {
        Rectangle area = Screen.PrimaryScreen.WorkingArea;
        using (Source src = new Source(new Point(area.Left + 40, area.Top + 40)))
        using (Panel0 layered = new Panel0(new Rectangle(area.Left + 720, area.Top + 40, Side, Side), true))
        using (Panel0 plain = new Panel0(new Rectangle(area.Left + 720, area.Top + 360, Side, Side), false))
        {
            src.Show(); layered.Show(); layered.PaintLayered(255); plain.Show();
            Pump(1000);
            Console.WriteLine("source alone:      " + Load(8));
            RectangleF all = new RectangleF(0, 0, 1, 1);
            using (Thumb a = new Thumb(layered.Handle, src.Handle))
            using (Thumb b = new Thumb(plain.Handle, src.Handle))
            {
                Console.WriteLine("register: layered 0x{0:X8}, plain 0x{1:X8}, source {2}", a.Error, b.Error, a.SourceSize());
                a.Show(Side, all, true); b.Show(Side, all, false);
                Pump(500);
                Console.WriteLine("with two covers:   " + Load(8));
                Console.WriteLine("opaque layered, fill:   " + Watch(layered, 2000));
                Console.WriteLine("plain, letterbox:       " + Watch(plain, 2000));
                layered.PaintLayered(0); Pump(300);
                Console.WriteLine("layered alpha 0:        " + Watch(layered, 2000));
                layered.PaintLayered(255);
                // A Rainmeter skin repaints many times a second; the thumbnail must survive it.
                for (int i = 0; i < 20; i++) { layered.PaintLayered(255); Pump(50); }
                Console.WriteLine("after 20 repaints:      " + Watch(layered, 2000));
                using (Panel0 lid = new Panel0(Rectangle.Inflate(src.Bounds, 20, 20), false))
                {
                    lid.BackColor = Color.DimGray; lid.Show(); Pump(1000);
                    Console.WriteLine("source covered:         " + Watch(layered, 2000));
                }
                src.Location = new Point(area.Right - 60, src.Top); Pump(700);
                Console.WriteLine("source mostly offscreen:" + Watch(layered, 2000));
                src.Location = new Point(area.Left + 40, area.Top + 40);
                src.ClientSize = new Size(400, 360); Pump(700);
                Console.WriteLine("source resized:         size {0} (was 640x360)", a.SourceSize());
                a.Show(Side, all, true);
                Console.WriteLine("  after re-apply:       " + Watch(layered, 2000));
                src.WindowState = FormWindowState.Minimized; Pump(1500);
                Console.WriteLine("source minimized:       " + Watch(layered, 3000));
                src.WindowState = FormWindowState.Normal; Pump(1000);
                Console.WriteLine("source restored:        " + Watch(layered, 2000));
            }
        }
    }

    static IntPtr Find(bool pip)
    {
        string[] browsers = { "chrome", "msedge", "firefox", "brave" };
        IntPtr found = IntPtr.Zero;
        Native.EnumWindows(delegate(IntPtr h, IntPtr l)
        {
            if (!Native.IsWindowVisible(h)) return true;
            uint pid; Native.GetWindowThreadProcessId(h, out pid);
            string process;
            try { process = Process.GetProcessById((int)pid).ProcessName.ToLowerInvariant(); } catch (ArgumentException) { return true; }
            if (!browsers.Contains(process)) return true;
            StringBuilder s = new StringBuilder(512); Native.GetWindowText(h, s, s.Capacity);
            string title = s.ToString();
            bool isPip = title.Replace('-', ' ').Equals("picture in picture", StringComparison.OrdinalIgnoreCase);
            if (pip ? isPip : title.Contains("YouTube")) { found = h; Console.WriteLine("source: a {0} window", process); return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    // The user opens picture-in-picture first. Shows that small window whole in
    // the square and puts it, and the browser behind it, through the cases that
    // matter: the browser minimized, the little window covered or pushed aside.
    static void Pip()
    {
        IntPtr src = Find(true), main = Find(false);
        if (src == IntPtr.Zero) { Console.WriteLine("No picture-in-picture window found."); return; }
        Rectangle home = WindowBounds(src);
        Screen on = Screen.FromHandle(src);
        Screen show = Screen.AllScreens.FirstOrDefault(s => s.DeviceName != on.DeviceName) ?? on;
        Rectangle area = show.WorkingArea;
        RectangleF all = new RectangleF(0, 0, 1, 1);
        using (Panel0 cover = new Panel0(new Rectangle(area.Right - Side - 24, area.Bottom - Side - 24, Side, Side), true))
        {
            cover.Show(); cover.PaintLayered(255); Pump(300);
            using (Thumb t = new Thumb(cover.Handle, src))
            {
                Console.WriteLine("register 0x{0:X8}, window {1}x{2}, source {3}", t.Error, home.Width, home.Height, t.SourceSize());
                t.Show(Side, all, false); Pump(500);
                Console.WriteLine("as it is:              " + Watch(cover, 6000));
                Console.WriteLine("load, 8 s:             " + Load(8));
                if (main == IntPtr.Zero) Console.WriteLine("browser minimized:     skipped, no window with a YouTube tab in front");
                else
                {
                    bool zoomed = Native.IsZoomed(main);
                    try { Native.ShowWindow(main, 7); Pump(3000); Console.WriteLine("browser minimized:     " + Watch(cover, 10000)); }
                    finally { Native.ShowWindow(main, 4); if (zoomed) Native.ShowWindow(main, 3); }
                    Pump(1500);
                }
                using (Panel0 lid = new Panel0(home, false, true))
                {
                    lid.Show(); Native.SetWindowPos(cover.Handle, new IntPtr(-1), 0, 0, 0, 0, 0x13);
                    Pump(2000);
                    Console.WriteLine("little window covered: " + Watch(cover, 10000));
                }
                try
                {
                    // All but a 4 px sliver beyond the right edge of every screen.
                    int edge = Screen.AllScreens.Max(s => s.Bounds.Right);
                    Native.SetWindowPos(src, IntPtr.Zero, edge - 4, home.Top, 0, 0, 0x15);
                    Pump(2000);
                    Console.WriteLine("pushed off screen:     {0} (window now at x={1})", Watch(cover, 8000), WindowBounds(src).X);
                    Native.SetWindowPos(src, IntPtr.Zero, home.Left, home.Top, home.Width * 3 / 2, home.Height * 3 / 2, 0x14);
                    Pump(2000);
                    t.Show(Side, all, false);
                    Console.WriteLine("resized:               source {0}; {1}", t.SourceSize(), Watch(cover, 4000));
                }
                finally { Native.SetWindowPos(src, IntPtr.Zero, home.Left, home.Top, home.Width, home.Height, 0x14); }
                Pump(500); t.Show(Side, all, false);
                Console.WriteLine("The cover stays 30 s more: look at it, and switch tabs if you like.");
                Console.WriteLine("last 30 s:             " + Watch(cover, 30000));
            }
        }
    }

    // The user starts a video first. The script covers, resizes and minimizes
    // that one window, then puts it back.
    static void Browser(RectangleF crop)
    {
        IntPtr src = Find(false);
        if (src == IntPtr.Zero) { Console.WriteLine("No browser window with a YouTube tab in front found."); return; }
        Native.RECT home; Native.GetWindowRect(src, out home);
        bool zoomed = Native.IsZoomed(src);
        // Prefer a screen the source is not on.
        Screen on = Screen.FromHandle(src);
        Screen show = Screen.AllScreens.FirstOrDefault(s => s.DeviceName != on.DeviceName) ?? on;
        Rectangle area = show.WorkingArea;
        using (Panel0 cover = new Panel0(new Rectangle(area.Right - Side - 24, area.Bottom - Side - 24, Side, Side), true))
        {
            cover.Show(); cover.PaintLayered(255); Pump(300);
            using (Thumb t = new Thumb(cover.Handle, src))
            {
                Console.WriteLine("register 0x{0:X8}, source {1}", t.Error, t.SourceSize());
                t.Show(Side, crop, true); Pump(500);
                Console.WriteLine("as it is:        " + Watch(cover, 6000));
                Console.WriteLine("load, 8 s:       " + Load(8));
                using (Panel0 lid = new Panel0(Rectangle.FromLTRB(home.L, home.T, home.R, home.B), false, true))
                {
                    lid.BackColor = Color.DimGray; lid.Show();
                    Native.SetWindowPos(cover.Handle, new IntPtr(-1), 0, 0, 0, 0, 0x13);
                    Pump(3000);
                    Console.WriteLine("browser covered: " + Watch(cover, 8000));
                }
                Pump(1500);
                Console.WriteLine("uncovered:       " + Watch(cover, 4000));
                try
                {
                    if (zoomed) Native.ShowWindow(src, 4);
                    Native.SetWindowPos(src, IntPtr.Zero, home.L, home.T, home.W * 2 / 3, home.H * 2 / 3, 0x14);
                    Pump(2000);
                    Console.WriteLine("browser resized: source now {0}; same crop fractions applied", t.SourceSize());
                    t.Show(Side, crop, true);
                    Console.WriteLine("                 " + Watch(cover, 4000));
                    Native.ShowWindow(src, 7); Pump(3000);   // minimize without activating
                    Console.WriteLine("minimized:       " + Watch(cover, 8000));
                }
                finally
                {
                    Native.ShowWindow(src, 4);
                    Native.SetWindowPos(src, IntPtr.Zero, home.L, home.T, home.W, home.H, 0x14);
                    if (zoomed) Native.ShowWindow(src, 3);
                }
                Pump(2000);
                Console.WriteLine("restored:        " + Watch(cover, 4000));
                Console.WriteLine("The cover stays 20 s more: look at it, or switch tabs and watch it.");
                t.Show(Side, crop, true);
                Console.WriteLine("last 20 s:       " + Watch(cover, 20000));
            }
        }
    }

    static Rectangle WindowBounds(IntPtr h)
    {
        Native.RECT r; Native.GetWindowRect(h, out r);
        return Rectangle.FromLTRB(r.L, r.T, r.R, r.B);
    }

    // A harder second look at the covered case: the lid takes the browser's
    // whole screen and window and stays 30 s. Load is read without and with the thumbnail.
    static void Cover()
    {
        IntPtr src = Find(false);
        if (src == IntPtr.Zero) { Console.WriteLine("No browser window with a YouTube tab in front found."); return; }
        Screen on = Screen.FromHandle(src);
        Screen show = Screen.AllScreens.FirstOrDefault(s => s.DeviceName != on.DeviceName) ?? on;
        Rectangle area = show.WorkingArea;
        Console.WriteLine("load without thumbnail: " + Load(8));
        using (Panel0 cover = new Panel0(new Rectangle(area.Right - Side - 24, area.Bottom - Side - 24, Side, Side), true))
        {
            cover.Show(); cover.PaintLayered(255);
            using (Thumb t = new Thumb(cover.Handle, src))
            {
                t.Show(Side, new RectangleF(0, 0, 1, 1), true); Pump(500);
                Console.WriteLine("load with thumbnail:    " + Load(8));
                using (Panel0 lid = new Panel0(Rectangle.Union(on.Bounds, WindowBounds(src)), false, true))
                {
                    lid.BackColor = Color.DimGray; lid.Show();
                    Native.SetWindowPos(cover.Handle, new IntPtr(-1), 0, 0, 0, 0, 0x13);
                    Pump(1000);
                    Native.RECT b, l; Native.GetWindowRect(src, out b); Native.GetWindowRect(lid.Handle, out l);
                    Console.WriteLine("browser {0},{1},{2},{3}  lid {4},{5},{6},{7}", b.L, b.T, b.R, b.B, l.L, l.T, l.R, l.B);
                    for (int i = 1; i <= 3; i++) Console.WriteLine("covered, {0,2} s:         {1}", i * 10, Watch(cover, 10000));
                }
            }
        }
    }

    [STAThread]
    static int Main(string[] args)
    {
        Native.SetProcessDpiAwarenessContext(new IntPtr(-4));
        string mode = args.Length > 0 ? args[0] : "";
        RectangleF crop = new RectangleF(0, 0, 1, 1);
        if (args.Length > 1)
        {
            float[] c = args[1].Split(',').Select(v => float.Parse(v, System.Globalization.CultureInfo.InvariantCulture)).ToArray();
            crop = new RectangleF(c[0], c[1], c[2], c[3]);
        }
        if (mode == "synthetic") Synthetic();
        else if (mode == "browser") Browser(crop);
        else if (mode == "pip") Pip();
        else if (mode == "cover") Cover();
        else { Console.WriteLine("usage: VideoCoverTrial synthetic | browser [x,y,w,h] | pip | cover"); return 2; }
        return 0;
    }
}
