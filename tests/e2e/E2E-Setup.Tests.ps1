<#
    End-to-end tests for DiscordPhoenix.GUI.ps1 (the single-file installer).

    Covers, in order:
      Static   - one file parses, engine + GUI both embedded, manifest/variants/icons present,
                 hidden -NoGui switches still dispatched, no external launcher dependency
      Base     - clean-slate download + extract + install of the Discord Phoenix base (real)
      Payload  - every release asset/mirror reachable, hashes match, extract layer works (zip/gzip/binary/zip-slip)
      Gui      - real mouse clicks on the WPF window: language, search, root path, folder picker,
                 log dialog, minimize/restore, all 12 cards selected, Install, per-variant
                 verification, launch all 12, uninstall one variant via the GUI and install it back
      Restore  - base deleted then restored from an existing variant without re-downloading 261 MB
      Report   - totals + failure list from the persisted results

    The Gui phase clicks the real WPF window (cards are Borders with no UIA peer, so it uses
    user32 mouse input at screen coordinates). Do not move the mouse or lock the screen while
    it runs; do not run other installers at the same time.

    Usage:
        powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\e2e\E2E-Setup.Tests.ps1 -Stage All
        powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\e2e\E2E-Setup.Tests.ps1 -Stage Static
        powershell -NoProfile -ExecutionPolicy Bypass -Command "& .\tests\e2e\E2E-Setup.Tests.ps1 -Stage Static,Payload"
#>
param(
    [string]$Setup = (Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'DiscordPhoenix.GUI.ps1'),
    [string]$RepoRoot = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
    [string]$Root = (Join-Path $env:LOCALAPPDATA 'Phoenix12E2E'),
    [ValidateSet('All', 'Static', 'Payload', 'Base', 'Gui', 'Restore', 'Report')]
    [string[]]$Stage = @('All'),
    [switch]$ForceCleanBase,
    [int]$InstallTimeoutMin = 120,
    [int]$LaunchTimeoutSec = 75,
    [string]$ResultsDir = (Join-Path $PSScriptRoot 'results')
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$OutputEncoding = [System.Text.Encoding]::UTF8

# ---------------------------------------------------------------- infrastructure

$script:Results = New-Object System.Collections.ArrayList
$script:Failures = New-Object System.Collections.ArrayList
$runId = Get-Date -Format 'yyyyMMdd-HHmmss'
$null = New-Item -ItemType Directory -Path $ResultsDir -Force
$script:ResultsFile = Join-Path $ResultsDir ('e2e-' + $runId + '.jsonl')
$script:ConsoleLog = Join-Path $ResultsDir ('e2e-' + $runId + '.log')

function Log([string]$Message, [string]$Color = 'Gray') {
    $line = '[' + (Get-Date -Format 'HH:mm:ss') + '] ' + $Message
    Write-Host $line -ForegroundColor $Color
    try { Add-Content -LiteralPath $script:ConsoleLog -Value $line -Encoding UTF8 } catch {}
}

function Add-Result([string]$StageName, [string]$Name, [bool]$Pass, [string]$Detail = '') {
    $row = [pscustomobject]@{
        time   = (Get-Date -Format 'o')
        stage  = $StageName
        name   = $Name
        pass   = $Pass
        detail = $Detail
    }
    [void]$script:Results.Add($row)
    if (-not $Pass) { [void]$script:Failures.Add($row) }
    try { Add-Content -LiteralPath $script:ResultsFile -Value ($row | ConvertTo-Json -Compress) -Encoding UTF8 } catch {}
    $head = if ($Pass) { 'PASS' } else { 'FAIL' }
    $color = if ($Pass) { 'Green' } else { 'Red' }
    $suffix = if ($Detail) { ' ' + $Detail } else { '' }
    Write-Host ("  $head  $Name$suffix") -ForegroundColor $color
}

function Check([string]$StageName, [string]$Name, [bool]$Condition, [string]$Detail = '') {
    Add-Result $StageName $Name ([bool]$Condition) $Detail
}

function Wait-Until([scriptblock]$Condition, [int]$TimeoutSec, [string]$What = 'condition', [int]$IntervalMs = 1000) {
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $deadline) {
        try { $value = & $Condition } catch { $value = $null }
        if ($value) { return $value }
        Start-Sleep -Milliseconds $IntervalMs
    }
    Log ("timeout waiting for $What ($TimeoutSec s)") 'Yellow'
    return $null
}

function Get-FreeSpaceGB([string]$Path) {
    try {
        $full = [IO.Path]::GetFullPath($Path)
        $drive = [IO.Path]::GetPathRoot($full)
        $d = New-Object System.IO.DriveInfo($drive)
        return [Math]::Round($d.AvailableFreeSpace / 1GB, 1)
    } catch { return -1 }
}

function Stop-DiscordProcesses {
    Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -in @('Discord', 'Discord Phoenix Crash Handler', 'sunbird') } |
        ForEach-Object { try { Stop-Process -Id $_.Id -Force -ErrorAction Stop } catch {} }
    Start-Sleep -Milliseconds 500
}

function Remove-Tree([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $empty = Join-Path $env:TEMP ('e2e-empty-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $empty -Force
    try { & robocopy.exe $empty $Path /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null } catch {}
    Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt 8; $i++) {
        if (-not (Test-Path -LiteralPath $Path)) { return }
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
    }
}

# 502 MB clients x 24 searches: a PowerShell byte loop is far too slow, so the
# search runs in C# (streamed, ~1 s per file).
if (-not ('E2EBin' -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.IO;
public static class E2EBin {
    public static bool ContainsAscii(string path, string needle) {
        byte[] n = System.Text.Encoding.ASCII.GetBytes(needle);
        if (n.Length == 0) return true;
        int chunk = 1 << 20;
        using (var fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite, chunk, FileOptions.SequentialScan)) {
            byte[] buf = new byte[chunk + n.Length];
            int carry = 0;
            int read;
            while ((read = fs.Read(buf, carry, chunk)) > 0) {
                int total = carry + read;
                int limit = total - n.Length;
                for (int i = 0; i <= limit; i++) {
                    if (buf[i] != n[0]) continue;
                    int j = 1;
                    while (j < n.Length && buf[i + j] == n[j]) j++;
                    if (j == n.Length) return true;
                }
                carry = Math.Min(n.Length - 1, total);
                if (carry > 0) Array.Copy(buf, total - carry, buf, 0, carry);
            }
        }
        return false;
    }
}
"@
}

function Test-BinaryContains([string]$Path, [string]$Ascii) {
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    return [E2EBin]::ContainsAscii($Path, $Ascii)
}

# ---------------------------------------------------------------- UI Automation

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$UIA = [System.Windows.Automation.AutomationElement]
$Scope = [System.Windows.Automation.TreeScope]

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class E2EIcons {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern uint ExtractIconEx(string file, int index, IntPtr[] big, IntPtr[] small, uint count);
}
"@

function Find-Window([int]$ProcessId, [string]$NameLike, [int]$TimeoutSec = 45) {
    $cond = New-Object System.Windows.Automation.PropertyCondition($UIA::ProcessIdProperty, $ProcessId)
    return Wait-Until {
        $wins = $UIA::RootElement.FindAll($Scope::Children, $cond)
        foreach ($w in $wins) {
            if (-not $NameLike -or $w.Current.Name -like $NameLike) { return $w }
        }
        return $null
    } $TimeoutSec ("window pid=$ProcessId name=$NameLike")
}

function Find-ById($Parent, [string]$AutomationId, [int]$TimeoutSec = 15) {
    $cond = New-Object System.Windows.Automation.PropertyCondition($UIA::AutomationIdProperty, $AutomationId)
    return Wait-Until { $Parent.FindFirst($Scope::Descendants, $cond) } $TimeoutSec ("element #$AutomationId")
}

function Find-ByCondition($Parent, $Condition, [int]$TimeoutSec = 15) {
    return Wait-Until { $Parent.FindFirst($Scope::Descendants, $Condition) } $TimeoutSec 'element'
}

# Native Win32 dialogs (MessageBox, FolderBrowserDialog) have class #32770 and are
# owned by the app window (see Find-ChildDialog for the in-window lookup).
function Find-NativeDialog([int]$ProcessId, [int]$TimeoutSec = 20) {
    $cond = New-Object System.Windows.Automation.AndCondition(
        (New-Object System.Windows.Automation.PropertyCondition($UIA::ProcessIdProperty, $ProcessId)),
        (New-Object System.Windows.Automation.PropertyCondition($UIA::ClassNameProperty, '#32770')))
    return Wait-Until {
        $null = $null
        $UIA::RootElement.FindFirst($Scope::Children, $cond)
    } $TimeoutSec 'native dialog'
}

function Get-ElementText($Element) {
    if (-not $Element) { return '' }
    try { return [string]$Element.Current.Name } catch { return '' }
}

function Get-ValueText($Element) {
    if (-not $Element) { return '' }
    try {
        $vp = $Element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern)
        return [string]$vp.Current.Value
    } catch { return '' }
}

function Set-ValueText($Element, [string]$Value) {
    $vp = $Element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern)
    $vp.SetValue($Value)
}

