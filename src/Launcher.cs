using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;

static class PhoenixLaunch
{
    [STAThread]
    static void Main(string[] args)
    {
        try
        {
            if (args == null || args.Length < 1) return;
            string configPath = args[0];
            if (!File.Exists(configPath)) return;

            Dictionary<string, string> config = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (string line in File.ReadAllLines(configPath))
            {
                int split = line.IndexOf('=');
                if (split <= 0) continue;
                config[line.Substring(0, split).Trim()] = line.Substring(split + 1).Trim();
            }

            string exe;
            if (!config.TryGetValue("exe", out exe) || string.IsNullOrEmpty(exe) || !File.Exists(exe)) return;

            string workdir;
            if (!config.TryGetValue("workdir", out workdir) || string.IsNullOrEmpty(workdir))
                workdir = Path.GetDirectoryName(exe);

            ProcessStartInfo start = new ProcessStartInfo(exe);
            start.UseShellExecute = false;
            start.CreateNoWindow = true;
            start.WorkingDirectory = workdir;
            SetEnvironment(start, config, "local", "LOCALAPPDATA");
            SetEnvironment(start, config, "roaming", "APPDATA");
            SetEnvironment(start, config, "data", "LIBDISCORD_DATA_DIR");
            Process.Start(start);
        }
        catch
        {
        }
    }

    static void SetEnvironment(ProcessStartInfo start, Dictionary<string, string> config, string key, string variable)
    {
        string value;
        if (config.TryGetValue(key, out value) && !string.IsNullOrEmpty(value))
            start.EnvironmentVariables[variable] = value;
    }
}
