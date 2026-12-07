using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("Discord Phoenix Variant Setup")]
[assembly: AssemblyProduct("Discord Phoenix")]
[assembly: AssemblyCompany("phwyverysad")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

namespace DiscordVariantSetup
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
        private readonly string _slug;
        private readonly string _name;
        private readonly Color _accent;
        private readonly Label _status;
        private readonly ProgressBar _bar;
        private readonly TextBox _log;
        private readonly Button _launch;
        private readonly Button _close;
        private string _launcherPath;

        public SetupForm()
        {
            string manifest = ReadResource("Variant.txt");
            string[] parts = manifest.Split('|');
            _slug = parts[0].Trim();
            _name = parts[1].Trim();
            _accent = ColorTranslator.FromHtml("#" + parts[2].Trim());

            Text = "Discord " + _name + " Setup";
            ClientSize = new Size(640, 470);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Color.FromArgb(255, 250, 252);
            Font = new Font("Segoe UI", 9F);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            Panel stripe = new Panel();
            stripe.BackColor = _accent;
            stripe.Location = new Point(0, 0);
            stripe.Size = new Size(8, ClientSize.Height);

            Label title = new Label();
            title.Text = "Discord " + _name;
            title.Font = new Font("Segoe UI Semibold", 16F);
            title.ForeColor = Color.FromArgb(43, 28, 34);
            title.AutoSize = true;
            title.Location = new Point(28, 20);

            Label sub = new Label();
            sub.Text = "Installs only the " + _name + " variant. The base Discord Phoenix files are prepared automatically on a fresh PC.";
            sub.ForeColor = Color.FromArgb(138, 107, 117);
            sub.AutoSize = false;
            sub.Size = new Size(580, 36);
            sub.Location = new Point(30, 54);

            _status = new Label();
            _status.Text = "Checking your PC...";
            _status.ForeColor = Color.FromArgb(90, 64, 74);
            _status.AutoSize = false;
            _status.Size = new Size(580, 22);
            _status.Location = new Point(30, 96);

            _bar = new ProgressBar();
            _bar.Style = ProgressBarStyle.Marquee;
            _bar.MarqueeAnimationSpeed = 30;
            _bar.Size = new Size(580, 6);
            _bar.Location = new Point(30, 120);

            _log = new TextBox();
            _log.Multiline = true;
            _log.ReadOnly = true;
            _log.ScrollBars = ScrollBars.Vertical;
            _log.BackColor = Color.FromArgb(255, 249, 250);
            _log.ForeColor = Color.FromArgb(74, 47, 56);
            _log.BorderStyle = BorderStyle.FixedSingle;
            _log.Font = new Font("Segoe UI", 9F);
            _log.Location = new Point(30, 138);
            _log.Size = new Size(580, 250);

            _launch = new Button();
            _launch.Text = "Launch Discord " + _name;
            _launch.Size = new Size(190, 34);
            _launch.Location = new Point(290, 406);
            _launch.FlatStyle = FlatStyle.Flat;
            _launch.BackColor = _accent;
            _launch.ForeColor = Color.White;
            _launch.FlatAppearance.BorderSize = 0;
            _launch.Visible = false;
            _launch.Click += delegate { Launch(); };

            _close = new Button();
            _close.Text = "Close";
            _close.Size = new Size(110, 34);
            _close.Location = new Point(500, 406);
            _close.FlatStyle = FlatStyle.Flat;
            _close.BackColor = Color.White;
            _close.ForeColor = Color.FromArgb(90, 64, 74);
            _close.FlatAppearance.BorderColor = Color.FromArgb(242, 218, 223);
            _close.Click += delegate { Close(); };

            Controls.AddRange(new Control[] { stripe, title, sub, _status, _bar, _log, _launch, _close });

            Shown += delegate
            {
                Thread t = new Thread(Run);
                t.IsBackground = true;
                t.Start();
            };
        }

        private static string LocalAppData
        {
            get { return Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData); }
        }

        private static string UserProfile
        {
            get { return Environment.GetFolderPath(Environment.SpecialFolder.UserProfile); }
        }

        private static string DefaultRoot()
        {
            string shortPath = Path.Combine(UserProfile, @"Downloads\71F7~1");
            if (Directory.Exists(shortPath)) return Path.Combine(shortPath, "Phoenix12");
            return Path.Combine(LocalAppData, "Phoenix12");
        }

        private static string ReadResource(string name)
        {
            using (Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
            {
                if (stream == null) throw new Exception("Missing setup resource: " + name);
                using (StreamReader reader = new StreamReader(stream, Encoding.UTF8))
                {
                    return reader.ReadToEnd();
                }
            }
        }

        private static void ExtractRaw(string resource, string dest)
        {
            try
            {
                using (Stream input = Assembly.GetExecutingAssembly().GetManifestResourceStream(resource))
                {
                    if (input == null) throw new Exception("Missing setup resource: " + resource);
                    string dir = Path.GetDirectoryName(dest);
                    if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
                    string temp = dest + ".tmp";
                    using (FileStream output = File.Create(temp)) input.CopyTo(output);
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

        private static void ExtractGzip(string resource, string dest)
        {
            try
            {
                using (Stream input = Assembly.GetExecutingAssembly().GetManifestResourceStream(resource))
                {
                    if (input == null) throw new Exception("Missing setup resource: " + resource);
                    string dir = Path.GetDirectoryName(dest);
                    if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
                    string temp = dest + ".tmp";
                    using (GZipStream gzip = new GZipStream(input, CompressionMode.Decompress))
                    using (FileStream output = File.Create(temp))
                    {
                        gzip.CopyTo(output);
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

        private void Ui(Action a)
        {
            if (IsDisposed) return;
            try { BeginInvoke(a); } catch { }
        }

        private void Log(string line)
        {
            if (string.IsNullOrEmpty(line)) return;
            Ui(delegate
            {
                _log.AppendText(line.Replace("\r", "").TrimEnd() + Environment.NewLine);
                _log.SelectionStart = _log.TextLength;
                _log.ScrollToCaret();
            });
        }

        private void SetStatus(string s)
        {
            Ui(delegate { _status.Text = s; });
        }

        private void Complete(string s)
        {
            Ui(delegate
            {
                _bar.Style = ProgressBarStyle.Continuous;
                _bar.Value = 100;
                _status.Text = s;
                if (!string.IsNullOrEmpty(_launcherPath) && File.Exists(_launcherPath)) _launch.Visible = true;
            });
        }

        private void Fail(string s)
        {
            Ui(delegate
            {
                _bar.Style = ProgressBarStyle.Continuous;
                _bar.Value = 0;
                _status.Text = s;
            });
        }

        private void Launch()
        {
            try
            {
                if (!string.IsNullOrEmpty(_launcherPath) && File.Exists(_launcherPath))
                {
                    ProcessStartInfo psi = new ProcessStartInfo(_launcherPath);
                    psi.UseShellExecute = true;
                    psi.WorkingDirectory = Path.GetDirectoryName(_launcherPath);
                    Process.Start(psi);
                }
            }
            catch { }
        }

        private void Run()
        {
            try
            {
                Version os = TrueOsVersion();
                if (os.Major < 10)
                {
                    Fail("Windows 10 64-bit or newer is required. This PC: Windows " + os);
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

                SetStatus("Extracting the " + _name + " installer...");
                string baseDir = Path.Combine(LocalAppData, "phwyverysad", "discord-phoenix");
                Directory.CreateDirectory(baseDir);
                string install = Path.Combine(baseDir, "install.ps1");
                ExtractRaw("DiscordInstall.ps1", install);
                ExtractGzip("SunbirdLoader.dll.gz", Path.Combine(baseDir, "phoenix.dll"));
                ExtractRaw("DiscordPhoenixBase.exe", Path.Combine(baseDir, "DiscordPhoenixSetup.exe"));

                if (new FileInfo(install).Length < 50000) throw new Exception("The bundled installer is incomplete.");
                if (new FileInfo(Path.Combine(baseDir, "phoenix.dll")).Length < 1000000) throw new Exception("The bundled loader is incomplete.");

                string root = DefaultRoot();
                _launcherPath = Path.Combine(root, _slug, "launcher.cmd");
                SetStatus("Installing Discord " + _name + "...");
                Log("> Installing Discord " + _name);

                string args = "-NoProfile -ExecutionPolicy Bypass -File \"" + install + "\" -Install \"" + _slug + "\" -NoGui -Root \"" + root + "\"";
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
                psi.Arguments = args;
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                psi.WindowStyle = ProcessWindowStyle.Hidden;
                psi.RedirectStandardOutput = true;
                psi.RedirectStandardError = true;
                psi.StandardOutputEncoding = Encoding.UTF8;
                psi.StandardErrorEncoding = Encoding.UTF8;
                psi.WorkingDirectory = UserProfile;

                using (Process p = new Process())
                {
                    p.StartInfo = psi;
                    p.OutputDataReceived += delegate(object s, DataReceivedEventArgs e) { if (e.Data != null) Log(e.Data); };
                    p.ErrorDataReceived += delegate(object s, DataReceivedEventArgs e) { if (e.Data != null) Log(e.Data); };
                    p.Start();
                    p.BeginOutputReadLine();
                    p.BeginErrorReadLine();
                    p.WaitForExit();
                    if (p.ExitCode == 0)
                    {
                        Complete("Discord " + _name + " is installed");
                        Log("> Done. You can launch it below.");
                    }
                    else
                    {
                        Fail("Install failed (exit code " + p.ExitCode + "). See the log.");
                    }
                }
            }
            catch (Exception ex)
            {
                Fail("Setup could not continue: " + ex.Message);
                Log("ERROR: " + ex.Message);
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
                if (RtlGetVersion(ref info) == 0) return new Version(info.dwMajorVersion, info.dwMinorVersion, info.dwBuildNumber);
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