function Invoke-Element($Element) {
    $pattern = $Element.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
    $pattern.Invoke()
}

function Get-IconHue([string]$File) {
    if (-not (Test-Path -LiteralPath $File)) { return $null }
    $big = New-Object IntPtr[] 1
    $small = New-Object IntPtr[] 1
    $null = [E2EIcons]::ExtractIconEx($File, 0, $big, $small, 1)
    if ($big[0] -eq [IntPtr]::Zero) { return $null }
    $icon = [System.Drawing.Icon]::FromHandle($big[0])
    $bmp = $icon.ToBitmap()
    try {
        $best = $null
        $bestSat = -1.0
        for ($y = 0; $y -lt $bmp.Height; $y++) {
            for ($x = 0; $x -lt $bmp.Width; $x++) {
                $c = $bmp.GetPixel($x, $y)
                if ($c.A -lt 200) { continue }
                $mx = [Math]::Max($c.R, [Math]::Max($c.G, $c.B))
                $mn = [Math]::Min($c.R, [Math]::Min($c.G, $c.B))
                $sat = if ($mx -gt 0) { ($mx - $mn) / [double]$mx } else { 0 }
                if ($sat -gt $bestSat) { $bestSat = $sat; $best = $c }
            }
        }
        if (-not $best) { return $null }
        return $best.GetHue()
    } finally { $bmp.Dispose() }
}

function Get-HueDistance([double]$A, [double]$B) {
    $d = [Math]::Abs($A - $B)
    if ($d -gt 180) { $d = 360 - $d }
    return $d
}

# Dialog buttons are not always ControlType.Button: the Win32 folder picker exposes
# its OK/Cancel as Panes (ids 1/2). Match anything by id/name, then invoke or click.
function Invoke-DialogElement($Element) {
    try { Invoke-Element $Element; return $true } catch {}
    try {
        $legacy = $Element.GetCurrentPattern([System.Windows.Automation.LegacyIAccessiblePattern]::Pattern)
        $legacy.DoDefaultAction()
        return $true
    } catch {}
    $r = Get-Rect $Element
    if ($r) { Invoke-RealClick ($r.X + $r.Width / 2) ($r.Y + $r.Height / 2); return $true }
    return $false
}

function Click-DialogButton($Dialog, [string[]]$IdPriority, [string[]]$NamePriority) {
    $all = $Dialog.FindAll($Scope::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
    $list = @()
    foreach ($b in $all) { $list += $b }
    foreach ($id in $IdPriority) {
        $hit = $list | Where-Object { $_.Current.AutomationId -eq $id } | Select-Object -First 1
        if ($hit) { return (Invoke-DialogElement $hit) }
    }
    foreach ($name in $NamePriority) {
        $hit = $list | Where-Object { $_.Current.Name -like $name -and $_.Current.ClassName -eq 'Button' } | Select-Object -First 1
        if ($hit) { return (Invoke-DialogElement $hit) }
    }
    foreach ($name in $NamePriority) {
        $hit = $list | Where-Object { $_.Current.Name -like $name } | Select-Object -First 1
        if ($hit) { return (Invoke-DialogElement $hit) }
    }
    return $false
}

# ---------------------------------------------------------------- project model

$script:Variants = @()
$script:Manifest = @()

function Get-VariantList {
    $variantsJson = Join-Path $RepoRoot 'src\variants.json'
    if (Test-Path -LiteralPath $variantsJson) {
        # PS 5.1 ConvertFrom-Json returns the JSON array as one object; bind it first.
        $parsed = Get-Content -LiteralPath $variantsJson -Raw -Encoding UTF8 | ConvertFrom-Json
        return @($parsed)
    }
    return @(
        [pscustomobject]@{ slug = 'phoenix'; short = 'Phoenix'; hex = 'FF7A00'; id = 'com.discord.phoenix001' }
        [pscustomobject]@{ slug = 'titan'; short = 'Titan'; hex = 'FF0000'; id = 'com.discord.phoenix002' }
        [pscustomobject]@{ slug = 'hydra'; short = 'Hydra'; hex = '800000'; id = 'com.discord.phoenix003' }
        [pscustomobject]@{ slug = 'valkyrie'; short = 'Valkyrie'; hex = 'FFFF00'; id = 'com.discord.phoenix004' }
        [pscustomobject]@{ slug = 'atlas'; short = 'Atlas'; hex = '0000FF'; id = 'com.discord.phoenix005' }
        [pscustomobject]@{ slug = 'griffin'; short = 'Griffin'; hex = '808000'; id = 'com.discord.phoenix006' }
        [pscustomobject]@{ slug = 'orion'; short = 'Orion'; hex = '000080'; id = 'com.discord.phoenix007' }
        [pscustomobject]@{ slug = 'kraken'; short = 'Kraken'; hex = '008080'; id = 'com.discord.phoenix008' }
        [pscustomobject]@{ slug = 'genesis'; short = 'Genesis'; hex = '00FF00'; id = 'com.discord.phoenix009' }
        [pscustomobject]@{ slug = 'cerberus'; short = 'Cerberus'; hex = '008000'; id = 'com.discord.phoenix010' }
        [pscustomobject]@{ slug = 'helios'; short = 'Helios'; hex = '00FFFF'; id = 'com.discord.phoenix011' }
        [pscustomobject]@{ slug = 'chronos'; short = 'Chronos'; hex = '800080'; id = 'com.discord.phoenix012' }
    )
}

# Pull $PayloadManifest out of the shipped file (the values users actually get).
function Get-ManifestRows {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Setup, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) { return @() }
    $assign = $ast.FindAll({
            param($n)
            $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
            $n.Left.Extent.Text -eq '$PayloadManifest'
        }, $true) | Select-Object -First 1
    if (-not $assign) { return @() }
    $PayloadCacheDir = Join-Path $env:TEMP 'DiscordPhoenixPayload'
    $script:PayloadCacheDir = $PayloadCacheDir
    $code = '$PayloadManifest = ' + $assign.Right.Extent.Text + "`n" + '$PayloadManifest'
    $rows = & ([scriptblock]::Create($code))
    return @($rows)
}

# Pull Expand-PayloadFile out of the shipped file and evaluate it in this scope.
function Import-PayloadFunctions {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Setup, [ref]$tokens, [ref]$errors)
    # The shipped functions log through Add-ELog; provide a silent stub here.
    if (-not (Get-Command Add-ELog -ErrorAction SilentlyContinue)) {
        Invoke-Expression 'function global:Add-ELog { param($Message) }'
    }
    $wanted = @('Expand-PayloadFile', 'Test-FileHash', 'Get-PayloadFile', 'Ensure-Aria2', 'Invoke-AriaDownload')
    foreach ($name in $wanted) {
        $fn = $ast.FindAll({
                param($n)
                $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name
            }, $true) | Select-Object -First 1
        if ($fn) {
            # Define the real function (header + body) at global scope so stage
            # functions can call it exactly as the shipped engine does.
            $text = [regex]::Replace($fn.Extent.Text, '^\s*function\s+([A-Za-z0-9_\-]+)', 'function global:$1')
            Invoke-Expression $text
        }
    }
    return (@('Expand-PayloadFile', 'Test-FileHash') | Where-Object { Get-Command $_ -ErrorAction SilentlyContinue }).Count -eq 2
}

function Get-BasePaths {
    return @{
        Base       = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix'
        BaseApp    = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app'
        BaseExe    = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\Discord.exe'
        Aumid      = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\aumid.txt'
        Sunbird    = Join-Path $env:LOCALAPPDATA 'Sunbird'
        Launchers  = Join-Path $env:LOCALAPPDATA 'phwyverysad\launchers'
        Desktop    = [Environment]::GetFolderPath('Desktop')
        StartMenu  = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
    }
}

function Get-VariantPaths([string]$Slug) {
    $vroot = Join-Path $Root $Slug
    return @{
        Root       = $vroot
        App        = Join-Path $vroot 'Local\DiscordPhoenix\app'
        Exe        = Join-Path $vroot 'Local\DiscordPhoenix\app\Discord.exe'
        Crash      = Join-Path $vroot 'Local\DiscordPhoenix\app\Discord Phoenix Crash Handler.exe'
        Local      = Join-Path $vroot 'Local'
        Roaming    = Join-Path $vroot 'Roaming'
        Sunbird    = Join-Path $vroot 'Local\Sunbird\sunbird.exe'
        RuntimeConf= Join-Path $vroot 'Local\DiscordPhoenix\sunbird\launcher.conf'
        LauncherCmd= Join-Path $vroot 'launcher.cmd'
        ModsCmd    = Join-Path $vroot 'launcher-mods.cmd'
    }
}

# ---------------------------------------------------------------- stage: static

