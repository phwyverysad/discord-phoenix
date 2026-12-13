using System;
using System.Collections.Generic;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("Discord Phoenix")]
[assembly: AssemblyDescription("Discord Phoenix - 12 Variants installer")]
[assembly: AssemblyCompany("Discord Phoenix")]
[assembly: AssemblyProduct("Discord Phoenix")]
[assembly: AssemblyCopyright("Discord Phoenix")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        try
        {
            return Run(args);
        }
        catch (Exception ex)
        {
            try { MessageBox.Show(ex.Message, "Discord Phoenix", MessageBoxButtons.OK, MessageBoxIcon.Error); }
            catch { }
            return 1;
        }
    }

    private static int Run(string[] args)
    {
        string text;
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("PhxScript"))
        {
            if (s == null) throw new InvalidOperationException("Embedded script was not found.");
            using (MemoryStream ms = new MemoryStream())
            {
                byte[] buffer = new byte[8192];
                int read;
                while ((read = s.Read(buffer, 0, buffer.Length)) > 0) ms.Write(buffer, 0, read);
                text = Encoding.UTF8.GetString(ms.ToArray());
            }
        }
        if (text.Length > 0 && text[0] == '\uFEFF') text = text.Substring(1);

        var parameters = new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
        var switches = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "NoGui", "PrepareBase", "RemoveBase", "SkipDefenderExclusion" };
        var values = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "Root", "Install", "Uninstall" };
        for (int i = 0; i < args.Length; i++)
        {
            string a = args[i];
            if (!a.StartsWith("-", StringComparison.Ordinal)) continue;
            string name = a.TrimStart('-');
            string inlineVal = null;
            int eq = name.IndexOf('=');
            if (eq >= 0) { inlineVal = name.Substring(eq + 1); name = name.Substring(0, eq); }
            if (switches.Contains(name)) parameters[name] = true;
            else if (values.Contains(name))
            {
                string v = inlineVal;
                if (v == null && i + 1 < args.Length) v = args[++i];
                if (name.Equals("Root", StringComparison.OrdinalIgnoreCase)) parameters[name] = v;
                else parameters[name] = new[] { v ?? "" };
            }
        }

        string exePath = Assembly.GetExecutingAssembly().Location;
        var iss = InitialSessionState.CreateDefault();
        iss.Variables.Add(new SessionStateVariableEntry("PSCommandPath", exePath, "Host-provided script path."));
        iss.Variables.Add(new SessionStateVariableEntry("PSScriptRoot", Path.GetDirectoryName(exePath), "Host-provided script root."));

        using (var rs = RunspaceFactory.CreateRunspace(iss))
        {
            rs.ApartmentState = ApartmentState.STA;
            rs.Open();
            using (var ps = PowerShell.Create())
            {
                ps.Runspace = rs;
                ps.AddScript(text);
                foreach (var kv in parameters) ps.AddParameter(kv.Key, kv.Value);
                try { ps.Invoke(); }
                catch (PipelineStoppedException) { }
                return ps.Streams.Error.Count > 0 ? 1 : 0;
            }
        }
    }
}
