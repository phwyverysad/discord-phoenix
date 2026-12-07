using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Runtime.InteropServices;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

[assembly: System.Reflection.AssemblyTitle("Discord Phoenix Setup")]
[assembly: System.Reflection.AssemblyProduct("Discord Phoenix")]
[assembly: System.Reflection.AssemblyCompany("phwyverysad")]
[assembly: System.Reflection.AssemblyVersion("1.0.0.0")]
[assembly: System.Reflection.AssemblyFileVersion("1.0.0.0")]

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
        private const string ApiUrl = "https://api.github.com/repos/phwyverysad/powershell/contents/launcher.ps1?ref=main";
        private const string RawUrl = "https://raw.githubusercontent.com/phwyverysad/powershell/main/launcher.ps1";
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
            sub.Text = "Setup downloads the latest installer from GitHub.";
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
            note.Text = "Windows 10/11 64-bit + PowerShell 5.1 + Microsoft Edge WebView2 (included with Edge).";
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

        private void Run()
        {
            try
            {
                ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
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

                SetStatus("Downloading the launcher from GitHub...");
                string script = Path.Combine(Path.GetTempPath(), "lumen-launcher.ps1");
                string text = null;
                try
                {
                    using (WebClient wc = new WebClient())
                    {
                        wc.Headers.Add("User-Agent", "DiscordPhoenixSetup/1.0");
                        string json = wc.DownloadString(ApiUrl);
                        JavaScriptSerializer ser = new JavaScriptSerializer();
                        Dictionary<string, object> obj = ser.Deserialize<Dictionary<string, object>>(json);
                        string b64 = (string)obj["content"];
                        text = System.Text.Encoding.UTF8.GetString(Convert.FromBase64String(b64.Replace("\n", "").Replace("\r", "")));
                    }
                }
                catch
                {
                    using (WebClient wc = new WebClient())
                    {
                        wc.Headers.Add("User-Agent", "DiscordPhoenixSetup/1.0");
                        text = wc.DownloadString(RawUrl);
                    }
                }
                File.WriteAllText(script, text, new System.Text.UTF8Encoding(false));
                if (!File.Exists(script) || new FileInfo(script).Length < 100000)
                {
                    Fail("The downloaded installer looks incomplete.\r\nCheck your connection and run setup again.");
                    return;
                }

                SetStatus("Opening the launcher...");
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
                psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File \"" + script + "\"";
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