function Invoke-StaticStage {
    Log '=== Stage: Static' 'Cyan'
    $stage = 'Static'

    Check $stage 'setup file exists' (Test-Path -LiteralPath $Setup) $Setup
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($Setup, [ref]$tokens, [ref]$errors)
    Check $stage 'PowerShell parser reports 0 errors' (@($errors).Count -eq 0) ('errors=' + @($errors).Count)

    $text = Get-Content -LiteralPath $Setup -Raw -Encoding UTF8
    Check $stage 'one file ships: the old setup script is gone' (-not (Test-Path -LiteralPath (Join-Path $RepoRoot 'Setup-DiscordPhoenix.ps1')))
    Check $stage 'WPF interface embedded (window + cards + sidebar)' (($text -match 'x:Name="InstallBtn"') -and ($text -match 'x:Name="CardsGrid"') -and ($text -match 'function New-Card'))
    Check $stage 'engine driver runs the engine in a runspace' (($text -match 'CreateRunspace') -and ($text -match '\$sync\.Logs') -and ($text -match '\$script:Timer'))
    Check $stage 'engine payload embedded (base+patching+uninstall)' (($text -match 'function Ensure-Base') -and ($text -match 'function Install-One') -and ($text -match 'function Uninstall-One'))
    Check $stage 'hidden switches stay dispatched headlessly' (($text -match '\$NoGui') -and ($text -match 'PrepareBase') -and ($text -match 'RemoveBase') -and ($text -match '\$action = if \(\$Uninstall\)'))
    Check $stage 'cards expose automation ids for real-click tests' ($text -match "SetAutomationId\(\`$name, 'card_'")
    Check $stage 'installed variants are detected from the disk (not remembered)' (($text -match 'function Get-InstalledSlugs') -and ($text -match 'Test-Installed \$p\.Variant \$RootBox\.Text') -and ($text -match "'Local\\DiscordPhoenix\\app\\Discord\.exe'"))
    Check $stage 'install folder is auto-scanned on open and on focus' (($text -match 'function Select-InstalledRoot') -and ($text -match 'function Get-RootCandidates') -and ($text -match '\$Window\.Add_Activated'))
    Check $stage 'uninstall confirmation is a custom WPF sheet' (($text -match 'function Show-ConfirmUninstall') -and ($text -match "'ConfirmUninstallDialog'") -and ($text -match "'ConfirmGoBtn'") -and ($text -match "'ConfirmCancelBtn'"))
    Check $stage 'modals blur the dashboard behind them' (($text -match 'Windows\.Media\.Effects\.BlurEffect') -and ($text -match 'function Show-LogBackdrop') -and ($text -match 'function Hide-LogBackdrop'))
    Check $stage 'install and uninstall open the log window by themselves' ($text -match "(?s)function Start-Engine.*?Show-LogDialog")
    Check $stage 'GUI is embedded (no external Lumen launcher download)' (-not ($text -match 'raw\.githubusercontent\.com/phwyverysad/powershell'))
    Check $stage 'payload manifest present' ($text -match '\$PayloadManifest = @\(')
    Check $stage 'Get-PayloadFile implemented' ($text -match 'function Get-PayloadFile')
    Check $stage 'Expand-PayloadFile implemented' ($text -match 'function Expand-PayloadFile')
    Check $stage 'icon/AppID patcher embedded' (($text -match 'class PhoenixPatcher') -and ($text -match 'ApplyGate'))
    Check $stage 'window hider embedded' ($text -match 'class WindowHider')
    Check $stage 'native launcher embedded' ($text -match '\$LauncherExeB64')

    $script:Variants = @(Get-VariantList)
    Check $stage '12 variants defined' ($script:Variants.Count -eq 12) ('count=' + $script:Variants.Count)

    $missingSlug = @()
    foreach ($v in $script:Variants) {
        if ($text -notmatch [regex]::Escape("'" + $v.slug + "'")) { $missingSlug += $v.slug }
    }
    Check $stage 'every variant slug is embedded' ($missingSlug.Count -eq 0) ($missingSlug -join ',')

    $script:Manifest = @(Get-ManifestRows)
    Check $stage 'payload manifest has 6 assets' ($script:Manifest.Count -eq 6) ('count=' + $script:Manifest.Count)
    $badRows = @()
    foreach ($row in $script:Manifest) {
        $isHash = ([string]$row.Sha256) -match '^[0-9A-Fa-f]{64}$'
        $hasUrl = @($row.Urls).Count -gt 0
        $hasKind = $row.Kind -in @('Binary', 'Zip', 'Gzip', 'SetupExe')
        if (-not ($isHash -and $hasUrl -and $hasKind)) { $badRows += $row.Name }
    }
    Check $stage 'every manifest row has hash + urls + kind' ($badRows.Count -eq 0) ($badRows -join ',')

    $icons = [regex]::Matches($text, '(?m)^\s+(phoenix|titan|hydra|valkyrie|atlas|griffin|orion|kraken|genesis|cerberus|helios|chronos) = ''[A-Za-z0-9+/=]{100,}''')
    Check $stage '12 embedded icon payloads' ($icons.Count -eq 12) ('count=' + $icons.Count)

    $thumb = ([string]$script:Manifest[2].Sha256) -eq '99AD256DFF7A22E513B7C015E840338E3DAE870741C6DB2848259089462528F8'
    Check $stage 'base client payload is pinned to the known build' $thumb
}

# ---------------------------------------------------------------- stage: base

function Invoke-BaseStage {
    Log '=== Stage: Base (clean download + extract + install)' 'Cyan'
    $stage = 'Base'
    $paths = Get-BasePaths

    $free = Get-FreeSpaceGB $env:LOCALAPPDATA
    Check $stage 'at least 15 GB free on the system drive' ($free -ge 15) ('free=' + $free + ' GB')
    if ($free -lt 15) { return }

    Stop-DiscordProcesses

    if ($ForceCleanBase) {
        Log 'removing the base, Sunbird, aria2c and cached payloads to force real downloads'
        Stop-DiscordProcesses
        Remove-Tree $paths.Base
        Remove-Tree $paths.Sunbird
        Remove-Item -LiteralPath (Join-Path $env:LOCALAPPDATA 'phwyverysad\aria2c.exe') -Force -ErrorAction SilentlyContinue
        foreach ($f in @(
                (Join-Path $env:TEMP 'windows-x64-setup.exe'),
                (Join-Path $env:TEMP 'DiscordPhoenixSetup.exe'),
                (Join-Path $env:TEMP 'DiscordPhoenixPayload')
            )) { Remove-Tree $f }
    }

    $hadBase = Test-Path -LiteralPath $paths.BaseExe
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Log ('running: -NoGui -PrepareBase -Root "' + $Root + '"')
    $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Setup -NoGui -PrepareBase -Root $Root 2>&1
    $code = $LASTEXITCODE
    $sw.Stop()
    foreach ($line in $output) { Log ('  base> ' + $line) 'DarkGray' }

    Check $stage 'base installer exit code 0' ($code -eq 0) ('code=' + $code)
    Check $stage 'base Discord.exe installed' (Test-Path -LiteralPath $paths.BaseExe)
    Check $stage 'base aumid marker patched' ((Test-Path $paths.Aumid) -and ((Get-Content -LiteralPath $paths.Aumid -Raw).Trim() -eq 'com.discord.phoenixbse'))
    Check $stage 'base app has no leftover setup-hold file' (-not (Test-Path -LiteralPath ($paths.BaseExe + '.setup-hold')))
    Check $stage 'base shortcuts cleaned up' (-not (Test-Path -LiteralPath (Join-Path $paths.Desktop 'Discord Phoenix.lnk')))
    Check $stage 'base setup engine removed from the app folder' (-not (Test-Path -LiteralPath (Join-Path $paths.BaseApp 'DiscordPhoenixSetup.exe')))
    Check $stage 'AMD AGS library installed' ((Test-Path -LiteralPath (Join-Path $paths.BaseApp 'amd_ags_x64.dll')) -and
        ((Get-Item -LiteralPath (Join-Path $paths.BaseApp 'amd_ags_x64.dll')).Length -gt 100000))
    Check $stage 'Sunbird injector installed' ((Test-Path -LiteralPath (Join-Path $paths.Sunbird 'sunbird.exe')) -and
        ((Get-Item -LiteralPath (Join-Path $paths.Sunbird 'sunbird.exe')).Length -gt 400000))
    Check $stage 'Sunbird loader installed' ((Test-Path -LiteralPath (Join-Path $paths.Sunbird 'phoenix.dll')) -and
        ((Get-Item -LiteralPath (Join-Path $paths.Sunbird 'phoenix.dll')).Length -gt 20MB))
    $conf = Join-Path $paths.Sunbird 'launcher.conf'
    Check $stage 'Sunbird config hides the tray icon' ((Test-Path $conf) -and ((Get-Content -LiteralPath $conf -Raw) -match 'hide_tray=true'))
    $runtimeConf = Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\sunbird\launcher.conf'
    Check $stage 'Sunbird runtime is marked onboarded' ((Test-Path $runtimeConf) -and ((Get-Content -LiteralPath $runtimeConf -Raw) -match 'onboarded=true'))

    $stillRunning = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
            $_.ExecutablePath -and $_.ExecutablePath.StartsWith($paths.Base, [StringComparison]::OrdinalIgnoreCase)
        })
    Check $stage 'no base process left running' ($stillRunning.Count -eq 0) ('count=' + $stillRunning.Count)

    $downloaded = $false
    if (-not $hadBase) { $downloaded = ($sw.Elapsed.TotalSeconds -gt 20) }
    Log ('base prepared in ' + [Math]::Round($sw.Elapsed.TotalSeconds) + 's (fresh download: ' + (-not $hadBase) + ')')
    Check $stage 'base preparation time recorded' ($sw.Elapsed.TotalSeconds -gt 1) (('{0} s' -f [Math]::Round($sw.Elapsed.TotalSeconds)))
}

