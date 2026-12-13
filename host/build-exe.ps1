<#
    Builds DiscordPhoenixSetup.exe: compiles host/DiscordPhoenixHost.cs with the
    inbox .NET Framework csc, embeds DiscordPhoenix.GUI.ps1 as a manifest
    resource, and stamps the wheel icon (icon.png) + app.manifest.

    Usage: powershell -NoProfile -ExecutionPolicy Bypass -File .\host\build-exe.ps1
#>
param(
    [string]$Script = (Join-Path $PSScriptRoot '..\DiscordPhoenix.GUI.ps1'),
    [string]$IconPng = (Join-Path $PSScriptRoot '..\icon.png'),
    [string]$Output = (Join-Path $PSScriptRoot '..\DiscordPhoenixSetup.exe')
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

# --- icon.png -> multi-size .ico (PNG-compressed entries) ---
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile($IconPng)
$side = [Math]::Min($src.Width, $src.Height)
$x0 = [int](($src.Width - $side) / 2); $y0 = [int](($src.Height - $side) / 2)
$crop = New-Object System.Drawing.Bitmap $side, $side, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($crop)
$g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $side, $side)), (New-Object System.Drawing.Rectangle($x0, $y0, $side, $side)), [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose(); $src.Dispose()

$sizes = @(256, 128, 64, 48, 32, 16)
$entries = @()
foreach ($s in $sizes) {
    $bmp = New-Object System.Drawing.Bitmap $s, $s, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bg = [System.Drawing.Graphics]::FromImage($bmp)
    $bg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $bg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $bg.DrawImage($crop, 0, 0, $s, $s)
    $bg.Dispose()
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    $entries += ,$ms.ToArray()
    $ms.Dispose()
}
$crop.Dispose()

$icoPath = Join-Path $env:TEMP 'DiscordPhoenix.ico'
$fs = [IO.File]::Create($icoPath)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $bw.Write([byte]($sizes[$i] % 256)); $bw.Write([byte]($sizes[$i] % 256)); $bw.Write([byte]0); $bw.Write([byte]0)
    $bw.Write([uint16]1); $bw.Write([uint16]32)
    $bw.Write([uint32]$entries[$i].Length); $bw.Write([uint32]$offset)
    $offset += $entries[$i].Length
}
foreach ($e in $entries) { $bw.Write($e) }
$bw.Close(); $fs.Close()

# --- compile the host ---
$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc)) { throw "csc.exe not found: $csc" }
$sma = Get-ChildItem 'C:\Windows\Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation' -Recurse -Filter 'System.Management.Automation.dll' |
    Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
if (-not $sma) { throw 'System.Management.Automation.dll (Windows PowerShell 5.1) not found in GAC' }
$winForms = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Windows.Forms.dll'

& $csc /nologo /target:winexe /platform:x64 /optimize /win32icon:$icoPath `
    "/win32manifest:$PSScriptRoot\app.manifest" `
    "/resource:$Script,PhxScript" "/out:$Output" `
    "/reference:$sma" "/reference:$winForms" "$PSScriptRoot\DiscordPhoenixHost.cs"
if ($LASTEXITCODE -ne 0) { throw "csc failed with exit code $LASTEXITCODE" }
Write-Host ("Built $Output ($((Get-Item -LiteralPath $Output).Length) bytes)")
