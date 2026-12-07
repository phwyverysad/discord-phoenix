using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Discord Phoenix Setup")]
[assembly: AssemblyProduct("Discord Phoenix")]
[assembly: AssemblyCompany("phwyverysad")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

namespace DiscordPhoenixSetup
{
    internal static class Program
    {
        [STAThread]
        private static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new SetupForm());
        }
    }

    internal sealed class SetupForm : Form
    {
        private const string ReadmeUrl = "https://github.com/phwyverysad/discord-phoenix#requirements";
        private readonly Label _status;
        private readonly ProgressBar _bar;
        private readonly Button _req;
        private readonly Button _close;

        public SetupForm()
        {
            Text = "Discord Phoenix Setup";
            ClientSize = new Size(500, 258);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Color.FromArgb(255, 250, 252);
            Font = new Font("Segoe UI", 9F);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            Label title = new Label();
            title.Text = "Discord Phoenix - 12 Variants";
            title.Font = new Font("Segoe UI Semibold", 14F);
            title.ForeColor = Color.FromArgb(43, 28, 34);
            title.AutoSize = true;
            title.Location = new Point(24, 20);

            Label sub = new Label();
            sub.Text = "Everything is included - no download needed.";
            sub.ForeColor = Color.FromArgb(138, 107, 117);
            sub.AutoSize = true;
            sub.Location = new Point(26, 54);

            _status = new Label();
            _status.Text = "Checking your PC...";
            _status.ForeColor = Color.FromArgb(90, 64, 74);
            _status.AutoSize = false;
            _status.Size = new Size(448, 48);
            _status.Location = new Point(26, 86);

            _bar = new ProgressBar();
            _bar.Style = ProgressBarStyle.Marquee;
            _bar.MarqueeAnimationSpeed = 30;
            _bar.Size = new Size(448, 8);
            _bar.Location = new Point(26, 136);

            Label note = new Label();
            note.Text = "Windows 10/11 64-bit + PowerShell 5.1 + Microsoft Edge WebView2.";
            note.ForeColor = Color.FromArgb(160, 130, 140);
            note.AutoSize = false;
            note.Size = new Size(448, 34);
            note.Location = new Point(26, 152);

            _req = new Button();
            _req.Text = "Requirements";
            _req.Size = new Size(130, 32);
            _req.Location = new Point(232, 206);
            _req.FlatStyle = FlatStyle.Flat;
            _req.BackColor = Color.White;
            _req.ForeColor = Color.FromArgb(90, 64, 74);
            _req.Visible = false;
            _req.FlatAppearance.BorderColor = Color.FromArgb(242, 218, 223);
            _req.Click += delegate { OpenUrl(ReadmeUrl); };

            _close = new Button();
            _close.Text = "Close";
            _close.Size = new Size(110, 32);
            _close.Location = new Point(370, 206);
            _close.FlatStyle = FlatStyle.Flat;
            _close.BackColor = Color.FromArgb(217, 143, 161);
            _close.ForeColor = Color.White;
            _close.DialogResult = DialogResult.Cancel;
            _close.FlatAppearance.BorderSize = 0;

            Controls.AddRange(new Control[] { title, sub, _status, _bar, note, _req, _close });
            Shown += delegate
            {
                Thread t = new Thread(Run);
                t.IsBackground = true;
                t.Start();
            };
        }

        private void Ui(Action a)
        {
            if (IsDisposed) return;
            try { BeginInvoke(a); } catch { }
        }

        private void SetStatus(string s)
        {
            Ui(delegate { _status.Text = s; });
        }

        private void Fail(string s)
        {
            Ui(delegate
            {
                _bar.Style = ProgressBarStyle.Continuous;
                _bar.Value = 0;
                _status.Text = s;
                _req.Visible = true;
            });
        }

        private static void OpenUrl(string url)
        {
            try { Process.Start(new ProcessStartInfo(url) { UseShellExecute = true }); } catch { }
        }

        private static string LocalAppData
        {
            get { return Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData); }
        }

        private static void Extract(string resource, string dest)
        {
            try
            {
                using (Stream input = Assembly.GetExecutingAssembly().GetManifestResourceStream(resource))
                {
                    if (input == null) throw new Exception("Missing setup resource: " + resource);
                    string dir = Path.GetDirectoryName(dest);
                    if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
                    string temp = dest + ".tmp";
                    using (FileStream output = File.Create(temp))
                    {
                        input.CopyTo(output);
                    }
                    if (File.Exists(dest)) File.Delete(dest);
                    File.Move(temp, dest);
                }
            }
            catch (IOException)
            {
                if (File.Exists(dest) && new FileInfo(dest).Length > 0) return;
                throw;
            }
            catch (UnauthorizedAccessException)
            {
                if (File.Exists(dest) && new FileInfo(dest).Length > 0) return;
                throw;
            }
            finally
            {
                try { if (File.Exists(dest + ".tmp")) File.Delete(dest + ".tmp"); } catch { }
            }
        }

        private static bool WebView2Installed()
        {
            const string id = "{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}";
            string[] paths = new string[]
            {
                @"SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\" + id,
                @"SOFTWARE\Microsoft\EdgeUpdate\Clients\" + id
            };
            RegistryKey[] roots = new RegistryKey[] { Registry.LocalMachine, Registry.CurrentUser };
            foreach (RegistryKey root in roots)
            {
                foreach (string path in paths)
                {
                    try
                    {
                        using (RegistryKey key = root.OpenSubKey(path))
                        {
                            if (key == null) continue;
                            string pv = key.GetValue("pv") as string;
                            if (!string.IsNullOrEmpty(pv) && pv != "0.0.0.0") return true;
                        }
                    }
                    catch { }
                }
            }
            return false;
        }

        private void Run()
        {
            try
            {
                Version os = TrueOsVersion();
                if (os.Major < 10)
                {
                    Fail("Windows 10 64-bit or newer is required. This PC: Windows " + os.ToString());
                    return;
                }
                if (!Environment.Is64BitOperatingSystem)
                {
                    Fail("A 64-bit version of Windows is required.");
                    return;
                }
                if (PSMajor() < 5)
                {
                    Fail("PowerShell 5.1 or newer is required.");
                    return;
                }

                string baseDir = Path.Combine(LocalAppData, "phwyverysad");
                string dpDir = Path.Combine(baseDir, "discord-phoenix");
                string binDir = Path.Combine(LocalAppData, "PowerShellLauncher", "bin");

                SetStatus("Extracting the launcher and Discord installer...");
                string launcher = Path.Combine(baseDir, "launcher.ps1");
                Extract("LumenLauncher.ps1", launcher);
                Extract("DiscordInstall.ps1", Path.Combine(dpDir, "install.ps1"));
                Extract("SunbirdLoader.dll", Path.Combine(dpDir, "phoenix.dll"));
                Extract("DiscordPhoenixBase.exe", Path.Combine(dpDir, "DiscordPhoenixSetup.exe"));
                Extract("WebViewCore.dll", Path.Combine(binDir, "Microsoft.Web.WebView2.Core.dll"));
                Extract("WebViewWpf.dll", Path.Combine(binDir, "Microsoft.Web.WebView2.Wpf.dll"));
                Extract("WebViewLoader.dll", Path.Combine(binDir, "WebView2Loader.dll"));

                if (new FileInfo(launcher).Length < 100000 ||
                    new FileInfo(Path.Combine(dpDir, "install.ps1")).Length < 50000 ||
                    new FileInfo(Path.Combine(dpDir, "phoenix.dll")).Length < 1000000 ||
                    new FileInfo(Path.Combine(dpDir, "DiscordPhoenixSetup.exe")).Length < 1000000)
                {
                    Fail("The bundled files look incomplete. Run setup again.");
                    return;
                }

                if (!WebView2Installed())
                {
                    SetStatus("Installing Microsoft Edge WebView2...");
                    string bootstrapper = Path.Combine(Path.GetTempPath(), "MicrosoftEdgeWebview2Setup.exe");
                    Extract("WebView2Setup.exe", bootstrapper);
                    ProcessStartInfo wv = new ProcessStartInfo(bootstrapper, "/silent /install");
                    wv.UseShellExecute = true;
                    using (Process p = Process.Start(wv))
                    {
                        p.WaitForExit(300000);
                    }
                    if (!WebView2Installed())
                    {
                        Fail("Microsoft Edge WebView2 could not be installed.\r\nInstall it from Microsoft, then run setup again.");
                        return;
                    }
                }

                SetStatus("Opening the launcher...");
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
                psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File \"" + launcher + "\"";
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                psi.WindowStyle = ProcessWindowStyle.Hidden;
                psi.WorkingDirectory = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
                Process.Start(psi);
                Ui(delegate { Close(); });
            }
            catch (Exception ex)
            {
                Fail("Setup could not continue: " + ex.Message);
            }
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct OSVERSIONINFOEX
        {
            public int dwOSVersionInfoSize;
            public int dwMajorVersion;
            public int dwMinorVersion;
            public int dwBuildNumber;
            public int dwPlatformId;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)]
            public string szCSDVersion;
            public ushort wServicePackMajor;
            public ushort wServicePackMinor;
            public ushort wSuiteMask;
            public byte wProductType;
            public byte wReserved;
        }

        [DllImport("ntdll.dll")]
        private static extern int RtlGetVersion(ref OSVERSIONINFOEX versionInfo);

        private static Version TrueOsVersion()
        {
            OSVERSIONINFOEX info = new OSVERSIONINFOEX();
            info.dwOSVersionInfoSize = Marshal.SizeOf(typeof(OSVERSIONINFOEX));
            try
            {
                if (RtlGetVersion(ref info) == 0)
                {
                    return new Version(info.dwMajorVersion, info.dwMinorVersion, info.dwBuildNumber);
                }
            }
            catch { }
            return Environment.OSVersion.Version;
        }

        private int PSMajor()
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
                psi.Arguments = "-NoProfile -Command \"$PSVersionTable.PSVersion.Major\"";
                psi.UseShellExecute = false;
                psi.RedirectStandardOutput = true;
                psi.CreateNoWindow = true;
                using (Process p = Process.Start(psi))
                {
                    string s = p.StandardOutput.ReadToEnd().Trim();
                    p.WaitForExit(5000);
                    int v;
                    return int.TryParse(s, out v) ? v : 0;
                }
            }
            catch { return 0; }
        }
    }
}