# ---------------------------------------------------------------- stage: payload

function Invoke-PayloadStage {
    Log '=== Stage: Payload (assets, hashes, extraction)' 'Cyan'
    $stage = 'Payload'

    if ($script:Manifest.Count -eq 0) { $script:Manifest = @(Get-ManifestRows) }
    Check $stage 'manifest readable for testing' ($script:Manifest.Count -eq 6)

    # Base short-circuits when the base install already exists, so assets it
    # would normally fetch (aria2c, the AMD library) may not be in the cache
    # yet. Pull anything missing through the shipped download path first.
    $dlImported = Import-PayloadFunctions
    $global:PayloadManifest = $script:Manifest
    if ($dlImported -and (Get-Command Get-PayloadFile -ErrorAction SilentlyContinue)) {
        foreach ($row in $script:Manifest) {
            $local0 = [string]$row.CachePath
            $need = $true
            if (Test-Path -LiteralPath $local0) {
                if (-not $row.Sha256) { $need = $false }
                else {
                    try { $need = -not ((Get-FileHash -LiteralPath $local0 -Algorithm SHA256).Hash.ToUpper() -eq ([string]$row.Sha256).ToUpper()) } catch { $need = $true }
                }
            }
            if ($need) {
                Log ('  payload: fetching missing ' + $row.Name)
                try { $null = Get-PayloadFile ([string]$row.Name) } catch { Log ('  payload fetch failed: ' + $row.Name + ' ' + $_.Exception.Message) 'Yellow' }
            }
        }
    }

    # Every asset must be on disk (produced by the real download path in Base) and match its hash.
    foreach ($row in $script:Manifest) {
        $local = [string]$row.CachePath
        $exists = Test-Path -LiteralPath $local
        $hashOk = $false
        if ($exists) {
            $hashOk = ((Get-FileHash -LiteralPath $local -Algorithm SHA256).Hash.ToUpper() -eq ([string]$row.Sha256).ToUpper())
        }
        Check $stage ('downloaded: ' + $row.Name) ($exists -and $hashOk) ('bytes=' + $(if ($exists) { (Get-Item -LiteralPath $local).Length } else { 0 }))
        if ($row.Size -gt 0 -and $exists) {
            Check $stage ('size matches: ' + $row.Name) ((Get-Item -LiteralPath $local).Length -eq [int64]$row.Size)
        }
    }

    # Every published mirror must answer.
    $ProgressPreference = 'SilentlyContinue'
    foreach ($row in $script:Manifest) {
        foreach ($u in @($row.Urls)) {
            $ok = $false
            $detail = ''
            try {
                $req = [System.Net.HttpWebRequest]::Create($u)
                $req.Method = 'HEAD'
                $req.UserAgent = 'Mozilla/5.0'
                $req.Timeout = 30000
                $req.AllowAutoRedirect = $true
                $resp = $req.GetResponse()
                $ok = ([int]$resp.StatusCode -ge 200 -and [int]$resp.StatusCode -lt 400)
                $detail = ('HTTP ' + [int]$resp.StatusCode)
                $len = 0
                try { $len = [int64]$resp.Headers['Content-Length'] } catch {}
                $resp.Close()
                if ($ok -and [int64]$row.Size -gt 0 -and $len -gt 0 -and $len -ne [int64]$row.Size) {
                    $ok = $false
                    $detail += ' length=' + $len
                }
            } catch {
                $detail = $_.Exception.Message
            }
            Check $stage ('mirror reachable: ' + $row.Name + ' -> ' + $u) $ok $detail
        }
    }

    # Extraction layer against synthetic archives.
    $imported = Import-PayloadFunctions
    Check $stage 'extraction functions importable from the shipped file' $imported

    if ($imported) {
        $work = Join-Path $env:TEMP ('e2e-payload-' + [guid]::NewGuid().ToString('N'))
        $allowed = Join-Path $work 'allowed'
        $null = New-Item -ItemType Directory -Path $allowed -Force
        try {
            $zipSrc = Join-Path $work 'src'
            $null = New-Item -ItemType Directory -Path $zipSrc -Force
            Set-Content -LiteralPath (Join-Path $zipSrc 'inner.txt') -Value 'zip-payload' -Encoding ASCII
            $zipPath = Join-Path $work 'sample.zip'
            Compress-Archive -Path (Join-Path $zipSrc 'inner.txt') -DestinationPath $zipPath -Force
            $script:PayloadManifest = @(
                @{ Name = 'e2e-sample.zip'; Kind = 'Zip'; Size = 0; Sha256 = ''; Urls = @(); CachePath = $zipPath }
                @{ Name = 'e2e-sample.gz'; Kind = 'Gzip'; Size = 0; Sha256 = ''; Urls = @(); CachePath = (Join-Path $work 'sample.gz') }
                @{ Name = 'e2e-sample.bin'; Kind = 'Binary'; Size = 0; Sha256 = ''; Urls = @(); CachePath = (Join-Path $work 'sample.bin') }
            )
            $global:PayloadManifest = $script:PayloadManifest
            $fs = [IO.File]::Create((Join-Path $work 'sample.gz'))
            $gz = New-Object System.IO.Compression.GZipStream($fs, [System.IO.Compression.CompressionMode]::Compress)
            $bytes = [Text.Encoding]::ASCII.GetBytes('gzip-payload')
            $gz.Write($bytes, 0, $bytes.Length)
            $gz.Dispose()
            $fs.Dispose()
            [IO.File]::WriteAllBytes((Join-Path $work 'sample.bin'), $bytes)

            $null = Expand-PayloadFile -Name 'e2e-sample.zip' -Destination (Join-Path $allowed 'outzip') -AllowedRoot $allowed
            Check $stage 'extract zip' ((Get-Content -LiteralPath (Join-Path $allowed 'outzip\inner.txt') -Raw).Trim() -eq 'zip-payload')

            $null = Expand-PayloadFile -Name 'e2e-sample.gz' -Destination (Join-Path $allowed 'out.txt') -AllowedRoot $allowed
            Check $stage 'decompress gzip' ((Get-Content -LiteralPath (Join-Path $allowed 'out.txt') -Raw).Trim() -eq 'gzip-payload')

            $null = Expand-PayloadFile -Name 'e2e-sample.bin' -Destination (Join-Path $allowed 'copy.bin') -AllowedRoot $allowed
            Check $stage 'copy binary payload' ((Get-Content -LiteralPath (Join-Path $allowed 'copy.bin') -Raw).Trim() -eq 'gzip-payload')

            # Zip-slip: an entry that escapes the destination must be refused.
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $evil = Join-Path $work 'evil.zip'
            Copy-Item -LiteralPath $zipPath -Destination $evil -Force
            $archive = [System.IO.Compression.ZipFile]::Open($evil, [System.IO.Compression.ZipArchiveMode]::Update)
            $entry = $archive.CreateEntry('../escape.txt')
            $w = New-Object IO.StreamWriter($entry.Open())
            $w.Write('escape')
            $w.Close()
            $archive.Dispose()
            $script:PayloadManifest[0].CachePath = $evil
            $rejected = $false
            try { $null = Expand-PayloadFile -Name 'e2e-sample.zip' -Destination (Join-Path $allowed 'evil') -AllowedRoot $allowed }
            catch { $rejected = $true }
            Check $stage 'zip-slip entry is refused' $rejected
            Check $stage 'zip-slip writes nothing outside the root' (-not (Test-Path -LiteralPath (Join-Path $allowed 'escape.txt')))

            $outside = $false
            try { $null = Expand-PayloadFile -Name 'e2e-sample.zip' -Destination (Join-Path $work 'outside') -AllowedRoot $allowed }
            catch { $outside = $true }
            Check $stage 'destination outside the allowed root is refused' $outside

            # A corrupt cached file must not be trusted by a hash check.
            Check $stage 'hash check rejects a corrupt file' (-not (Test-FileHash (Join-Path $work 'sample.bin') ('0' * 64)))
            Check $stage 'hash check accepts the real file' (Test-FileHash (Join-Path $work 'sample.bin') ((Get-FileHash -LiteralPath (Join-Path $work 'sample.bin') -Algorithm SHA256).Hash))
        } finally {
            Remove-Tree $work
        }
    }
}

# ---------------------------------------------------------------- stage: gui

# Cards are WPF Borders: no UIA peer, no InvokePattern. The only honest way to
# select one is a real mouse click at its screen position, so these helpers use
# user32 directly (window must be visible; do not lock the screen while testing).
if (-not ('E2E.Win' -as [type])) {
    Add-Type -Namespace E2E -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, IntPtr extra);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint attach, uint attachTo, bool fAttach);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();

