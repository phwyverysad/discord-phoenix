param(
    [string]$Root,
    [string[]]$Install,
    [string[]]$Uninstall,
    [switch]$NoGui,
    [switch]$LegacyGui,
    [switch]$PrepareBase,
    [switch]$RemoveBase,
    [switch]$SkipDefenderExclusion
)

try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$OutputEncoding = [System.Text.Encoding]::UTF8
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 } catch {}

$ErrorActionPreference = 'Stop'

function T([string]$b) {
    return [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($b))
}

$Variants = @(
__VARIANTS_PS__
)

$Lang = @{
__LANG_PS__
}

$IconB64 = @{
__ICONS_PS__
}

$PatcherCs = @'
__PATCHER_CS__
'@

if (-not ('PhoenixPatcher' -as [type])) {
    Add-Type -TypeDefinition $PatcherCs -ReferencedAssemblies System.Drawing -ErrorAction Stop
}

$HiderCs = @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
public static class WindowHider {
    delegate void WinEventDelegate(IntPtr hWinEventHook, uint eventType, IntPtr hwnd, int idObject, int idChild, uint dwEventThread, uint dwmsEventTime);
    [StructLayout(LayoutKind.Sequential)] struct MSG { public IntPtr hwnd; public uint message; public IntPtr wParam; public IntPtr lParam; public uint time; public int ptX; public int ptY; }
    [DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint eventMin, uint eventMax, IntPtr hmodWinEventProc, WinEventDelegate lpfnWinEventProc, uint idProcess, uint idThread, uint dwFlags);
    [DllImport("user32.dll")] static extern bool UnhookWinEvent(IntPtr hWinEventHook);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] static extern bool GetMessage(out MSG lpMsg, IntPtr hWnd, uint wMsgFilterMin, uint wMsgFilterMax);
    [DllImport("user32.dll")] static extern bool TranslateMessage(ref MSG lpMsg);
    [DllImport("user32.dll")] static extern IntPtr DispatchMessage(ref MSG lpMsg);
    [DllImport("user32.dll")] static extern bool PostThreadMessage(uint idThread, uint Msg, IntPtr wParam, IntPtr lParam);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    static string[] _targets = new string[0];
    static WinEventDelegate _proc;
    static IntPtr _hook;
    static uint _threadId;
    static volatile bool _stop;
    public static void Start(string[] targets) {
        if (_hook != IntPtr.Zero) return;
        _targets = targets ?? new string[0];
        _stop = false;
        Thread t = new Thread(Pump);
        t.IsBackground = true;
        t.Start();
    }
    public static void Stop() {
        _stop = true;
        if (_threadId != 0) PostThreadMessage(_threadId, 0x0012, IntPtr.Zero, IntPtr.Zero);
    }
    static void Pump() {
        _threadId = GetCurrentThreadId();
        _proc = OnEvent;
        _hook = SetWinEventHook(0x8000, 0x8003, IntPtr.Zero, _proc, 0, 0, 0);
        MSG msg;
        while (!_stop && GetMessage(out msg, IntPtr.Zero, 0, 0)) {
            TranslateMessage(ref msg);
            DispatchMessage(ref msg);
        }
        if (_hook != IntPtr.Zero) { UnhookWinEvent(_hook); _hook = IntPtr.Zero; }
    }
    static void OnEvent(IntPtr h, uint e, IntPtr hwnd, int idObj, int idChild, uint thread, uint time) {
        try {
            if (hwnd == IntPtr.Zero) return;
            uint pid;
            GetWindowThreadProcessId(hwnd, out pid);
            if (pid == 0) return;
            string path = null;
            try { using (Process p = Process.GetProcessById((int)pid)) { path = p.MainModule.FileName; } } catch { return; }
            if (path == null) return;
            foreach (string target in _targets) {
                if (string.IsNullOrEmpty(target)) continue;
                if (path.StartsWith(target, StringComparison.OrdinalIgnoreCase) || path.IndexOf(target, StringComparison.OrdinalIgnoreCase) >= 0) {
                    ShowWindow(hwnd, 0);
                    return;
                }
            }
        } catch {}
    }
}
'@
if (-not ('WindowHider' -as [type])) {
    try { Add-Type -TypeDefinition $HiderCs -ReferencedAssemblies System.Diagnostics -ErrorAction SilentlyContinue } catch {}
}

function Get-DefaultRoot {
    $short = Join-Path $env:USERPROFILE 'Downloads\71F7~1'
    if (Test-Path $short) { return (Join-Path $short 'Phoenix12') }
    return (Join-Path $env:LOCALAPPDATA 'Phoenix12')
}