// SetForegroundWindow is refused unless the caller owns the foreground. Tap ALT
// to release Windows' foreground lock, then retry; finally attach input queues.
public static bool ForceForeground(IntPtr hWnd) {
    ShowWindow(hWnd, 9);              // SW_RESTORE
    BringWindowToTop(hWnd);
    SetForegroundWindow(hWnd);
    if (GetForegroundWindow() == hWnd) return true;
    keybd_event(0x12, 0, 0, UIntPtr.Zero);
    keybd_event(0x12, 0, 2, UIntPtr.Zero);
    SetForegroundWindow(hWnd);
    if (GetForegroundWindow() == hWnd) return true;
    IntPtr fg = GetForegroundWindow();
    uint fgPid;
    uint fgThread = GetWindowThreadProcessId(fg, out fgPid);
    uint myThread = GetCurrentThreadId();
    bool attached = false;
    if (fgThread != 0 && fgThread != myThread) attached = AttachThreadInput(myThread, fgThread, true);
    try {
        BringWindowToTop(hWnd);
        SetForegroundWindow(hWnd);
    } finally {
        if (attached) AttachThreadInput(myThread, fgThread, false);
    }
    return GetForegroundWindow() == hWnd;
}
'@
}

function Get-Rect($Element) {
    if (-not $Element) { return $null }
    try {
        $r = $Element.Current.BoundingRectangle
        if ($r.IsEmpty -or $r.Width -le 0 -or $r.Height -le 0) { return $null }
        return $r
    } catch { return $null }
}

function Test-RectInside($Inner, $Outer) {
    if (-not $Inner -or -not $Outer) { return $false }
    return ($Inner.Left -ge $Outer.Left -and $Inner.Right -le $Outer.Right -and
        $Inner.Top -ge $Outer.Top -and $Inner.Bottom -le $Outer.Bottom)
}

function Invoke-RealClick([double]$X, [double]$Y) {
    [void][E2E.Win]::SetCursorPos([int]$X, [int]$Y)
    Start-Sleep -Milliseconds 110
    [E2E.Win]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [E2E.Win]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 320
}

function Set-GuiForeground($Window) {
    $h = [IntPtr]$Window.Current.NativeWindowHandle
    if ([E2E.Win]::ForceForeground($h)) { return $true }
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt 5) {
        Start-Sleep -Milliseconds 200
        if ([E2E.Win]::ForceForeground($h)) { return $true }
    }
    return $false
}

# Close a leftover GUI from an interrupted run: it would steal the real clicks.
function Stop-StrayGui {
    try {
        Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
            Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -and $_.CommandLine -like '*DiscordPhoenix.GUI.ps1*' } |
            ForEach-Object {
                Log ('  closing stray GUI pid=' + $_.ProcessId) 'DarkGray'
                Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
            }
    } catch {}
    Start-Sleep -Milliseconds 500
}

function Get-GuiProcess {
    $argline = '-NoProfile -ExecutionPolicy Bypass -File "' + $Setup + '"'
    $proc = Start-Process powershell.exe -ArgumentList $argline -PassThru
    Log ('started GUI pid=' + $proc.Id)
    return $proc
}

function Get-GuiWindow($Proc) {
    $win = Find-Window $Proc.Id 'Discord Phoenix*' 45
    if ($win) { return $win }
    # The launcher relaunches itself on an STA thread (env-var handoff); in that
    # case the window belongs to the child pid, so adopt whatever process owns it.
    return Wait-Until {
        foreach ($w in $UIA::RootElement.FindAll($Scope::Children, [System.Windows.Automation.Condition]::TrueCondition)) {
            if ($w.Current.Name -like 'Discord Phoenix*') { return $w }
        }
        return $null
    } 15 'gui window by name' 500
}

function Read-GuiStatus($Window) {
    $el = Find-ById $Window 'StatusText' 5
    if (-not $el) { return '' }
    return (Get-ElementText $el).Trim()
}

function Wait-GuiDone($Window, [string]$Kind, [int]$TimeoutSec) {
    $ok = if ($Kind -eq 'uninstall') { '^Uninstall complete|^ถอนการติดตั้งเสร็จสิ้น' } else { '^Install complete|^ติดตั้งเสร็จสิ้น' }
    return Wait-Until {
        $status = Read-GuiStatus $Window
        if ($status -match $ok) { return 'done' }
        if ($status -match '^Error|^ผิดพลาด') { return ('error: ' + $status) }
        return $null
    } $TimeoutSec ('GUI ' + $Kind + ' to finish') 3000
}

function Get-GuiSelectionCount($Window) {
    $el = Find-ById $Window 'SelCountText' 3
    $n = 0
    if ($el -and [int]::TryParse((Get-ElementText $el), [ref]$n)) { return $n }
    return -1
}

# Scroll the card into the list viewport, click it with the real mouse, and
# confirm the selection counter moved the way it should. Cards toggle.
function Set-GuiCardSelected($Window, [string]$Slug, [bool]$On) {
    $before = Get-GuiSelectionCount $Window
    $percents = @(0, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 100)
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        $view = Find-ById $Window 'CardsScroll' 3
        if (-not $view) { return $false }
        $box = $view.Current.BoundingRectangle
        $sp = $null
        try { $sp = $view.GetCurrentPattern([System.Windows.Automation.ScrollPattern]::Pattern) } catch {}
        $where = $null
        foreach ($pct in $percents) {
            if ($sp) { try { $sp.SetScrollPercent(-1, $pct) } catch {}; Start-Sleep -Milliseconds 140 }
            $r = Get-Rect (Find-ById $Window ('card_' + $Slug) 2)
            if (Test-RectInside $r $box) { $where = $r; break }
        }
        if (-not $where) {
            # filtered out of the grid, or the list did not scroll: try the raw rect
            $where = Get-Rect (Find-ById $Window ('card_' + $Slug) 2)
        }
        if (-not $where) { return $false }
        Invoke-RealClick ($where.X + $where.Width / 2) ($where.Y + $where.Height / 2)
        $after = Get-GuiSelectionCount $Window
        if ($On -and $after -eq $before + 1) { return $true }
        if ((-not $On) -and $after -eq $before - 1) { return $true }
        $before = $after
        Log ('  retry click ' + $Slug + ' (selected=' + $after + ')') 'DarkGray'
    }
    return $false
}

# The WPF log dialog and the Win32 MessageBox both live inside the main window's
# automation subtree (they are owned by it), so look there before the desktop.
function Find-ChildDialog($Window, [int]$TimeoutSec = 20) {
    $cls = New-Object System.Windows.Automation.PropertyCondition($UIA::ClassNameProperty, '#32770')
    $dlg = Wait-Until { $Window.FindFirst($Scope::Descendants, $cls) } $TimeoutSec 'native dialog' 300
    if ($dlg) { return $dlg }
    return (Find-NativeDialog $Window.Current.ProcessId 1)
}

# The uninstall confirmation is a WPF window (not a #32770 MessageBox), owned by
# the main window: look under the app tree first, then at the process' top-levels.
function Find-GuiDialog($Window, [string]$AutomationId, [int]$TimeoutSec = 20) {
    $idCond = New-Object System.Windows.Automation.PropertyCondition($UIA::AutomationIdProperty, $AutomationId)
    $hit = Wait-Until { $Window.FindFirst($Scope::Descendants, $idCond) } $TimeoutSec ($AutomationId + ' in app tree') 300
    if ($hit) { return $hit }
    $procId = $Window.Current.ProcessId
    return (Wait-Until {
            $pidCond = New-Object System.Windows.Automation.PropertyCondition($UIA::ProcessIdProperty, $procId)
            $wins = [System.Windows.Automation.AutomationElement]::RootElement.FindAll($Scope::Children, $pidCond)
            foreach ($w in $wins) { if ($w.Current.AutomationId -eq $AutomationId) { return $w } }
            return $null
        } $TimeoutSec ($AutomationId + ' top-level') 300)
}

function Open-GuiLog($Window) {
    Invoke-Element (Find-ById $Window 'OpenLogBtn' 5)
    return (Find-ById $Window 'LogBox' 12)
}

# The log is a read-only TextBox: ValuePattern normally works, TextPattern is the fallback.
function Get-LogText($Window) {
    $box = Find-ById $Window 'LogBox' 12
    if (-not $box) { return '' }
    $text = Get-ValueText $box
    if ($text) { return $text }
    try {
        $tp = $box.GetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern)
        return [string]$tp.DocumentRange.GetText(-1)
    } catch { return '' }
}

function Close-GuiLog($Window) {
    $btn = Find-ById $Window 'LogActionBtn' 5
    if ($btn) { Invoke-Element $btn }
    Start-Sleep -Milliseconds 700
}

function Invoke-GuiSmoke($Window, $Proc) {
    $stage = 'Gui'
    Log '--- GUI: controls, language, search, root path, folder picker, window state'

    $ids = @('RootBox', 'RootLabel', 'BrowseBtn', 'InstallBtn', 'UninstallBtn', 'LangBtn', 'LangText',
        'SearchBox', 'OpenLogBtn', 'StatusText', 'CardsScroll', 'SelCountText', 'CountText',
        'MinBtn', 'MaxBtn', 'CloseBtn')
    $missing = @($ids | Where-Object { -not (Find-ById $Window $_ 3) })
    Check $stage 'gui: every key control is present' ($missing.Count -eq 0) ($missing -join ',')

    Check $stage 'gui: window title names the installer' ((Get-ElementText $Window) -like 'Discord Phoenix*') (Get-ElementText $Window)

    $installBtn = Find-ById $Window 'InstallBtn' 5
    $uninstallBtn = Find-ById $Window 'UninstallBtn' 5
    Check $stage 'gui: both actions start disabled with nothing selected' ((-not $installBtn.Current.IsEnabled) -and (-not $uninstallBtn.Current.IsEnabled))

    Check $stage 'gui: window takes the foreground for real clicks' (Set-GuiForeground $Window)

    # language round trip (default is EN)
    $langTextEl = Find-ById $Window 'LangText' 5
    $rootLabelEl = Find-ById $Window 'RootLabel' 5
    $langBefore = Get-ElementText $langTextEl
    $rootBefore = Get-ElementText $rootLabelEl
    Check $stage 'gui: interface starts in English' (($langBefore -eq 'TH') -and ($rootBefore -eq 'Install folder')) ('lang=' + $langBefore + ' root=' + $rootBefore)
    Invoke-Element (Find-ById $Window 'LangBtn' 5)
    $toTh = Wait-Until { ((Get-ElementText $langTextEl) -eq 'EN') -and ((Get-ElementText $rootLabelEl) -ne 'Install folder') } 15 'switch to TH' 250
    Check $stage 'gui: language button switches EN -> TH' ([bool]$toTh) ('lang=' + (Get-ElementText $langTextEl) + ' root=' + (Get-ElementText $rootLabelEl))
    Invoke-Element (Find-ById $Window 'LangBtn' 5)
    $backEn = Wait-Until { (Get-ElementText $rootLabelEl) -eq 'Install folder' } 15 'switch back to EN' 250
    Check $stage 'gui: language button switches back TH -> EN' ([bool]$backEn) ('root=' + (Get-ElementText $rootLabelEl))

    # search filter rebuilds the grid
    $search = Find-ById $Window 'SearchBox' 5
    $vp = $search.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern)
    $countEl = Find-ById $Window 'CountText' 5
    $vp.SetValue('chronos')
    $narrowed = Wait-Until { (Get-ElementText $countEl) -eq '1 items' } 15 'search narrows' 250
    $onlyCard = Find-ById $Window 'card_chronos' 5
    $otherCard = Find-ById $Window 'card_titan' 2
    Check $stage 'gui: search narrows the grid to one card' ($narrowed -and $onlyCard -and (-not $otherCard)) ('count=' + (Get-ElementText $countEl))
    $vp.SetValue('')
    $restored = Wait-Until { (Get-ElementText $countEl) -eq '12 items' } 15 'search clears' 250
    Check $stage 'gui: clearing the search restores all 12 cards' ([bool]$restored) ('count=' + (Get-ElementText $countEl))

    # install folder picker: typed path is read back, native dialog can cancel
    $rootBox = Find-ById $Window 'RootBox' 5
    Set-ValueText $rootBox $Root
    Start-Sleep -Milliseconds 1000
    Check $stage 'gui: install folder accepts a typed path' ((Get-ValueText (Find-ById $Window 'RootBox' 5)) -eq $Root)

    Invoke-Element (Find-ById $Window 'BrowseBtn' 5)
    $picked = Find-ChildDialog $Window 20
    Check $stage 'gui: browse opens a folder picker' ($null -ne $picked) $(if ($picked) { $picked.Current.Name } else { 'no dialog' })
    if ($picked) {
        $clicked = Click-DialogButton $picked @('2') @('Cancel', 'ยกเลิก')
        Start-Sleep -Milliseconds 900
        Check $stage 'gui: folder picker cancels cleanly' ($clicked -and $null -eq (Find-ChildDialog $Window 2))
    }

    # base is installed: the download button must be collapsed
    $prep = Find-ById $Window 'PrepareBtn' 5
    Check $stage 'gui: download-base button is hidden when the base is ready' ($null -eq (Get-Rect $prep))

    # log dialog opens with the empty-state hint and closes again
    $emptyText = ''
    if (Open-GuiLog $Window) { $emptyText = Get-LogText $Window }
    Check $stage 'gui: log dialog opens with the empty-state hint' ($emptyText -match 'No log entries yet|ยังไม่มีบันทึก') ('text=' + $emptyText)
    Close-GuiLog $Window

    # minimize + restore through the caption buttons
    $wp = $Window.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern)
    $h = [IntPtr]$Window.Current.NativeWindowHandle
    Invoke-Element (Find-ById $Window 'MinBtn' 5)
    Start-Sleep -Milliseconds 900
    Check $stage 'gui: minimize button minimizes' ([E2E.Win]::IsIconic($h))
    [void][E2E.Win]::ShowWindow($h, 9)
    Start-Sleep -Milliseconds 900
    Check $stage 'gui: window restores' (-not [E2E.Win]::IsIconic($h))
    Check $stage 'gui: window reports a normal state after restore' ($wp.Current.WindowVisualState -eq [System.Windows.Automation.WindowVisualState]::Normal)
}

function Invoke-GuiInstall($Window, $Proc) {
    $stage = 'Gui'
    $rootBox = Find-ById $Window 'RootBox' 5
    if ((Get-ValueText $rootBox) -ne $Root) { Set-ValueText $rootBox $Root; Start-Sleep -Milliseconds 1000 }
    [void](Set-GuiForeground $Window)

    Log '--- GUI: selecting all 12 cards with real mouse clicks'
    $badCards = @()
    foreach ($v in $script:Variants) {
        if (-not (Set-GuiCardSelected $Window $v.slug $true)) { $badCards += $v.slug }
    }
    $count = Get-GuiSelectionCount $Window
    Check $stage 'gui: all 12 variant cards select on click' (($badCards.Count -eq 0) -and ($count -eq 12)) ('bad=' + ($badCards -join ',') + ' selected=' + $count)

    $installBtn = Find-ById $Window 'InstallBtn' 5
    Check $stage 'gui: install button enables once cards are selected' ($installBtn.Current.IsEnabled)

    Log '--- GUI: clicking Install for all 12 (the long part)'
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Invoke-Element $installBtn
    $autoLog = Wait-Until { Find-ById $Window 'LogBox' 1 } 20 'install log window' 400
    Check $stage 'gui: install brings up the progress log by itself' ([bool]$autoLog)
    $lastBeat = Get-Date
    $result = Wait-Until {
        $status = Read-GuiStatus $Window
        if ($status -match '^Install complete|^ติดตั้งเสร็จสิ้น') { return 'done' }
        if ($status -match '^Error|^ผิดพลาด') { return ('error: ' + $status) }
        if (((Get-Date) - $lastBeat).TotalSeconds -ge 45) {
            $lastBeat = Get-Date
            Log ('  [' + [int]$sw.Elapsed.TotalMinutes + 'm] ' + $status) 'DarkGray'
        }
        return $null
    } ($InstallTimeoutMin * 60) '12 variants to install' 5000
    $sw.Stop()

    Check $stage 'gui: install finishes without an error status' ($result -eq 'done') ([string]$result)
    Log ('install took ' + [Math]::Round($sw.Elapsed.TotalMinutes, 1) + ' min')
    Check $stage 'gui: install finished inside the time budget' ($sw.Elapsed.TotalMinutes -lt $InstallTimeoutMin) (([string][Math]::Round($sw.Elapsed.TotalMinutes, 1)) + ' min')

    $logText = ''
    if (Open-GuiLog $Window) { $logText = Get-LogText $Window }
    Close-GuiLog $Window
    Check $stage 'gui: log shows every progress step through 12/12' ($logText -match 'Progress 12/12') ('log chars=' + $logText.Length)
    Check $stage 'gui: log has no per-variant failure' (-not ($logText -match 'ไม่สำเร็จ|failed to install|install failed')) 
    try { Set-Content -LiteralPath (Join-Path $ResultsDir 'gui-install.log') -Value $logText -Encoding UTF8 } catch {}
}