$EngineBlock = {
    param($sync)

    $LauncherExeB64 = '__LAUNCHER_B64__'
    $BaseIconsB64 = '__BASEICONS_B64__'
    $BaseCrashB64 = '__BASECRASH_B64__'
    $LocatorsB64 = '__LOCATORS_B64__'

    $LauncherCmd = @'
@echo off
set "LOCALAPPDATA=%~dp0Local"
set "APPDATA=%~dp0Roaming"
set "LIBDISCORD_DATA_DIR=%~dp0Local\DiscordPhoenix"
start "" "%~sdp0Local\Sunbird\sunbird.exe"
exit /b 0
'@

    $ModsCmd = @'
@echo off
set "LOCALAPPDATA=%~dp0Local"
set "APPDATA=%~dp0Roaming"
set "LIBDISCORD_DATA_DIR=%~dp0Local\DiscordPhoenix"
start "" "%~sdp0Local\Sunbird\sunbird.exe"
exit /b 0
'@

    function Add-ELog([string]$m) {
        $ts = [DateTime]::Now.ToString('HH:mm:ss')
        [void]$sync.Logs.Add("[$ts] $m")
        try { Write-Host ("[$ts] $m") } catch {}
    }

    function Ensure-Aria2 {
        $aria = Join-Path $env:LOCALAPPDATA 'phwyverysad\aria2c.exe'
        $expected = 'BE2099C214F63A3CB4954B09A0BECD6E2E34660B886D4C898D260FEBFE9D70C2'
        if ((Test-Path $aria) -and ((Get-Item $aria).Length -gt 1000000)) {
            try {
                if ((Get-FileHash -LiteralPath $aria -Algorithm SHA256).Hash.ToUpper() -eq $expected) { return $aria }
            } catch {}
        }
        $null = New-Item -ItemType Directory -Path (Split-Path -Parent $aria) -Force
        Add-ELog 'Downloading aria2c download engine...'
        try {
            $url = 'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/aria2c.exe'
            $total = 5649408
            $wc = New-Object System.Net.WebClient
            try { $wc.Headers.Add('User-Agent', 'Mozilla/5.0') } catch {}
            $wc.DownloadFileAsync([Uri]$url, $aria)
            $last = [DateTime]::Now
            $lastSize = 0
            $deadline = [DateTime]::Now.AddSeconds(180)
            while ($wc.IsBusy) {
                Start-Sleep -Milliseconds 300
                if (([DateTime]::Now - $last).TotalSeconds -ge 2) {
                    $size = 0
                    if (Test-Path $aria) { $size = (Get-Item $aria).Length }
                    $now = [DateTime]::Now
                    $secs = ($now - $last).TotalSeconds
                    $speed = if ($secs -gt 0) { ($size - $lastSize) / 1MB / $secs } else { 0 }
                    $pct = [Math]::Min(100, [Math]::Round($size * 100 / $total))
                    $eta = if ($speed -gt 0 -and $total -gt $size) { [Math]::Round(($total - $size) / 1MB / $speed) } else { 0 }
                    Add-ELog ("aria2c: {0:N1}/{1:N1} MB ({2}%) - ETA {3}s" -f ($size / 1MB), ($total / 1MB), $pct, $eta)
                    $last = $now
                    $lastSize = $size
                }
                if ([DateTime]::Now -gt $deadline) {
                    try { $wc.CancelAsync() } catch {}
                    break
                }
            }
            try { $wc.Dispose() } catch {}
            if (-not (Test-Path $aria) -or ((Get-Item $aria).Length -lt 1000000)) { return $null }
            if ((Get-FileHash -LiteralPath $aria -Algorithm SHA256).Hash.ToUpper() -ne $expected) {
                Remove-Item -LiteralPath $aria -Force -ErrorAction SilentlyContinue
                return $null
            }
            Add-ELog 'aria2c ready'
            return $aria
        } catch {
            Add-ELog ('aria2c download failed: ' + $_.Exception.Message)
            return $null
        }
    }

    function Invoke-AriaDownload([string]$aria, [string]$dest, [string]$expected, [string[]]$urls, [long]$totalBytes = 0) {
        $dir = Split-Path -Parent $dest
        $name = Split-Path -Leaf $dest
        $expectedUpper = $expected.ToUpper()
        $attempts = @(
            @{ X = '16'; S = '32'; K = '1M'; CPS = '16'; Urls = $urls },
            @{ X = '4'; S = '4'; K = '1M'; CPS = '4'; Urls = @($urls[0]) }
        )
        if ($urls.Count -gt 1) {
            $attempts += @{ X = '4'; S = '4'; K = '1M'; CPS = '4'; Urls = @($urls[1]) }
        }
        foreach ($attempt in $attempts) {
            $ariaArgs = @(
                '-x', $attempt.X, '-s', $attempt.S, '-k', $attempt.K,
                ('--max-connection-per-server=' + $attempt.CPS),
                '--file-allocation=none',
                '--continue=true',
                '--allow-overwrite=true',
                '--auto-file-renaming=false',
                '--max-tries=3',
                '--retry-wait=2',
                '--timeout=30',
                '--connect-timeout=20',
                '--lowest-speed-limit=8K',
                '--disk-cache=64M',
                '--summary-interval=0',
                '--console-log-level=warn',
                '--user-agent=Mozilla/5.0',
                '--dir', $dir,
                '--out', $name,
                ('--checksum=sha-256=' + $expected.ToLower())
            ) + $attempt.Urls
            $argline = ($ariaArgs | ForEach-Object { $a = [string]$_; if ($a -match '\s') { '"' + $a + '"' } else { $a } }) -join ' '
            $p = $null
            try {
                $psi = New-Object System.Diagnostics.ProcessStartInfo
                $psi.FileName = $aria
                $psi.Arguments = $argline
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow = $true
                $psi.WindowStyle = 'Hidden'
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError = $true
                $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
                $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
                $p = New-Object System.Diagnostics.Process
                $p.StartInfo = $psi
                $p.Start() | Out-Null
                $p.BeginOutputReadLine()
                $p.BeginErrorReadLine()
            } catch {
                Add-ELog ('aria2 start failed: ' + $_.Exception.Message)
                return $false
            }
            $start = [DateTime]::Now
            $lastLog = $start
            $lastSize = 0
            $lastGrowth = $start
            $lastLoggedSize = -1
            $stopped = $false
            while (-not $p.HasExited) {
                Start-Sleep -Seconds 1
                $size = 0
                if (Test-Path -LiteralPath $dest) { $size = (Get-Item -LiteralPath $dest).Length }
                $now = [DateTime]::Now
                if ($size -gt $lastSize) {
                    $lastSize = $size
                    $lastGrowth = $now
                }
                if (($now - $lastGrowth).TotalSeconds -ge 30 -and ($now - $start).TotalSeconds -ge 20) {
                    Add-ELog ('aria2: stalled at {0:N0} MB - trying another connection' -f [Math]::Round($size / 1MB))
                    try { $p.Kill() } catch {}
                    $stopped = $true
                    break
                }
                if (($now - $start).TotalSeconds -ge 1800) {
                    Add-ELog 'aria2: download timeout - trying another connection'
                    try { $p.Kill() } catch {}
                    $stopped = $true
                    break
                }
                if (($now - $lastLog).TotalSeconds -ge 5) {
                    if ($size -ne $lastLoggedSize) {
                        $secs = ($now - $lastLog).TotalSeconds
                        $speed = if ($secs -gt 0) { ($size - $lastLoggedSize) / 1MB / $secs } else { 0 }
                        if ($totalBytes -gt 0) {
                            $pct = [Math]::Min(100, [Math]::Round($size * 100 / $totalBytes))
                            $eta = if ($speed -ge 0.1 -and $totalBytes -gt $size) { [Math]::Round(($totalBytes - $size) / 1MB / $speed) } else { 0 }
                            Add-ELog ("aria2: {0:N0}/{1:N0} MB ({2}%) - {3:N1} MB/s - ETA {4}s" -f [Math]::Round($size / 1MB), [Math]::Round($totalBytes / 1MB), $pct, $speed, $eta)
                        } else {
                            Add-ELog ("aria2: {0:N0} MB - {1:N1} MB/s" -f [Math]::Round($size / 1MB), $speed)
                        }
                        $lastLoggedSize = $size
                    }
                    $lastLog = $now
                }
            }
            if ($stopped) { continue }
            $ok = $false
            if (Test-Path -LiteralPath $dest) {
                try { $ok = ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash.ToUpper() -eq $expectedUpper) } catch {}
            }
            if ($ok) { return $true }
            $complete = $false
            if ($totalBytes -gt 0 -and (Test-Path -LiteralPath $dest)) {
                $complete = ((Get-Item -LiteralPath $dest).Length -ge $totalBytes)
            }
            if ($p.ExitCode -eq 0 -or $complete) {
                Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
                Remove-Item -LiteralPath ($dest + '.aria2') -Force -ErrorAction SilentlyContinue
            }
        }
        return $false
    }

    function Copy-Tree([string]$src, [string]$dst, [switch]$SkipExe) {
        if (-not (Test-Path $src)) { throw "missing: $src" }
        $null = New-Item -ItemType Directory -Path $dst -Force
        $rc = Get-Command robocopy.exe -ErrorAction SilentlyContinue
        if ($rc) {
            $xf = @('/XF', 'Discord.exe.old*', 'sunbird.exe.old*')
            if ($SkipExe) { $xf += 'Discord.exe' }
            & $rc.Source $src $dst /E /COPY:DAT /R:1 /W:1 /MT:16 /J /NFL /NDL /NJH /NJS /NP @xf | Out-Null
            if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE): $src" }
        } else {
            Copy-Item (Join-Path $src '*') $dst -Recurse -Force
            if ($SkipExe) { Remove-Item -LiteralPath (Join-Path $dst 'Discord.exe') -Force -ErrorAction SilentlyContinue }
        }
    }

    function Get-VRoot([string]$slug) {
        return (Join-Path $sync.Root $slug)
    }
    function Remove-LongTree([string]$path) {
        if (-not (Test-Path -LiteralPath $path)) { return }
        $empty = Join-Path $env:TEMP ('phoenix-empty-' + [guid]::NewGuid().ToString('N'))
        $null = New-Item -ItemType Directory -Path $empty -Force
        try {
            $rc = Get-Command robocopy.exe -ErrorAction SilentlyContinue
            if ($rc) {
                & $rc.Source $empty $path /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
            }
        } catch {}
        Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
        for ($i = 0; $i -lt 6; $i++) {
            if (-not (Test-Path -LiteralPath $path)) { return }
            Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 300
        }
    }


    function Get-ShortcutName($v) {
        return ('Discord ' + $v.Short + '.lnk')
    }

    function New-VShortcut($v) {
        $vroot = Get-VRoot $v.Slug
        $app = Join-Path $vroot 'Local\DiscordPhoenix\app\Discord.exe'
        $sun = Join-Path $vroot 'Local\Sunbird\sunbird.exe'
        $launch = if (Test-Path -LiteralPath $sun) { $sun } else { $app }
        $local = Join-Path $vroot 'Local'
        $roam = Join-Path $vroot 'Roaming'
        $data = Join-Path $vroot 'Local\DiscordPhoenix'
        $launchDir = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers'
        $null = New-Item -ItemType Directory -Path $launchDir -Force
        $launcher = Join-Path $launchDir 'PhoenixLaunch.exe'
        try {
            [IO.File]::WriteAllBytes($launcher, [Convert]::FromBase64String($LauncherExeB64))
        } catch {}
        $ini = Join-Path $launchDir ($v.Slug + '.ini')
        $cfg = @(
            ('exe=' + $launch),
            ('workdir=' + $vroot),
            ('local=' + $local),
            ('roaming=' + $roam),
            ('data=' + $data)
        )
        try {
            [IO.File]::WriteAllLines($ini, $cfg, (New-Object System.Text.UTF8Encoding($false)))
        } catch {}
        $oldVbs = Join-Path $launchDir ($v.Slug + '.vbs')
        if (Test-Path -LiteralPath $oldVbs) { Remove-Item -LiteralPath $oldVbs -Force -ErrorAction SilentlyContinue }
        $ws = New-Object -ComObject WScript.Shell
        $desktop = [Environment]::GetFolderPath('Desktop')
        $start = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
        $name = Get-ShortcutName $v
        foreach ($dir in @($desktop, $start)) {
            if (-not (Test-Path $dir)) { continue }
            $lnk = Join-Path $dir $name
            $s = $ws.CreateShortcut($lnk)
            $s.TargetPath = $launcher
            $s.Arguments = '"' + $ini + '"'
            $s.WorkingDirectory = $launchDir
            $s.IconLocation = $app + ',0'
            $s.Description = $v.Name
            $s.WindowStyle = 1
            $s.Save()
        }
    }

    function Ensure-Phoenix($v) {
        Ensure-Base
        $baseApp = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app'
        $baseExe = Join-Path $baseApp 'Discord.exe'
        if (-not (Test-Path $baseExe)) { throw $sync.Lang.NoBase }
        try {
            Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
            $bmp = [System.Drawing.Icon]::ExtractAssociatedIcon($baseExe).ToBitmap()
            $col = $bmp.GetPixel(16, 2)
            $hue = $col.GetHue()
            $bmp.Dispose()
            if ($hue -ge 20 -and $hue -le 40) {
                Add-ELog $sync.Lang.MainLocked
                return
            }
        } catch {}
        Add-ELog $sync.Lang.PhoenixApplied
        $running = Get-CimInstance Win32_Process -Filter "Name='Discord.exe'" -ErrorAction SilentlyContinue |
            Where-Object { $_.CommandLine -and $_.CommandLine -like ('*' + $baseExe + '*') }
        if ($running) {
            $cache = Join-Path $sync.Root '.cache'
            $null = New-Item -ItemType Directory -Path $cache -Force
            $tmp = Join-Path $cache 'phoenix-main.exe'
            Copy-Item $baseExe $tmp -Force
            [void][PhoenixPatcher]::Patch($tmp, $v.Hex, $null)
            $old = Join-Path $baseApp 'Discord.exe.old'
            if (Test-Path $old) { $old = Join-Path $baseApp 'Discord.exe.old2' }
            Rename-Item $baseExe $old -Force
            Move-Item $tmp $baseExe -Force
        } else {
            Get-ChildItem $baseApp -Filter 'Discord.exe.old*' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
            [void][PhoenixPatcher]::Patch($baseExe, $v.Hex, $null)
        }
    }

    function Ensure-DefenderExclusions([string]$root) {
        $paths = @(
            (Join-Path $env:LOCALAPPDATA 'Sunbird'),
            (Join-Path $env:LOCALAPPDATA 'DiscordPhoenix'),
            (Join-Path $env:LOCALAPPDATA 'phwyverysad'),
            (Join-Path $env:LOCALAPPDATA 'PowerShellLauncher'),
            $root,
            (Join-Path $env:TEMP 'discord-phoenix-install.ps1'),
            (Join-Path $env:TEMP 'DiscordPhoenixSetup.exe'),
            (Join-Path $env:TEMP 'windows-x64-setup.exe'),
            (Join-Path $env:TEMP 'lumen-launcher.ps1')
        ) | Select-Object -Unique
        $procs = @('sunbird.exe', 'Discord.exe')
        $marker = Join-Path $env:LOCALAPPDATA 'phwyverysad\defender-exclusions.ok'
        $asked = Join-Path $env:LOCALAPPDATA 'phwyverysad\defender-exclusions.requested'
        if (Test-Path $marker) {
            Add-ELog $sync.Lang.DefenderExclusions
            return $true
        }
        $lines = @()
        $lines += 'if (Get-Command Add-MpPreference -ErrorAction SilentlyContinue) {'
        foreach ($p in $paths) { $lines += "  Add-MpPreference -ExclusionPath '$p' -ErrorAction SilentlyContinue" }
        foreach ($p in $procs) { $lines += "  Add-MpPreference -ExclusionProcess '$p' -ErrorAction SilentlyContinue" }
        $lines += '}'
        $lines += 'try {'
        $lines += '  $pref = Get-MpPreference -ErrorAction Stop'
        $lines += '  $missing = @()'
        $lines += "  foreach (`$p in @('" + ($paths -join "','") + "')) { if (`$pref.ExclusionPath -notcontains `$p) { `$missing += `$p } }"
        $lines += "  foreach (`$p in @('" + ($procs -join "','") + "')) { if (`$pref.ExclusionProcess -notcontains `$p) { `$missing += `$p } }"
        $lines += '  if ($missing.Count -gt 0) { Write-Output ("MISSING: " + ($missing -join "; ")); exit 1 }'
        $lines += '} catch { Write-Output ("VERIFY-SKIPPED: " + $_.Exception.Message) }'
        $lines += "New-Item -ItemType Directory -Force -Path (Split-Path -Parent '$marker') | Out-Null"
        $lines += "Set-Content -LiteralPath '$marker' -Value 'ok' -Encoding ASCII -ErrorAction SilentlyContinue"
        $lines += "Remove-Item -LiteralPath '$asked' -Force -ErrorAction SilentlyContinue"
        $lines += 'Write-Output "OK"; exit 0'
        $payload = $lines -join "`r`n"
        $tmp = Join-Path $env:TEMP 'phoenix-defender-exclusions.ps1'
        try { Set-Content -LiteralPath $tmp -Value $payload -Encoding UTF8 } catch {
            Add-ELog ($sync.Lang.DefenderBlocked + ' ' + $_.Exception.Message)
            return $false
        }
        try {
            $pref = Get-MpPreference -ErrorAction Stop
            $missing = @()
            foreach ($p in $paths) { if ($pref.ExclusionPath -notcontains $p) { $missing += $p } }
            foreach ($p in $procs) { if ($pref.ExclusionProcess -notcontains $p) { $missing += $p } }
            if ($missing.Count -eq 0) {
                Add-ELog $sync.Lang.DefenderExclusions
                return $true
            }
        } catch {}
        $admin = $false
        try {
            $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        } catch {}
        if ($admin) {
            try {
                & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tmp 2>$null | Out-Null
            } catch {
                Add-ELog ($sync.Lang.DefenderBlocked + ' ' + $_.Exception.Message)
                return $false
            }
            if ($LASTEXITCODE -ne 0) {
                Add-ELog $sync.Lang.DefenderBlocked
                return $false
            }
            Add-ELog $sync.Lang.DefenderExclusions
            try {
                $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $marker)
                Set-Content -LiteralPath $marker -Value 'ok' -Encoding ASCII -ErrorAction SilentlyContinue
            } catch {}
            return $true
        }
        if (Test-Path $asked) {
            Add-ELog 'Defender exclusions were already requested; skipping the UAC prompt'
            return $true
        }
        try {
            Add-ELog 'Requesting administrator approval for Defender exclusions (UAC)...'
            Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $tmp -WindowStyle Hidden | Out-Null
            try {
                $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $asked)
                Set-Content -LiteralPath $asked -Value 'requested' -Encoding ASCII -ErrorAction SilentlyContinue
            } catch {}
            Add-ELog 'Exclusions continue in the background; install is not waiting for UAC'
        } catch {
            Remove-Item -LiteralPath $asked -Force -ErrorAction SilentlyContinue
            Add-ELog ('Defender exclusions not added: ' + $_.Exception.Message)
        }
        return $true
    }

    function Get-CustomLoader {
        if ($sync.ScriptRoot) {
            $local = Join-Path $sync.ScriptRoot 'phoenix.dll'
            if ((Test-Path $local) -and ((Get-Item $local).Length -gt 1MB)) {
                Add-ELog 'Using the bundled Sunbird loader'
                return $local
            }
        }
        $cache = Join-Path $sync.Root '.cache'
        $null = New-Item -ItemType Directory -Path $cache -Force
        $dst = Join-Path $cache 'phoenix-custom.dll'
        $expected = 'EE86F5562A927A27EA42B360A1C9EAACF6F693A235417EB2F817C24F54739469'
        if (Test-Path $dst) {
            try {
                if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper() -eq $expected) { return $dst }
            } catch {}
            Remove-Item $dst -Force -ErrorAction SilentlyContinue
        }
        $urls = @(
            'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/phoenix.dll',
            'https://raw.githubusercontent.com/phwyverysad/discord-phoenix/main/sunbird/phoenix.dll'
        )
        Add-ELog 'Downloading the Sunbird tray-hidden loader (about 30 MB)...'
        $aria = Ensure-Aria2
        if ($aria) {
            if (Invoke-AriaDownload $aria $dst $expected $urls 30273536) {
                Add-ELog 'Sunbird loader downloaded'
                return $dst
            }
        }
        $ProgressPreference = 'SilentlyContinue'
        foreach ($u in $urls) {
            try {
                Invoke-WebRequest -Uri $u -OutFile $dst -UseBasicParsing -TimeoutSec 180
                if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper() -eq $expected) {
                    Add-ELog 'Sunbird loader downloaded'
                    return $dst
                }
            } catch {}
        }
        Add-ELog 'custom loader: download failed'
        return $null
    }

    function Remove-BaseAutoInstall {
        $dirs = @(
            [Environment]::GetFolderPath('Desktop'),
            [Environment]::GetFolderPath('CommonDesktopDirectory'),
            (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
            (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
        )
        foreach ($d in ($dirs | Select-Object -Unique)) {
            if (-not $d -or -not (Test-Path -LiteralPath $d)) { continue }
            $lnk = Join-Path $d 'Discord Phoenix.lnk'
            if (Test-Path -LiteralPath $lnk) {
                try { Remove-Item -LiteralPath $lnk -Force -ErrorAction Stop } catch {}
            }
        }
        $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\DiscordPhoenix'
        if (Test-Path $key) {
            try {
                $u = (Get-ItemProperty -Path $key -ErrorAction SilentlyContinue).UninstallString
                if ($u -and $u -like '*DiscordPhoenix*') {
                    Remove-Item -Path $key -Recurse -Force -ErrorAction SilentlyContinue
                }
            } catch {}
        }
        $setupExe = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\DiscordPhoenixSetup.exe'
        if (Test-Path -LiteralPath $setupExe) {
            try { Remove-Item -LiteralPath $setupExe -Force -ErrorAction Stop } catch {}
        }
    }

    function Get-BaseAumid {
        $m = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\aumid.txt'
        if (Test-Path -LiteralPath $m) {
            $s = Get-Content -LiteralPath $m -Raw -ErrorAction SilentlyContinue
            if ($s) { $s = $s.Trim(); if ($s.Length -eq 22) { return $s } }
        }
        return 'com.discord.libdiscord'
    }

    function Ensure-Ags([string]$appDir) {
        $dst = Join-Path $appDir 'amd_ags_x64.dll'
        $expected = '482B241EA855FDD59AAA7687C385CE4165B5340857E6A0E6D15BA27ECB65EE70'
        if ((Test-Path -LiteralPath $dst) -and ((Get-Item -LiteralPath $dst).Length -gt 100000)) {
            try {
                if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper() -eq $expected) { return }
            } catch {}
        }
        try {
            $url = 'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/amd_ags_x64.dll'
            Invoke-WebRequest -Uri $url -OutFile $dst -UseBasicParsing -TimeoutSec 60
            if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper() -ne $expected) {
                Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue
            } else {
                Add-ELog 'AMD GPU library ready'
            }
        } catch {}
    }

    function Write-SunbirdConfig([string]$localRoot) {
        $runtimeHome = Join-Path $localRoot 'DiscordPhoenix\sunbird'
        try {
            $null = New-Item -ItemType Directory -Path $runtimeHome -Force
            $conf = @(
                'onboarded=true',
                'auto_start=false',
                'start_minimized=false',
                'auto_update=false',
                'patch_build_expiry=false',
                'developer_mode=false',
                'hide_tray=true'
            ) -join "`r`n"
            Set-Content -LiteralPath (Join-Path $runtimeHome 'launcher.conf') -Value $conf -Encoding ASCII
        } catch {}
    }

    function Write-LocatorsSeed([string]$localRoot, [string]$appExe) {
        if (-not $LocatorsB64) { return }
        try {
            $bytes = [Convert]::FromBase64String($LocatorsB64)
            $seed = [Text.Encoding]::UTF8.GetString($bytes) | ConvertFrom-Json
            $parts = ([string]$seed.key).Split(':')
            if ($parts.Length -lt 4) { return }
            $exe = Get-Item -LiteralPath $appExe
            if ([int64]$parts[1] -ne $exe.Length) { return }
            $fileTime = [int64]([int64]$parts[2] / 100) + 116444736000000000
            $runtimeHome = Join-Path $localRoot 'DiscordPhoenix\sunbird'
            $null = New-Item -ItemType Directory -Path $runtimeHome -Force
            [IO.File]::WriteAllBytes((Join-Path $runtimeHome 'locators.json'), $bytes)
            $exe.LastWriteTimeUtc = [DateTime]::FromFileTimeUtc($fileTime)
        } catch {}
    }

    function Ensure-Sunbird {
        $dir = Join-Path $env:LOCALAPPDATA 'Sunbird'
        $null = New-Item -ItemType Directory -Path $dir -Force
        $inj = Join-Path $dir 'sunbird.exe'
        $dll = Join-Path $dir 'phoenix.dll'
        $injHash = '7D9BCBC9B9B14C2BD47731C3D90CAC7BA1DA4B0DF232E3578D462BBE374DBF56'
        $dllHash = 'EE86F5562A927A27EA42B360A1C9EAACF6F693A235417EB2F817C24F54739469'
        if (-not (Test-Path -LiteralPath $inj) -or ((Get-Item -LiteralPath $inj).Length -lt 400000)) {
            try {
                Invoke-WebRequest -Uri 'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/phoenix-inject.exe' -OutFile $inj -UseBasicParsing -TimeoutSec 120
                if ((Get-FileHash -LiteralPath $inj -Algorithm SHA256).Hash.ToUpper() -ne $injHash) { Remove-Item -LiteralPath $inj -Force -ErrorAction SilentlyContinue }
            } catch {}
        }
        if (-not (Test-Path -LiteralPath $dll) -or ((Get-Item -LiteralPath $dll).Length -lt 20000000)) {
            $ok = $false
            try {
                $aria = Ensure-Aria2
                if ($aria) { $ok = Invoke-AriaDownload $aria $dll $dllHash @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/phoenix.dll') 30273536 }
            } catch {}
            if (-not $ok) {
                try {
                    $ProgressPreference = 'SilentlyContinue'
                    Invoke-WebRequest -Uri 'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/phoenix.dll' -OutFile $dll -UseBasicParsing -TimeoutSec 300
                    if ((Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash.ToUpper() -ne $dllHash) { Remove-Item -LiteralPath $dll -Force -ErrorAction SilentlyContinue }
                } catch {}
            }
        }
        try { Set-Content -LiteralPath (Join-Path $dir 'launcher.conf') -Value ("auto_update=false`r`nhide_tray=true`r`n") -Encoding ASCII } catch {}
        Write-SunbirdConfig $env:LOCALAPPDATA
    }

    function Set-BaseReadyAumid {
        $baseExe = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\Discord.exe'
        if (-not (Test-Path -LiteralPath $baseExe)) { return }
        Ensure-Ags (Split-Path -Parent $baseExe)
        Ensure-Sunbird
        if ((Get-BaseAumid) -eq 'com.discord.phoenixbse') {
            try { $null = [PhoenixPatcher]::PatchGate($baseExe) } catch {}
            return
        }
        try { $null = [PhoenixPatcher]::Patch($baseExe, $null, 'com.discord.phoenixbse', 'com.discord.libdiscord') } catch {}
        try {
            $marker = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\aumid.txt'
            $null = New-Item -ItemType Directory -Path (Split-Path -Parent $marker) -Force
            Set-Content -LiteralPath $marker -Value 'com.discord.phoenixbse' -Encoding ASCII -NoNewline
        } catch {}
    }

    function Ensure-Base {
        if ($sync.BaseChecked) { return }
        $sync.BaseChecked = $true
        $baseline = Join-Path $env:LOCALAPPDATA 'phwyverysad\base-icons.bin'
        if ($BaseIconsB64) {
            try {
                $null = New-Item -ItemType Directory -Path (Split-Path -Parent $baseline) -Force
                [IO.File]::WriteAllBytes($baseline, [Convert]::FromBase64String($BaseIconsB64))
            } catch {}
        }
        $crashBaseline = Join-Path $env:LOCALAPPDATA 'phwyverysad\base-crash-icons.bin'
        if ($BaseCrashB64) {
            try {
                [IO.File]::WriteAllBytes($crashBaseline, [Convert]::FromBase64String($BaseCrashB64))
            } catch {}
        }
        $baseApp = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app'
        if (Test-Path (Join-Path $baseApp 'Discord.exe')) {
            Set-BaseReadyAumid
            if ($sync.Action -eq 'PrepareBase') { Add-ELog $sync.Lang.BaseReady }
            return
        }
        $baseStart = Get-Date
        try {
            try {
                $targets = @(
                    (Join-Path $env:LOCALAPPDATA 'DiscordPhoenix'),
                    (Join-Path $env:LOCALAPPDATA 'phwyverysad\aria2c.exe'),
                    (Join-Path $env:TEMP 'DiscordPhoenixSetup.exe'),
                    'DiscordPhoenixSetup.exe'
                )
                [WindowHider]::Start($targets)
            } catch {}
            $variantDirs = @(Get-ChildItem -LiteralPath $sync.Root -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'Local\DiscordPhoenix\app\Discord.exe') })
            if ($variantDirs.Count -gt 0) {
                $src = $variantDirs[0]
                $v = $Variants | Where-Object { $_.Slug -eq $src.Name } | Select-Object -First 1
                Add-ELog ('Restoring the base from ' + $src.Name + '...')
                $srcApp = Join-Path $src.FullName 'Local\DiscordPhoenix\app'
                $null = New-Item -ItemType Directory -Path $baseApp -Force
                Copy-Tree $srcApp $baseApp
                try { $null = [PhoenixPatcher]::ImportIcons((Join-Path $baseApp 'Discord.exe'), $baseline) } catch {}
                $baseCrash = Join-Path $baseApp 'Discord Phoenix Crash Handler.exe'
                if (Test-Path -LiteralPath $baseCrash) {
                    try { $null = [PhoenixPatcher]::ImportIcons($baseCrash, $crashBaseline) } catch {}
                }
                if ($v) {
                    try { $null = [PhoenixPatcher]::Patch((Join-Path $baseApp 'Discord.exe'), $null, 'com.discord.libdiscord', $v.Id) } catch {}
                }
                if (-not (Test-Path (Join-Path $baseApp 'Discord.exe'))) { throw $sync.Lang.NoBase }
                Set-BaseReadyAumid
                Add-ELog ($sync.Lang.BaseReady + ' (' + [Math]::Round(((Get-Date) - $baseStart).TotalSeconds) + 's)')
                return
            }
            Add-ELog $sync.Lang.PreparingBase
            $aria = Ensure-Aria2
            $setup = $null
            if ($sync.ScriptRoot) {
                $candidate = Join-Path $sync.ScriptRoot 'DiscordPhoenixSetup.exe'
                if (Test-Path $candidate) { $setup = $candidate }
            }
            if (-not $setup) {
                $setup = Join-Path $env:TEMP 'DiscordPhoenixSetup.exe'
                $setupUrl = 'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/DiscordPhoenixSetup.exe'
                $setupHash = 'E41D32AD9AB99854B1E82A0B5DE17E10870DC8DF71BE843EE6FF2FDACD42981F'
                $ok = $false
                if (Test-Path $setup) {
                    try { if ((Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash.ToUpper() -eq $setupHash) { $ok = $true } } catch {}
                }
                if (-not $ok) {
                    Add-ELog $sync.Lang.DownloadingBase
                    if ($aria) { $ok = Invoke-AriaDownload $aria $setup $setupHash @($setupUrl) 4182456 }
                    if (-not $ok) {
                        $ProgressPreference = 'SilentlyContinue'
                        Invoke-WebRequest -Uri $setupUrl -OutFile $setup -UseBasicParsing -TimeoutSec 180
                        if ((Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash.ToUpper() -ne $setupHash) { throw 'Discord Phoenix setup checksum mismatch' }
                    }
                }
            }
            $payload = Join-Path $env:TEMP 'windows-x64-setup.exe'
            $expected = '99AD256DFF7A22E513B7C015E840338E3DAE870741C6DB2848259089462528F8'
            $payloadSize = 273799449
            $have = (Test-Path $payload) -and ((Get-Item $payload).Length -gt 200000000)
            if ($have) {
                $hash = (Get-FileHash -LiteralPath $payload -Algorithm SHA256).Hash.ToUpper()
                if ($hash -ne $expected) {
                    Remove-Item -LiteralPath $payload -Force -ErrorAction SilentlyContinue
                    $have = $false
                }
            }
            if (-not $have) {
                Add-ELog 'Downloading the Discord Phoenix client (about 260 MB)...'
                $ok = $false
                $sources = @(
                    'https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/windows-x64-setup.exe',
                    'https://dl.redeem.saarland/desktop/gd033504/windows-x64-setup.exe'
                )
                if ($aria) { $ok = Invoke-AriaDownload $aria $payload $expected $sources $payloadSize }
                if (-not $ok) {
                    Remove-Item -LiteralPath $payload -Force -ErrorAction SilentlyContinue
                    Remove-Item -LiteralPath ($payload + '.aria2') -Force -ErrorAction SilentlyContinue
                    $ProgressPreference = 'SilentlyContinue'
                    foreach ($src in $sources) {
                        try {
                            Invoke-WebRequest -Uri $src -OutFile $payload -UseBasicParsing -UserAgent 'Mozilla/5.0' -TimeoutSec 900
                            if ((Get-FileHash -LiteralPath $payload -Algorithm SHA256).Hash.ToUpper() -eq $expected) { $ok = $true; break }
                        } catch {}
                    }
                }
                if (-not $ok) {
                    Add-ELog 'Downloading with BITS...'
                    Import-Module BitsTransfer -ErrorAction SilentlyContinue
                    foreach ($src in $sources) {
                        try {
                            Remove-Item -LiteralPath $payload -Force -ErrorAction SilentlyContinue
                            Remove-Item -LiteralPath ($payload + '.aria2') -Force -ErrorAction SilentlyContinue
                            Start-BitsTransfer -Source $src -Destination $payload -Priority High -Description 'Discord Phoenix base' -ErrorAction Stop
                            if ((Get-FileHash -LiteralPath $payload -Algorithm SHA256).Hash.ToUpper() -eq $expected) { $ok = $true; break }
                        } catch {
                            Add-ELog ('BITS failed: ' + $_.Exception.Message)
                        }
                    }
                }
                if (-not $ok) { throw 'Discord Phoenix client download failed' }
                Add-ELog 'Discord Phoenix client downloaded'
            }
            $baseExe = Join-Path $baseApp 'Discord.exe'
            $holdExe = Join-Path $baseApp 'Discord.exe.setup-hold'
            try { Remove-Item -LiteralPath (Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\aumid.txt') -Force -ErrorAction SilentlyContinue } catch {}
            $proc = Start-Process -FilePath $setup -ArgumentList ('--payload "' + $payload + '" --silent') -PassThru -WindowStyle Hidden
            $last = [DateTime]::Now
            while (-not $proc.HasExited) {
                try {
                    if ((Test-Path $baseExe) -and -not (Test-Path $holdExe)) {
                        if ((Get-Item $baseExe).Length -gt 100MB) {
                            Move-Item -LiteralPath $baseExe -Destination $holdExe -Force -ErrorAction Stop
                        }
                    }
                } catch {}
                try {
                    Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($baseApp, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force -ErrorAction SilentlyContinue
                } catch {}
                Start-Sleep -Milliseconds 50
                if (([DateTime]::Now - $last).TotalSeconds -ge 15) {
                    Add-ELog $sync.Lang.WaitingBase
                    $last = [DateTime]::Now
                }
            }
            if (Test-Path $holdExe) {
                Move-Item -LiteralPath $holdExe -Destination $baseExe -Force -ErrorAction SilentlyContinue
            }
            $grace = [DateTime]::Now.AddMinutes(5)
            while ([DateTime]::Now -lt $grace) {
                if (Test-Path (Join-Path $baseApp 'Discord.exe')) { break }
                Start-Sleep -Seconds 2
            }
            if (-not (Test-Path (Join-Path $baseApp 'Discord.exe'))) {
                $setupLog = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\logs\setup.log'
                if (Test-Path $setupLog) {
                    Get-Content -LiteralPath $setupLog -Tail 8 -ErrorAction SilentlyContinue | ForEach-Object { Add-ELog ('setup: ' + $_) }
                }
                throw $sync.Lang.NoBase
            }
            for ($i = 0; $i -lt 40; $i++) {
                try {
                    $apps = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($baseApp, [StringComparison]::OrdinalIgnoreCase) })
                    foreach ($a in $apps) { Stop-Process -Id $a.ProcessId -Force -ErrorAction SilentlyContinue }
                } catch {}
                Start-Sleep -Milliseconds 50
            }
            Remove-BaseAutoInstall
            Set-BaseReadyAumid
            Add-ELog ($sync.Lang.BaseReady + ' (' + [Math]::Round(((Get-Date) - $baseStart).TotalSeconds) + 's)')
        } finally {
            try { [WindowHider]::Stop() } catch {}
        }
    }

    function Install-One($v) {
        $vroot = Get-VRoot $v.Slug
        Ensure-Base
        if ($v.Main) {
            Ensure-Phoenix $v
            return
        }
        $oldAumid = Get-BaseAumid
        if (Test-Path (Join-Path $vroot 'launcher.cmd')) {
            try { Set-Content -LiteralPath (Join-Path $vroot 'launcher.cmd') -Value $LauncherCmd -Encoding ASCII -ErrorAction Stop } catch {}
            try { Set-Content -LiteralPath (Join-Path $vroot 'launcher-mods.cmd') -Value $ModsCmd -Encoding ASCII -ErrorAction Stop } catch {}
            try {
                $baseExe = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\Discord.exe'
                $appDir = Join-Path $vroot 'Local\DiscordPhoenix\app'
                $appExe = Join-Path $appDir 'Discord.exe'
                if (Test-Path $baseExe) { $null = [PhoenixPatcher]::PatchCopy($baseExe, $appExe, $v.Hex, $v.Id, $oldAumid) }
                $appCrash = Join-Path $appDir 'Discord Phoenix Crash Handler.exe'
                if (Test-Path -LiteralPath $appCrash) { $null = [PhoenixPatcher]::PatchIcons($appCrash, $v.Hex) }
                if (Test-Path -LiteralPath $appExe) { Write-LocatorsSeed (Join-Path $vroot 'Local') $appExe }
                $agsSrc = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\amd_ags_x64.dll'
                $agsDst = Join-Path $appDir 'amd_ags_x64.dll'
                if ((Test-Path -LiteralPath $agsSrc) -and -not (Test-Path -LiteralPath $agsDst)) {
                    Copy-Item -LiteralPath $agsSrc -Destination $agsDst -Force -ErrorAction SilentlyContinue
                }
                $baseSun = Join-Path $env:LOCALAPPDATA 'Sunbird'
                $sunDir = Join-Path $vroot 'Local\Sunbird'
                if ((Test-Path -LiteralPath $baseSun) -and -not (Test-Path -LiteralPath (Join-Path $sunDir 'sunbird.exe'))) {
                    Copy-Tree $baseSun $sunDir
                }
                Write-SunbirdConfig (Join-Path $vroot 'Local')
            } catch {}
            try { New-VShortcut $v } catch {}
            Add-ELog ([string]::Format($sync.Lang.Already, $v.Short))
            return
        }

        Ensure-Base
        $baseApp = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app'
        if (-not (Test-Path (Join-Path $baseApp 'Discord.exe'))) { throw $sync.Lang.NoBase }

        $local = Join-Path $vroot 'Local'
        $app = Join-Path $local 'DiscordPhoenix\app'
        $sun = Join-Path $local 'Sunbird'
        $roam = Join-Path $vroot 'Roaming'
        $null = New-Item -ItemType Directory -Path $app, $roam, $sun -Force

        Add-ELog ($sync.Lang.Copying + ' ' + $v.Short)
        Copy-Tree $baseApp $app -SkipExe
        $baseSun = Join-Path $env:LOCALAPPDATA 'Sunbird'
        if (Test-Path -LiteralPath $baseSun) { Copy-Tree $baseSun $sun }
        Write-SunbirdConfig $local

        Set-Content -Path (Join-Path $vroot 'launcher.cmd') -Value $LauncherCmd -Encoding ASCII
        Set-Content -Path (Join-Path $vroot 'launcher-mods.cmd') -Value $ModsCmd -Encoding ASCII

        Add-ELog ($sync.Lang.Patching + ' ' + $v.Short)
        $res = [PhoenixPatcher]::PatchCopy((Join-Path $baseApp 'Discord.exe'), (Join-Path $app 'Discord.exe'), $v.Hex, $v.Id, $oldAumid)
        Add-ELog ("  " + $res)
        $appCrash = Join-Path $app 'Discord Phoenix Crash Handler.exe'
        if (Test-Path -LiteralPath $appCrash) {
            $crashRes = [PhoenixPatcher]::PatchIcons($appCrash, $v.Hex)
            Add-ELog ("  " + $crashRes)
        }

        Write-LocatorsSeed $local (Join-Path $app 'Discord.exe')

        Add-ELog ($sync.Lang.Shortcut + ' ' + $v.Short)
        New-VShortcut $v
        Add-ELog ([string]::Format($sync.Lang.FinishedVariant, $v.Short))
    }

    function Uninstall-One($v) {
        if ($v.Main) { return }
        $vroot = Get-VRoot $v.Slug
        if (-not (Test-Path $vroot)) {
            Add-ELog ([string]::Format($sync.Lang.Already, $v.Short))
            return
        }
        Add-ELog ([string]::Format($sync.Lang.Uninstalling, $v.Short))
        $rootLeaf = Split-Path $sync.Root -Leaf
        $mark = '\' + $rootLeaf + '\' + $v.Slug + '\'
        Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
            Where-Object { $_.CommandLine -and $_.CommandLine -like ('*' + $mark + '*') } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 3
        Remove-LongTree $vroot
        if (Test-Path -LiteralPath $vroot) { throw ("cannot remove " + $vroot) }
        $name = Get-ShortcutName $v
        foreach ($dir in @([Environment]::GetFolderPath('Desktop'), (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'))) {
            $lnk = Join-Path $dir $name
            if (Test-Path $lnk) { Remove-Item $lnk -Force -ErrorAction SilentlyContinue }
        }
        $launchDir = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers'
        Remove-Item -LiteralPath (Join-Path $launchDir ($v.Slug + '.vbs')) -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath (Join-Path $launchDir ($v.Slug + '.ini')) -Force -ErrorAction SilentlyContinue
        Add-ELog ([string]::Format($sync.Lang.Removed, $v.Short))
    }

    function Uninstall-Batch($list) {
        $rootLeaf = Split-Path $sync.Root -Leaf
        $marks = @($list | ForEach-Object { '' + $rootLeaf + '' + $_.Slug + '' })
        try {
            $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
                $cl = $_.CommandLine
                $ex = $_.ExecutablePath
                $hit = $false
                foreach ($m in $marks) {
                    if (($cl -and $cl -like ('*' + $m + '*')) -or ($ex -and $ex -like ('*' + $m + '*'))) { $hit = $true; break }
                }
                $hit
            }
            foreach ($proc in $procs) { Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue }
        } catch {}
        Start-Sleep -Seconds 1

        $jobs = @()
        $pool = $null
        try {
            $max = [Math]::Max(1, [Math]::Min(8, $list.Count))
            $pool = [runspacefactory]::CreateRunspacePool(1, $max)
            $pool.Open()
            foreach ($v in $list) {
                $vroot = Get-VRoot $v.Slug
                if (-not (Test-Path -LiteralPath $vroot)) { continue }
                Add-ELog ([string]::Format($sync.Lang.Uninstalling, $v.Short))
                $ps = [powershell]::Create()
                $ps.RunspacePool = $pool
                [void]$ps.AddScript({
                    param($path)
                    if (-not (Test-Path -LiteralPath $path)) { return }
                    $empty = Join-Path $env:TEMP ('phoenix-empty-' + [guid]::NewGuid().ToString('N'))
                    $null = New-Item -ItemType Directory -Path $empty -Force
                    try {
                        $rc = Get-Command robocopy.exe -ErrorAction SilentlyContinue
                        if ($rc) { & $rc.Source $empty $path /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null }
                    } catch {}
                    Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
                    for ($i = 0; $i -lt 12; $i++) {
                        if (-not (Test-Path -LiteralPath $path)) { break }
                        Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue
                        Start-Sleep -Milliseconds 200
                    }
                }).AddArgument($vroot)
                $jobs += [pscustomobject]@{ PowerShell = $ps; Handle = $ps.BeginInvoke(); Variant = $v; Root = $vroot }
            }
            foreach ($job in $jobs) {
                try { $job.PowerShell.EndInvoke($job.Handle) } catch {}
                $job.PowerShell.Dispose()
                $v = $job.Variant
                if (Test-Path -LiteralPath $job.Root) {
                    $sync.Error = 'cannot remove ' + $job.Root
                    Add-ELog ([string]::Format($sync.Lang.ErrorVariant, $v.Short, ('cannot remove ' + $job.Root)))
                } else {
                    $name = Get-ShortcutName $v
                    foreach ($dir in @([Environment]::GetFolderPath('Desktop'), (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'))) {
                        $lnk = Join-Path $dir $name
                        if (Test-Path $lnk) { Remove-Item $lnk -Force -ErrorAction SilentlyContinue }
                    }
                    $launchDir = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers'
                    Remove-Item -LiteralPath (Join-Path $launchDir ($v.Slug + '.vbs')) -Force -ErrorAction SilentlyContinue
                    Remove-Item -LiteralPath (Join-Path $launchDir ($v.Slug + '.ini')) -Force -ErrorAction SilentlyContinue
                    Add-ELog ([string]::Format($sync.Lang.Removed, $v.Short))
                }
                $sync.Progress = $sync.Progress + 1
                try {
                    $elapsed = ((Get-Date) - $sync.BatchStart).TotalSeconds
                    $eta = 0
                    if ($sync.Progress -gt 0) { $eta = [Math]::Round(($elapsed / $sync.Progress) * ($sync.Total - $sync.Progress)) }
                    Add-ELog ([string]::Format('Progress {0}/{1} - remaining ~{2}s', $sync.Progress, $sync.Total, $eta))
                } catch {}
            }
        } finally {
            if ($pool) { try { $pool.Close(); $pool.Dispose() } catch {} }
        }
    }

    try {
        if (-not $sync.Root) { throw 'no root' }
        if ($sync.Action -eq 'RemoveBase') {
            Add-ELog 'Removing the base files...'
            $rootDir = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix'
            $sunDir = Join-Path $env:LOCALAPPDATA 'Sunbird'
            try {
                Get-Process Discord -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($rootDir, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force -ErrorAction SilentlyContinue
            } catch {}
            Start-Sleep -Milliseconds 500
            try { Remove-LongTree $rootDir } catch {}
            try { Remove-LongTree $sunDir } catch {}
            Remove-Item -LiteralPath (Join-Path $env:TEMP 'windows-x64-setup.exe') -Force -ErrorAction SilentlyContinue
            Remove-Item -LiteralPath (Join-Path $env:TEMP 'DiscordPhoenixSetup.exe') -Force -ErrorAction SilentlyContinue
            Add-ELog 'Base files removed'
            return
        }
        if ($sync.Action -eq 'PrepareBase') {
            if (-not $sync.SkipExclusions) { $null = Ensure-DefenderExclusions $sync.Root }
            Ensure-Base
            return
        }
        if ($sync.Action -eq 'Install' -and -not $sync.SkipExclusions) {
            $null = Ensure-DefenderExclusions $sync.Root
        }
        $targets = @($sync.Variants | Where-Object { $sync.Slugs -contains $_.Slug })
        $sync.Total = $targets.Count
        $sync.BatchStart = Get-Date
        if ($sync.Total -eq 0) { throw $sync.Lang.SelectOne }
        if ($sync.Action -eq 'Uninstall' -and $sync.Total -gt 1) {
            Uninstall-Batch $targets
            return
        }
        foreach ($v in $targets) {
            try {
                if ($sync.Action -eq 'Install') { Install-One $v } else { Uninstall-One $v }
            } catch {
                $sync.Error = $_.Exception.Message
                Add-ELog ([string]::Format($sync.Lang.ErrorVariant, $v.Short, $_.Exception.Message))
            }
            $sync.Progress = $sync.Progress + 1
            try {
                if (-not $sync.BatchStart) { $sync.BatchStart = $sync.BatchStart }
                if ($sync.Total -gt 0) {
                    if (-not $sync.BatchStart) { $sync.BatchStart = (Get-Date).AddSeconds(-1) }
                    $elapsed = ((Get-Date) - $sync.BatchStart).TotalSeconds
                    $eta = 0
                    if ($sync.Progress -gt 0) { $eta = [Math]::Round(($elapsed / $sync.Progress) * ($sync.Total - $sync.Progress)) }
                    Add-ELog ([string]::Format('Progress {0}/{1} - remaining ~{2}s', $sync.Progress, $sync.Total, $eta))
                }
            } catch {}
        }
    } catch {
        $sync.Error = $_.Exception.Message
        Add-ELog ([string]::Format($sync.Lang.Error, $_.Exception.Message))
    } finally {
        $sync.Done = $true
    }
}

function New-Clipboard {
    param([string]$text)
    try { Set-Clipboard -Value $text -ErrorAction SilentlyContinue } catch {}
}

function New-CardXaml($v) {
    $slug = $v.Slug
    $short = [System.Security.SecurityElement]::Escape($v.Short)
    $tip = [System.Security.SecurityElement]::Escape($v.Sub)
    return @"
<CheckBox x:Name="chk_$slug" Tag="$slug" Style="{StaticResource CardCheck}" ToolTip="$tip" Margin="3,0">
  <StackPanel HorizontalAlignment="Center" VerticalAlignment="Center">
    <Image x:Name="img_$slug" Width="40" Height="40" Margin="0,2,0,6" RenderOptions.BitmapScalingMode="HighQuality"/>
    <TextBlock Text="$short" FontSize="9.5" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}" HorizontalAlignment="Center" TextTrimming="CharacterEllipsis"/>
    <TextBlock x:Name="st_$slug" Text="" FontSize="7.5" Foreground="{DynamicResource TextMuted}" HorizontalAlignment="Center" Margin="0,3,0,0"/>
  </StackPanel>
</CheckBox>
"@
}

function Start-Gui {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction SilentlyContinue
    Add-Type -AssemblyName UIAutomationTypes, UIAutomationClient -ErrorAction SilentlyContinue
    $cards = ''
    foreach ($v in $Variants) { $cards += (New-CardXaml $v) }

    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Discord Phoenix"
        Width="1220" Height="700"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        Topmost="True" ShowInTaskbar="True" ResizeMode="NoResize"
        FontFamily="Segoe UI, Leelawadee UI, Tahoma, sans-serif">
  <Window.Resources>
    <SolidColorBrush x:Key="WindowBg" Color="#111214"/>
    <SolidColorBrush x:Key="PanelBg" Color="#1E1F22"/>
    <SolidColorBrush x:Key="CardBg" Color="#2B2D31"/>
    <SolidColorBrush x:Key="CardBorder" Color="#383A40"/>
    <SolidColorBrush x:Key="CardCheckedBg" Color="#292C44"/>
    <SolidColorBrush x:Key="BadgeBorder" Color="#4E5058"/>
    <SolidColorBrush x:Key="TextPrimary" Color="#F2F3F5"/>
    <SolidColorBrush x:Key="TextMuted" Color="#949BA4"/>
    <SolidColorBrush x:Key="LogBg" Color="#0B0C0E"/>
    <SolidColorBrush x:Key="LogBorder" Color="#383A40"/>
    <SolidColorBrush x:Key="LogFg" Color="#DBDEE1"/>
    <SolidColorBrush x:Key="Accent" Color="#5865F2"/>
    <SolidColorBrush x:Key="PbTrack" Color="#2B2D31"/>
    <SolidColorBrush x:Key="Danger" Color="#DA373C"/>
    <SolidColorBrush x:Key="Success" Color="#23A55A"/>

    <Style x:Key="CardCheck" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="cardBd" Background="{DynamicResource CardBg}" BorderBrush="{DynamicResource CardBorder}" BorderThickness="1.5" CornerRadius="10" Padding="6,8">
              <Grid>
                <Border x:Name="chkBadge" Width="16" Height="16" CornerRadius="4" BorderThickness="1.5" BorderBrush="{DynamicResource BadgeBorder}" Background="Transparent" HorizontalAlignment="Right" VerticalAlignment="Top">
                  <Path x:Name="checkMark" Data="M3,7.5 L6.5,11 L12,4" Stroke="#FFFFFF" StrokeThickness="2" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" Visibility="Collapsed" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Border>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="0,4,0,0"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="cardBd" Property="BorderBrush" Value="#5865F2"/>
                <Setter TargetName="cardBd" Property="Background" Value="#35373C"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="cardBd" Property="BorderBrush" Value="#5865F2"/>
                <Setter TargetName="cardBd" Property="Background" Value="{DynamicResource CardCheckedBg}"/>
                <Setter TargetName="chkBadge" Property="Background" Value="#5865F2"/>
                <Setter TargetName="chkBadge" Property="BorderBrush" Value="#5865F2"/>
                <Setter TargetName="checkMark" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="cardBd" Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="BtnBase" TargetType="Button">
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Height" Value="38"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="bd" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="BtnPrimary" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="#5865F2"/><Setter Property="BorderBrush" Value="#4752C4"/>
    </Style>
    <Style x:Key="BtnDanger" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="#DA373C"/><Setter Property="BorderBrush" Value="#BA2F33"/>
    </Style>
    <Style x:Key="BtnGhost" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="#2B2D31"/><Setter Property="BorderBrush" Value="#383A40"/>
    </Style>
    <Style x:Key="BtnWin" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="#949BA4"/>
      <Setter Property="Padding" Value="6,0"/><Setter Property="Height" Value="26"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="5" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="#35373C"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Border Name="MainBorder" Background="{DynamicResource WindowBg}" BorderBrush="#313338" BorderThickness="1" CornerRadius="18">
    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="44"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>

      <Border Grid.Row="0" Name="TitleBar" Background="#18191C" CornerRadius="18,18,0,0">
        <Grid Margin="16,0,10,0">
          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <TextBlock Name="txtTitle" Text="Discord Phoenix" Foreground="#F2F3F5" FontSize="13" FontWeight="SemiBold" VerticalAlignment="Center"/>
          <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
            <Button Name="btnTheme" Style="{StaticResource BtnWin}" Margin="0,0,4,0" Width="30" Content="T"/>
            <Button Name="btnLang" Style="{StaticResource BtnWin}" Content="TH" Margin="0,0,4,0"/>
            <Button Name="btnMin" Style="{StaticResource BtnWin}" Content="-" Margin="0,0,2,0" Width="28"/>
            <Button Name="btnClose" Style="{StaticResource BtnWin}" Content="X" Width="28"/>
          </StackPanel>
        </Grid>
      </Border>

      <Grid Grid.Row="1" Margin="22,16,22,6">
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Image Name="imgLogo" Width="46" Height="46" RenderOptions.BitmapScalingMode="HighQuality" VerticalAlignment="Center"/>
        <StackPanel Grid.Column="1" Margin="14,0,0,0" VerticalAlignment="Center">
          <TextBlock Name="lblTitle" Text="Discord Phoenix — 12 Variants" Foreground="{DynamicResource TextPrimary}" FontSize="19" FontWeight="Bold"/>
          <TextBlock Name="lblSubtitle" Text="" Foreground="{DynamicResource TextMuted}" FontSize="11" Margin="0,3,0,0"/>
        </StackPanel>
      </Grid>

      <Border Grid.Row="2" Margin="22,4,22,10">
        <UniformGrid Rows="1" Columns="12">
__CARDS__
        </UniformGrid>
      </Border>

      <Grid Grid.Row="3" Margin="22,0,22,8">
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <TextBlock Name="lblRoot" Text="Install folder" Foreground="{DynamicResource TextMuted}" FontSize="11" VerticalAlignment="Center" Margin="0,0,8,0"/>
        <TextBox Name="txtRoot" Grid.Column="1" Height="30" Background="{DynamicResource CardBg}" Foreground="{DynamicResource TextPrimary}" BorderBrush="{DynamicResource CardBorder}" BorderThickness="1" Padding="8,4" FontSize="11" VerticalContentAlignment="Center"/>
        <Button Name="btnBrowse" Grid.Column="2" Style="{StaticResource BtnGhost}" Content="..." Width="70" Height="30" Margin="8,0,0,0"/>
      </Grid>

      <Grid Grid.Row="4" Margin="22,0,22,8">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <StackPanel Orientation="Horizontal">
          <Button Name="btnInstall" Style="{StaticResource BtnPrimary}" Content="Install" Width="180"/>
          <Button Name="btnUninstall" Style="{StaticResource BtnDanger}" Content="Uninstall" Width="150" Margin="8,0,0,0"/>
          <Button Name="btnOpen" Style="{StaticResource BtnGhost}" Content="Open folder" Width="120" Margin="8,0,0,0"/>
        </StackPanel>
        <TextBlock Name="lblStatus" Grid.Column="1" Text="" Foreground="{DynamicResource TextMuted}" FontSize="12" VerticalAlignment="Center" Margin="12,0,0,0"/>
      </Grid>

      <StackPanel Grid.Row="5" Margin="22,0,22,8">
        <ProgressBar Name="pb" Height="5" Background="{DynamicResource PbTrack}" Foreground="{DynamicResource Accent}" BorderThickness="0" Value="0" Maximum="100"/>
        <TextBlock Name="lblDisk" Text="" Foreground="{DynamicResource TextMuted}" FontSize="10" Margin="0,4,0,0"/>
      </StackPanel>

      <Border Grid.Row="6" Name="BorderLog" Background="{DynamicResource LogBg}" BorderBrush="{DynamicResource LogBorder}" BorderThickness="1" CornerRadius="10" Margin="22,0,22,18">
        <Grid>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
          <TextBlock Name="lblLog" Text="Log" Foreground="{DynamicResource TextMuted}" FontSize="11" FontWeight="SemiBold" Margin="12,8,0,4"/>
          <TextBox Name="txtLog" Grid.Row="1" IsReadOnly="True" Background="Transparent" Foreground="{DynamicResource LogFg}" BorderThickness="0" FontFamily="Consolas, monospace" FontSize="11" Padding="12,0,12,8" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" TextWrapping="Wrap"/>
        </Grid>
      </Border>
    </Grid>
  </Border>
</Window>
'@

    $xaml = $xaml.Replace('__CARDS__', $cards)
    $reader = New-Object System.Xml.XmlNodeReader ([xml]$xaml)
    $window = [System.Windows.Markup.XamlReader]::Load($reader)

    $MainBorder = $window.FindName('MainBorder')
    $TitleBar = $window.FindName('TitleBar')
    $txtTitle = $window.FindName('txtTitle')
    $btnTheme = $window.FindName('btnTheme')
    $btnLang = $window.FindName('btnLang')
    $btnMin = $window.FindName('btnMin')
    $btnClose = $window.FindName('btnClose')
    $imgLogo = $window.FindName('imgLogo')
    $lblTitle = $window.FindName('lblTitle')
    $lblSubtitle = $window.FindName('lblSubtitle')
    $lblRoot = $window.FindName('lblRoot')
    $txtRoot = $window.FindName('txtRoot')
    $btnBrowse = $window.FindName('btnBrowse')
    $btnInstall = $window.FindName('btnInstall')
    $btnUninstall = $window.FindName('btnUninstall')
    $btnOpen = $window.FindName('btnOpen')
    $lblStatus = $window.FindName('lblStatus')
    $pb = $window.FindName('pb')
    $lblDisk = $window.FindName('lblDisk')
    $lblLog = $window.FindName('lblLog')
    $BorderLog = $window.FindName('BorderLog')
    $txtLog = $window.FindName('txtLog')

    $CurrentLang = 'TH'
    $CurrentTheme = 'Dark'
    $script:Running = $false
    $script:Sync = $null
    $script:Ps = $null
    $script:Rs = $null
    $script:Handle = $null
    $script:Timer = $null

    $BrushConverter = New-Object System.Windows.Media.BrushConverter
    function Get-Brush($hex) { return $BrushConverter.ConvertFromString($hex) }

    function Get-IconBmp([string]$slug) {
        $b64 = $IconB64[$slug]
        if (-not $b64) { return $null }
        try {
            $bytes = [Convert]::FromBase64String($b64)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
            $bmp.BeginInit(); $bmp.StreamSource = $ms; $bmp.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad; $bmp.EndInit(); $bmp.Freeze()
            return $bmp
        } catch { return $null }
    }

    $cardMap = @{}
    foreach ($v in $Variants) {
        $chk = $window.FindName('chk_' + $v.Slug)
        $img = $window.FindName('img_' + $v.Slug)
        $st = $window.FindName('st_' + $v.Slug)
        $cardMap[$v.Slug] = @{ Check = $chk; Status = $st; Variant = $v }
        $bmp = Get-IconBmp $v.Slug
        if ($bmp) { $img.Source = $bmp }
        try { [System.Windows.Automation.AutomationProperties]::SetName($chk, $v.Short) } catch {}
        $chk.Add_Click({
            param($sender, $e)
            $slug = $sender.Tag
            $vv = $Variants | Where-Object { $_.Slug -eq $slug } | Select-Object -First 1
            if ($vv -and $vv.Main -and (-not $sender.IsChecked)) { $sender.IsChecked = $true }
        })
    }

    $imgLogo.Source = Get-IconBmp 'phoenix'
    $txtRoot.Text = if ($Root) { $Root } else { Get-DefaultRoot }
    $cardMap['phoenix'].Check.IsChecked = $true

    function Update-Status {
        $L = $Lang[$CurrentLang]
        foreach ($slug in $cardMap.Keys) {
            $c = $cardMap[$slug]
            $v = $c.Variant
            if ($v.Main) {
                $c.Status.Text = $L.Main
                $c.Status.Foreground = Get-Brush '#23A55A'
            } else {
                $installed = Test-Path (Join-Path (Join-Path $txtRoot.Text $v.Slug) 'launcher.cmd')
                if ($installed) { $c.Status.Text = $L.Installed; $c.Status.Foreground = Get-Brush '#23A55A' }
                else { $c.Status.Text = $L.NotInstalled; $c.Status.Foreground = Get-Brush '#949BA4' }
            }
        }
        Update-Disk
    }

    function Update-Disk {
        $L = $Lang[$CurrentLang]
        $n = 0
        foreach ($slug in $cardMap.Keys) {
            $c = $cardMap[$slug]
            if ($c.Check.IsChecked -and -not $c.Variant.Main) { $n++ }
        }
        $gb = [math]::Round($n * 0.65, 1)
        $lblDisk.Text = [string]::Format($L.Disk, $gb)
    }

    function Update-Theme {
        $dark = ($CurrentTheme -eq 'Dark')
        $pairs = @{
            WindowBg = $(if ($dark) {'#111214'} else {'#F5F6F8'})
            PanelBg = $(if ($dark) {'#1E1F22'} else {'#FFFFFF'})
            CardBg = $(if ($dark) {'#2B2D31'} else {'#FFFFFF'})
            CardBorder = $(if ($dark) {'#383A40'} else {'#D1D4D7'})
            CardCheckedBg = $(if ($dark) {'#292C44'} else {'#E0E3FA'})
            BadgeBorder = $(if ($dark) {'#4E5058'} else {'#949BA4'})
            TextPrimary = $(if ($dark) {'#F2F3F5'} else {'#2E3338'})
            TextMuted = $(if ($dark) {'#949BA4'} else {'#5C6067'})
            LogBg = $(if ($dark) {'#0B0C0E'} else {'#F8F9FA'})
            LogBorder = $(if ($dark) {'#383A40'} else {'#D1D4D7'})
            LogFg = $(if ($dark) {'#DBDEE1'} else {'#2E3338'})
            PbTrack = $(if ($dark) {'#2B2D31'} else {'#E3E5E8'})
        }
        foreach ($k in $pairs.Keys) { $window.Resources[$k] = Get-Brush $pairs[$k] }
        $MainBorder.Background = Get-Brush $pairs.WindowBg
        $TitleBar.Background = Get-Brush $(if ($dark) {'#18191C'} else {'#F2F3F5'})
        $txtTitle.Foreground = Get-Brush $pairs.TextPrimary
        $btnTheme.Foreground = Get-Brush $pairs.TextMuted
        $btnLang.Foreground = Get-Brush $pairs.TextMuted
        $btnMin.Foreground = Get-Brush $pairs.TextMuted
        $btnClose.Foreground = Get-Brush $pairs.TextMuted
        $lblRoot.Foreground = Get-Brush $pairs.TextMuted
        $lblLog.Foreground = Get-Brush $pairs.TextMuted
        $lblStatus.Foreground = Get-Brush $pairs.TextMuted
        $lblDisk.Foreground = Get-Brush $pairs.TextMuted
        $txtRoot.Background = Get-Brush $pairs.CardBg
        $txtRoot.Foreground = Get-Brush $pairs.TextPrimary
        $txtRoot.BorderBrush = Get-Brush $pairs.CardBorder
        $BorderLog.Background = Get-Brush $pairs.LogBg
        $BorderLog.BorderBrush = Get-Brush $pairs.LogBorder
        $txtLog.Foreground = Get-Brush $pairs.LogFg
    }

    function Update-Language {
        $L = $Lang[$CurrentLang]
        $lblTitle.Text = $L.Title
        $lblSubtitle.Text = $L.Subtitle
        $lblRoot.Text = $L.Root
        $btnInstall.Content = $L.Install
        $btnUninstall.Content = $L.Uninstall
        $btnOpen.Content = $L.Open
        $lblLog.Text = $L.Log
        $btnLang.Content = $L.LangBtn
        $btnBrowse.Content = '...'
        if (-not $script:Running) { $lblStatus.Text = $L.Ready }
        $btnTheme.ToolTip = if ($CurrentTheme -eq 'Dark') { $L.ThemeDark } else { $L.ThemeLight }
        Update-Status
    }

    function Get-Selection {
        $out = @()
        foreach ($slug in $cardMap.Keys) {
            if ($cardMap[$slug].Check.IsChecked) { $out += $slug }
        }
        return $out
    }

    function Set-UiEnabled([bool]$en) {
        foreach ($slug in $cardMap.Keys) { $cardMap[$slug].Check.IsEnabled = $en }
        $btnInstall.IsEnabled = $en
        $btnUninstall.IsEnabled = $en
        $btnBrowse.IsEnabled = $en
        $btnOpen.IsEnabled = $en
        $btnTheme.IsEnabled = $en
        $btnLang.IsEnabled = $en
    }

    function Start-Engine([string]$action) {
        if ($script:Running) { return }
        $L = $Lang[$CurrentLang]
        $sel = @(Get-Selection)
        if ($sel.Count -eq 0) {
            $lblStatus.Text = $L.SelectOne
            $lblStatus.Foreground = Get-Brush '#F23F43'
            return
        }
        if (-not (Test-Path $txtRoot.Text)) {
            try { $null = New-Item -ItemType Directory -Path $txtRoot.Text -Force } catch {
                $lblStatus.Text = [string]::Format($L.Error, $_.Exception.Message); return
            }
        }
        if ($action -eq 'Uninstall' -and -not $sel.Where({$_ -ne 'phoenix'})) {
            $lblStatus.Text = $L.SelectOne; return
        }
        $script:Running = $true
        Set-UiEnabled $false
        $pb.Value = 0
        $lblStatus.Text = $L.Working
        $lblStatus.Foreground = Get-Brush '#949BA4'
        $txtLog.AppendText("[$([DateTime]::Now.ToString('HH:mm:ss'))] $($L.Working)`r`n")

        $sync = [hashtable]::Synchronized(@{
            Root = $txtRoot.Text
            Action = $action
            Slugs = $sel
            Variants = $Variants
            Lang = $L
            Logs = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
            Done = $false
            Error = $null
            Progress = 0
            Total = 0
            PatcherCs = $PatcherCs
            ScriptRoot = $PSScriptRoot
            BaseChecked = $false
            SkipExclusions = $false
        })
        $script:Sync = $sync

        $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
        $script:Rs = [runspacefactory]::CreateRunspace($iss)
        $script:Rs.ApartmentState = [System.Threading.ApartmentState]::MTA
        $script:Rs.Open()
        $script:Ps = [PowerShell]::Create()
        $script:Ps.Runspace = $script:Rs
        $null = $script:Ps.AddScript($EngineBlock.ToString()).AddParameter('sync', $sync)
        $script:Handle = $script:Ps.BeginInvoke()

        $script:Timer.Start()
    }

    $script:Timer = New-Object System.Windows.Threading.DispatcherTimer
    $script:Timer.Interval = [TimeSpan]::FromMilliseconds(120)
    $script:Timer.Add_Tick({
        if (-not $script:Sync) { return }
        while ($script:Sync.Logs.Count -gt 0) {
            $entry = $script:Sync.Logs[0]
            $script:Sync.Logs.RemoveAt(0)
            $txtLog.AppendText($entry + "`r`n")
            $txtLog.ScrollToEnd()
        }
        if ($script:Sync.Total -gt 0) {
            $pb.Value = [math]::Min(100, ($script:Sync.Progress / $script:Sync.Total) * 100)
        }
        if ($script:Sync.Done -or $script:Handle.IsCompleted) {
            while ($script:Sync.Logs.Count -gt 0) {
                $entry = $script:Sync.Logs[0]
                $script:Sync.Logs.RemoveAt(0)
                $txtLog.AppendText($entry + "`r`n")
            }
            $script:Timer.Stop()
            $pb.Value = 100
            $L = $Lang[$CurrentLang]
            if ($script:Sync.Error) {
                $lblStatus.Text = [string]::Format($L.Error, $script:Sync.Error)
                $lblStatus.Foreground = Get-Brush '#F23F43'
            } else {
                $lblStatus.Text = if ($script:Sync.Action -eq 'Install') { $L.InstallDone } else { $L.UninstallDone }
                $lblStatus.Foreground = Get-Brush '#23A55A'
            }
            $script:Running = $false
            Set-UiEnabled $true
            $script:Sync = $null
            try { $script:Ps.EndInvoke($script:Handle); $script:Ps.Dispose(); $script:Rs.Close(); $script:Rs.Dispose() } catch {}
            Update-Status
        }
    })

    $TitleBar.Add_MouseLeftButtonDown({ $window.DragMove() })
    $btnMin.Add_Click({ $window.WindowState = 'Minimized' })
    $btnClose.Add_Click({ $window.Close() })
    $window.Add_Closed({
        if ($Host.Name -notlike '*ISE*' -and $Host.Name -notlike '*Visual Studio*') {
            [System.Environment]::Exit(0)
        }
    })
    $btnTheme.Add_Click({ if ($CurrentTheme -eq 'Dark') { $CurrentTheme = 'Light' } else { $CurrentTheme = 'Dark' }; Update-Theme })
    $btnLang.Add_Click({ if ($CurrentLang -eq 'TH') { $CurrentLang = 'EN' } else { $CurrentLang = 'TH' }; Update-Language })
    $btnInstall.Add_Click({ Start-Engine 'Install' })
    $btnUninstall.Add_Click({
        $L = $Lang[$CurrentLang]
        $sel = @(Get-Selection | Where-Object { $_ -ne 'phoenix' })
        if ($sel.Count -eq 0) { $lblStatus.Text = $L.SelectOne; return }
        $ans = [System.Windows.MessageBox]::Show($L.ConfirmUninstall, $L.WindowTitle, 'YesNo', 'Question')
        if ($ans -eq 'Yes') { Start-Engine 'Uninstall' }
    })
    $btnOpen.Add_Click({
        $p = $txtRoot.Text
        if (Test-Path $p) { Start-Process explorer.exe $p } else { $lblStatus.Text = $p }
    })
    $btnBrowse.Add_Click({
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = $Lang[$CurrentLang].BrowseTitle
        if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $txtRoot.Text = $dlg.SelectedPath
            Update-Status
        }
    })
    $txtRoot.Add_TextChanged({ Update-Status })
    foreach ($slug in $cardMap.Keys) { $cardMap[$slug].Check.Add_Click({ Update-Disk }) }

    Update-Theme
    Update-Language
    $window.Add_Loaded({
        $window.WindowState = 'Normal'
        $window.Topmost = $true
        $window.Activate()
        $window.Focus()
    })
    [void]$window.ShowDialog()
}

$sysIssues = @()
if ([Environment]::OSVersion.Version.Major -lt 10) {
    $sysIssues += ("Windows 10 64-bit or newer is required (this PC: " + [Environment]::OSVersion.VersionString + ")")
}
if (-not [Environment]::Is64BitOperatingSystem) {
    $sysIssues += 'A 64-bit version of Windows is required.'
}
if ($PSVersionTable.PSVersion.Major -lt 5) {
    $sysIssues += ('PowerShell 5.1 or newer is required (this PC: ' + $PSVersionTable.PSVersion.ToString() + ')')
}
if ($sysIssues.Count -gt 0) {
    $sysMsg = ($sysIssues -join [Environment]::NewLine)
    if ($Install -or $Uninstall -or $NoGui) { Write-Host $sysMsg -ForegroundColor Red; exit 1 }
    try {
        Add-Type -AssemblyName PresentationFramework
        [System.Windows.MessageBox]::Show($sysMsg, 'Discord Phoenix', 'OK', 'Warning') | Out-Null
    } catch { Write-Host $sysMsg }
    exit 1
}

if ($RemoveBase) {
    if (-not $Root) { $Root = Get-DefaultRoot }
    $sync = [hashtable]::Synchronized(@{
        Root = $Root
        Action = 'RemoveBase'
        Slugs = @()
        Variants = $Variants
        Lang = $Lang['TH']
        Logs = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
        Done = $false
        Error = $null
        Progress = 0
        Total = 0
        PatcherCs = $PatcherCs
        ScriptRoot = $PSScriptRoot
        BaseChecked = $false
        SkipExclusions = $true
    })
    & $EngineBlock $sync
    if ($sync.Error) { exit 1 } else { exit 0 }
}

if ($PrepareBase) {
    if (-not $Root) { $Root = Get-DefaultRoot }
    $sync = [hashtable]::Synchronized(@{
        Root = $Root
        Action = 'PrepareBase'
        Slugs = @()
        Variants = $Variants
        Lang = $Lang['TH']
        Logs = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
        Done = $false
        Error = $null
        Progress = 0
        Total = 0
        PatcherCs = $PatcherCs
        ScriptRoot = $PSScriptRoot
        BaseChecked = $false
        SkipExclusions = [bool]$SkipDefenderExclusion
    })
    & $EngineBlock $sync
    if ($sync.Error) { exit 1 } else { exit 0 }
}

if ($Install -or $Uninstall -or $NoGui) {
    if (-not $Root) { $Root = Get-DefaultRoot }
    $action = if ($Uninstall) { 'Uninstall' } else { 'Install' }
    $slugs = @()
    if ($Uninstall) { $slugs = @($Uninstall) } else { $slugs = @($Install) }
    $slugs = @($slugs | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
    if ($slugs.Count -eq 0) {
        Write-Host 'Usage: -Install slug[,slug] | -Uninstall slug[,slug] [-Root path] [-NoGui]'
        exit 1
    }
    $sync = [hashtable]::Synchronized(@{
        Root = $Root
        Action = $action
        Slugs = $slugs
        Variants = $Variants
        Lang = $Lang['TH']
        Logs = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
        Done = $false
        Error = $null
        Progress = 0
        Total = 0
        PatcherCs = $PatcherCs
        ScriptRoot = $PSScriptRoot
        BaseChecked = $false
        SkipExclusions = [bool]$SkipDefenderExclusion
    })
    & $EngineBlock $sync
    if ($sync.Error) { exit 1 } else { exit 0 }
}

if (-not $LegacyGui) {
    $launcher = Join-Path $env:LOCALAPPDATA 'phwyverysad\launcher.ps1'
    if (-not (Test-Path $launcher)) {
        $launcher = Join-Path $env:TEMP 'lumen-launcher.ps1'
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/phwyverysad/powershell/main/launcher.ps1' -OutFile $launcher -UseBasicParsing -TimeoutSec 60
        } catch {
            Write-Host 'Could not download the Lumen launcher. Opening the legacy installer...' -ForegroundColor Yellow
            $launcher = $null
        }
    }
    if ($launcher -and (Test-Path $launcher)) {
        Start-Process powershell.exe -ArgumentList ("-NoProfile -ExecutionPolicy Bypass -File `"" + $launcher + "`"") -WindowStyle Hidden
        return
    }
}

if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne [System.Threading.ApartmentState]::STA) {
    $t = New-Object System.Threading.Thread([System.Threading.ThreadStart]{ Start-Gui })
    $t.SetApartmentState([System.Threading.ApartmentState]::STA)
    $t.Start()
    $t.Join()
} else {
    [void](Start-Gui)
}