function Invoke-VariantVerification {
    $stage = 'Gui'
    Log '--- Verifying the 12 installed programs on disk'
    $paths = Get-BasePaths
    $seenIds = @{}
    $badHue = @()
    $badId = @()
    $badShortcut = @()
    $badFiles = @()

    $sh = New-Object -ComObject WScript.Shell
    foreach ($v in $script:Variants) {
        $p = Get-VariantPaths $v.slug
        $need = @($p.Exe, $p.Crash, $p.Sunbird, $p.RuntimeConf, $p.LauncherCmd, $p.ModsCmd)
        $missing = @($need | Where-Object { -not (Test-Path -LiteralPath $_) })
        if ($missing.Count -gt 0) { $badFiles += ($v.slug + ':' + (($missing | ForEach-Object { Split-Path $_ -Leaf }) -join '|')) }
        if (-not (Test-Path -LiteralPath $p.Roaming)) { $badFiles += ($v.slug + ':Roaming') }

        if (Test-Path -LiteralPath $p.Exe) {
            $targetHue = ([System.Drawing.ColorTranslator]::FromHtml('#' + $v.hex)).GetHue()
            $hue = Get-IconHue $p.Exe
            if ($null -eq $hue -or (Get-HueDistance $hue $targetHue) -gt 12) { $badHue += ($v.slug + '=' + [Math]::Round([double]$hue, 1)) }

            $crashHue = Get-IconHue $p.Crash
            if ($null -eq $crashHue -or (Get-HueDistance $crashHue $targetHue) -gt 12) { $badHue += ($v.slug + '-crash=' + [Math]::Round([double]$crashHue, 1)) }

            if (-not (Test-BinaryContains $p.Exe ([string]$v.id))) { $badId += ($v.slug + ':missing-id') }
            if (Test-BinaryContains $p.Exe 'com.discord.libdiscord') { $badId += ($v.slug + ':base-id-left') }
            $seenIds[[string]$v.id] = $true
        }

        $lnkName = 'Discord ' + $v.short + '.lnk'
        $lnk = Join-Path $paths.StartMenu $lnkName
        if (-not (Test-Path -LiteralPath $lnk)) { $badShortcut += ($v.slug + ':no-start-menu') }
        else {
            $sc = $sh.CreateShortcut($lnk)
            if ($sc.TargetPath -notlike '*PhoenixLaunch.exe' -or $sc.Arguments -notlike ('*' + $v.slug + '.ini*')) {
                $badShortcut += ($v.slug + ':bad-target')
            }
        }
        if (-not (Test-Path -LiteralPath (Join-Path $paths.Launchers ($v.slug + '.ini')))) { $badShortcut += ($v.slug + ':no-ini') }

        $launcherCmd = Get-Content -LiteralPath $p.LauncherCmd -Raw -ErrorAction SilentlyContinue
        if ($launcherCmd -notmatch 'LOCALAPPDATA=%~dp0Local' -or $launcherCmd -notmatch 'LIBDISCORD_DATA_DIR') {
            $badFiles += ($v.slug + ':launcher-cmd')
        }
    }

    Check $stage 'all 12 programs have every expected file' ($badFiles.Count -eq 0) ($badFiles -join '; ')
    Check $stage 'all 12 icons are painted in the variant colour' ($badHue.Count -eq 0) ($badHue -join '; ')
    Check $stage 'all 12 executables carry their own App ID' ($badId.Count -eq 0) ($badId -join '; ')
    Check $stage '12 unique App IDs' ($seenIds.Keys.Count -eq 12) ('unique=' + $seenIds.Keys.Count)
    Check $stage 'all 12 shortcuts and launcher configs are correct' ($badShortcut.Count -eq 0) ($badShortcut -join '; ')

    $sizes = @()
    foreach ($v in $script:Variants) {
        $p = Get-VariantPaths $v.slug
        if (Test-Path -LiteralPath $p.Exe) { $sizes += (Get-Item -LiteralPath $p.Exe).Length }
    }
    Check $stage 'every variant copied a full Discord build' (($sizes.Count -eq 12) -and (@($sizes | Where-Object { $_ -lt 100MB }).Count -eq 0))
}

function Invoke-VariantLaunch {
    $stage = 'Gui'
    $paths = Get-BasePaths
    $bad = @()
    $badTime = @()

    foreach ($v in $script:Variants) {
        $p = Get-VariantPaths $v.slug
        $exe = $p.Exe
        if (-not (Test-Path -LiteralPath $exe)) { $bad += ($v.slug + ':no-exe'); continue }
        Stop-DiscordProcesses
        $lnk = Join-Path $paths.StartMenu ('Discord ' + $v.short + '.lnk')
        $sw = [Diagnostics.Stopwatch]::StartNew()
        Start-Process -FilePath $lnk
        $proc = Wait-Until {
            Get-Process -ErrorAction SilentlyContinue | Where-Object {
                try { $_.Path -eq $exe -and $_.MainWindowHandle -ne 0 } catch { $false }
            } | Select-Object -First 1
        } $LaunchTimeoutSec ($v.slug + ' window') 250
        $sw.Stop()

        if (-not $proc) { $bad += ($v.slug + ':window-timeout'); continue }
        if ($sw.Elapsed.TotalSeconds -gt 45) { $badTime += ($v.slug + '=' + [Math]::Round($sw.Elapsed.TotalSeconds, 1) + 's') }

        $windowTitle = ''
        try { $windowTitle = $proc.MainWindowTitle } catch {}
        if (-not $windowTitle) { $bad += ($v.slug + ':no-window-title') }

        Log ('  ' + $v.short + ' opened in ' + [Math]::Round($sw.Elapsed.TotalSeconds, 1) + 's | title=' + $windowTitle) 'DarkGray'
        Stop-DiscordProcesses
        Start-Sleep -Milliseconds 400
    }

    Check $stage 'all 12 programs open their own window' ($bad.Count -eq 0) ($bad -join '; ')
    Check $stage 'all 12 open within 45 s' ($badTime.Count -eq 0) ($badTime -join '; ')

    # Two variants at once: separate windows, separate processes.
    Stop-DiscordProcesses
    $a = Get-VariantPaths 'phoenix'
    $b = Get-VariantPaths 'titan'
    Start-Process -FilePath (Join-Path $paths.StartMenu 'Discord Phoenix.lnk')
    Start-Sleep -Seconds 2
    Start-Process -FilePath (Join-Path $paths.StartMenu 'Discord Titan.lnk')
    $both = Wait-Until {
        $pa = Get-Process -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -eq $a.Exe -and $_.MainWindowHandle -ne 0 } catch { $false } } | Select-Object -First 1
        $pb = Get-Process -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -eq $b.Exe -and $_.MainWindowHandle -ne 0 } catch { $false } } | Select-Object -First 1
        if ($pa -and $pb) { return $true }
        return $null
    } $LaunchTimeoutSec 'two variants side by side'
    Check $stage 'two variants run side by side' ([bool]$both)
    Stop-DiscordProcesses
}

function Invoke-GuiUninstall($Window) {
    $stage = 'Gui'
    $paths = Get-BasePaths
    $slug = 'chronos'
    $v = $script:Variants | Where-Object { $_.slug -eq $slug } | Select-Object -First 1
    $p = Get-VariantPaths $slug
    [void](Set-GuiForeground $Window)

    Log '--- GUI: clearing the selection with real clicks'
    $bad = @()
    foreach ($vv in $script:Variants) {
        if (-not (Set-GuiCardSelected $Window $vv.slug $false)) { $bad += $vv.slug }
    }
    $count = Get-GuiSelectionCount $Window
    Check $stage 'gui: every card deselects on a second click' (($bad.Count -eq 0) -and ($count -eq 0)) ('bad=' + ($bad -join ',') + ' selected=' + $count)

    Log '--- GUI: uninstalling one variant (chronos)'
    Check $stage 'gui: one card can be selected again after clearing' (Set-GuiCardSelected $Window $slug $true)
    $un = Find-ById $Window 'UninstallBtn' 5
    $enabled = Wait-Until { $un.Current.IsEnabled } 10 'uninstall enabled' 300
    Check $stage 'gui: uninstall button enables for an installed variant' ([bool]$enabled)
    if (-not $enabled) { return }
    Invoke-Element $un

    $confirm = Find-GuiDialog $Window 'ConfirmUninstallDialog' 20
    Check $stage 'gui: uninstall asks for confirmation' ($null -ne $confirm)
    if ($confirm) {
        Check $stage 'gui: confirmation is the custom sheet, not a Win32 box' ($confirm.Current.ClassName -notlike '#32770') ('class=' + $confirm.Current.ClassName)
        $nameRow = Find-ById $confirm ('ConfirmName_' + $slug) 2
        Check $stage 'gui: confirmation stays compact without an app list' ($null -eq $nameRow)
        Check $stage 'gui: confirmation offers cancel and remove' (($null -ne (Find-ById $confirm 'ConfirmCancelBtn' 3)) -and ($null -ne (Find-ById $confirm 'ConfirmGoBtn' 3)))
        $go = Find-ById $confirm 'ConfirmGoBtn' 5
        if ($go) { Invoke-Element $go }
        Start-Sleep -Milliseconds 900
    }

    $autoLog = Wait-Until { Find-ById $Window 'LogBox' 1 } 20 'uninstall log window' 400
    Check $stage 'gui: uninstall brings up the progress log by itself' ([bool]$autoLog)

    $done = Wait-GuiDone $Window 'uninstall' 600
    Check $stage 'gui: uninstall reports success' ($done -eq 'done') ([string]$done)
    $gone = Wait-Until { -not (Test-Path -LiteralPath $p.Root) } 120 'variant folder removal' 2000
    Check $stage 'gui: uninstalled variant folder is gone' ([bool]$gone)
    Check $stage 'gui: uninstalled shortcut is gone' (-not (Test-Path -LiteralPath (Join-Path $paths.StartMenu ('Discord ' + $v.short + '.lnk'))))
    Check $stage 'gui: uninstalled launcher config is gone' (-not (Test-Path -LiteralPath (Join-Path $paths.Launchers ($slug + '.ini'))))

    Log '--- GUI: installing one variant back'
    $install = Find-ById $Window 'InstallBtn' 5
    if ($install.Current.IsEnabled) { Invoke-Element $install }
    $back = Wait-GuiDone $Window 'install' 900
    Check $stage 'gui: reinstall after uninstall succeeds' ($back -eq 'done') ([string]$back)
    $restored = Wait-Until { Test-Path -LiteralPath $p.Exe } 120 'reinstalled exe' 2000
    Check $stage 'gui: reinstalled variant is usable again' ([bool]$restored)
}

function Invoke-GuiClose($Window, $Proc) {
    $stage = 'Gui'
    Log '--- GUI: closing the window'
    $btnClose = Find-ById $Window 'CloseBtn' 10
    if ($btnClose) { Invoke-Element $btnClose }
    $exited = Wait-Until { $Proc.HasExited } 30 'gui exit' 400
    Check $stage 'gui: close button exits cleanly' ([bool]$exited)
    if (-not $exited) { try { Stop-Process -Id $Proc.Id -Force -ErrorAction Stop } catch {} }
}

function Invoke-GuiStage {
    Log '=== Stage: Gui (real clicks on the single-file installer)' 'Cyan'
    $stage = 'Gui'
    Stop-StrayGui
    Stop-DiscordProcesses

    $free = Get-FreeSpaceGB $env:LOCALAPPDATA
    Check $stage 'at least 15 GB free for 12 variants' ($free -ge 15) ('free=' + $free + ' GB')
    if ($free -lt 15) { return }

    if (-not (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\Discord.exe'))) {
        Add-Result $stage 'base must exist before the GUI install' $false 'run the Base stage first'
        return
    }
    if (Test-Path -LiteralPath $Root) { Remove-Tree $Root }
    $null = New-Item -ItemType Directory -Path $Root -Force

    $proc = Get-GuiProcess
    $window = $null
    try {
        $window = Get-GuiWindow $proc
        Check $stage 'gui: window opens' ($null -ne $window) ('pid=' + $proc.Id)
        if (-not $window) { return }
        try {
            $owner = Get-Process -Id $window.Current.ProcessId -ErrorAction Stop
            if ($owner -and $owner.Id -ne $proc.Id) {
                Log ('  window belongs to pid=' + $owner.Id + ' (relaunched), adopting it') 'DarkGray'
                $proc = $owner
            }
        } catch {}

        Invoke-GuiSmoke $window $proc
        Invoke-GuiInstall $window $proc
        Invoke-VariantVerification
        Invoke-VariantLaunch
        Invoke-GuiUninstall $window
        Invoke-GuiClose $window $proc
    } finally {
        if ($proc -and -not $proc.HasExited) {
            try { Stop-Process -Id $proc.Id -Force -ErrorAction Stop } catch {}
        }
        Stop-DiscordProcesses
    }

    $installed = @($script:Variants | Where-Object { Test-Path -LiteralPath ((Get-VariantPaths $_.slug).Exe) })
    Check $stage 'gui: all 12 variants stay installed at the end' ($installed.Count -eq 12) ('count=' + $installed.Count)
    Check $stage 'gui: base is still installed at the end' (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'DiscordPhoenix\app\Discord.exe'))
}


# ---------------------------------------------------------------- stage: restore

function Invoke-RestoreStage {
    Log '=== Stage: Restore (base rebuilt from a variant, no re-download)' 'Cyan'
    $stage = 'Restore'
    $paths = Get-BasePaths
    $cacheSetup = Join-Path $env:TEMP 'windows-x64-setup.exe'
    $cachePayload = Join-Path $env:TEMP 'DiscordPhoenixPayload'

    $variantCount = @(Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path (Join-Path $_.FullName 'Local\DiscordPhoenix\app\Discord.exe') }).Count
    if ($variantCount -lt 1) {
        Add-Result $stage 'a variant exists to restore from' $false 'run the Gui stage first'
        return
    }

    Stop-DiscordProcesses
    $setupTimeBefore = $null
    if (Test-Path -LiteralPath $cacheSetup) { $setupTimeBefore = (Get-Item -LiteralPath $cacheSetup).LastWriteTimeUtc }
    $payloadTimeBefore = $null
    if (Test-Path -LiteralPath $cachePayload) { $payloadTimeBefore = (Get-Item -LiteralPath $cachePayload).LastWriteTimeUtc }

    Log 'deleting the base install to force the restore path'
    Remove-Tree $paths.Base
    Check $stage 'base deleted for the restore test' (-not (Test-Path -LiteralPath $paths.BaseExe))

    $sw = [Diagnostics.Stopwatch]::StartNew()
    $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Setup -NoGui -PrepareBase -Root $Root 2>&1
    $code = $LASTEXITCODE
    $sw.Stop()
    foreach ($line in $output) { Log ('  restore> ' + $line) 'DarkGray' }

    Check $stage 'restore exit code 0' ($code -eq 0) ('code=' + $code)
    Check $stage 'base exe restored' (Test-Path -LiteralPath $paths.BaseExe)
    Check $stage 'restored base is patched to the base App ID' ((Test-Path $paths.Aumid) -and
        ((Get-Content -LiteralPath $paths.Aumid -Raw).Trim() -eq 'com.discord.phoenixbse'))
    $setupTimeAfter = $null
    if (Test-Path -LiteralPath $cacheSetup) { $setupTimeAfter = (Get-Item -LiteralPath $cacheSetup).LastWriteTimeUtc }
    Check $stage 'restore did not re-download the setup engine' ($setupTimeBefore -eq $setupTimeAfter)
    Check $stage 'restore finished quickly (variant copy, not network)' ($sw.Elapsed.TotalMinutes -lt 15) (([string][Math]::Round($sw.Elapsed.TotalSeconds)) + ' s')
}

# ---------------------------------------------------------------- stage: report

function Invoke-ReportStage {
    Log '=== Stage: Report' 'Cyan'
    $files = @(Get-ChildItem -LiteralPath $ResultsDir -Filter 'e2e-*.jsonl' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)
    if ($files.Count -eq 0) { Write-Host 'no results found'; return }
    # newest result per (stage, check name) wins, so reruns replace old outcomes
    $latest = @{}
    foreach ($f in $files) {
        foreach ($line in Get-Content -LiteralPath $f.FullName -Encoding UTF8) {
            if (-not $line.Trim()) { continue }
            try { $row = $line | ConvertFrom-Json } catch { continue }
            $latest[[string]$row.stage + '|' + [string]$row.name] = $row
        }
    }
    $all = @($latest.Values | Sort-Object stage, name)
    $stageNames = @($all | Group-Object stage | ForEach-Object { $_.Name })
    $stageRows = @()
    foreach ($name in $stageNames) {
        $stageAll = @($all | Where-Object { $_.stage -eq $name })
        $stageRows += [pscustomobject]@{
            Stage = $name
            Checks = $stageAll.Count
            Passed = @($stageAll | Where-Object { $_.pass }).Count
            Failed = @($stageAll | Where-Object { -not $_.pass }).Count
        }
    }
    Write-Host ''
    $stageRows | Format-Table -AutoSize | Out-String | Write-Host
    $failed = @($all | Where-Object { -not $_.pass })
    Write-Host ('TOTAL: ' + $all.Count + ' checks, ' + $failed.Count + ' failed')
    if ($failed.Count -gt 0) {
        Write-Host 'FAILED CHECKS:' -ForegroundColor Red
        foreach ($f in $failed) { Write-Host ('  [' + $f.stage + '] ' + $f.name + ' ' + $f.detail) -ForegroundColor Red }
        exit 1
    }
    exit 0
}

# ---------------------------------------------------------------- main

if (-not (Test-Path -LiteralPath $Setup)) { throw ('setup file not found: ' + $Setup) }
if ($Stage -contains 'All') { $Stage = @('Static', 'Base', 'Payload', 'Gui', 'Restore', 'Report') }
$script:Variants = @(Get-VariantList)

Log ('E2E run ' + $runId) 'Cyan'
Log ('setup: ' + $Setup)
Log ('root:  ' + $Root)
Log ('stages: ' + ($Stage -join ', '))
Log ('results: ' + $ResultsFile)

foreach ($s in $Stage) {
    switch ($s) {
        'Static' { Invoke-StaticStage }
        'Base' { Invoke-BaseStage }
        'Payload' { Invoke-PayloadStage }
        'Gui' { Invoke-GuiStage }
        'Restore' { Invoke-RestoreStage }
        'Report' { Invoke-ReportStage }
    }
}

$failed = @($script:Results | Where-Object { -not $_.pass })
Write-Host ''
Write-Host ('RESULT: ' + $script:Results.Count + ' checks, ' + $failed.Count + ' failed')
foreach ($f in $failed) { Write-Host ('  FAIL [' + $f.stage + '] ' + $f.name + ' ' + $f.detail) -ForegroundColor Red }
if ($failed.Count -gt 0) { exit 1 }
exit 0