$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$fw = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
$csc = Join-Path $fw 'csc.exe'
$outDir = Join-Path $root 'dist\single'
$work = Join-Path $PSScriptRoot '.build'
$null = New-Item -ItemType Directory -Path $outDir, $work -Force
Add-Type -AssemblyName System.Drawing

$payload = Join-Path $PSScriptRoot 'payload\phoenix.dll.gz'
$dll = Join-Path $root 'sunbird\phoenix.dll'
if (-not (Test-Path $payload) -or ((Get-Item $payload).LastWriteTime -lt (Get-Item $dll).LastWriteTime)) {
    $null = New-Item -ItemType Directory -Path (Split-Path -Parent $payload) -Force
    $in = [IO.File]::OpenRead($dll)
    $out = [IO.File]::Create($payload)
    $gz = New-Object System.IO.Compression.GZipStream -ArgumentList $out, ([System.IO.Compression.CompressionMode]::Compress)
    $in.CopyTo($gz)
    $gz.Dispose()
    $out.Dispose()
    $in.Dispose()
}

$variants = Get-Content (Join-Path $root 'src\variants.json') -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($v in $variants) {
    $slug = [string]$v.slug
    $short = [string]$v.short
    $hex = [string]$v.hex
    $png = Join-Path $root ('assets\icons\' + $slug + '.png')
    if (-not (Test-Path $png)) { throw "missing icon $png" }
    $ico = Join-Path $work ($slug + '.ico')
    $img = [System.Drawing.Image]::FromFile($png)
    $bmp = New-Object System.Drawing.Bitmap($img, 256, 256)
    $icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    $fs = [IO.File]::Create($ico)
    $icon.Save($fs)
    $fs.Close()
    $bmp.Dispose()
    $img.Dispose()

    $variantTxt = Join-Path $work 'variant.txt'
    Set-Content -LiteralPath $variantTxt -Value ($slug + '|' + $short + '|' + $hex) -Encoding ASCII -NoNewline

    $exe = Join-Path $outDir ('Discord' + $short + '-Setup.exe')
    & $csc /nologo /target:winexe /out:$exe /win32icon:$ico `
        /r:"$fw\System.dll" /r:"$fw\System.Windows.Forms.dll" /r:"$fw\System.Drawing.dll" `
        /resource:"$root\install.ps1",DiscordInstall.ps1 `
        /resource:"$payload",SunbirdLoader.dll.gz `
        /resource:"$root\base\DiscordPhoenixSetup.exe",DiscordPhoenixBase.exe `
        /resource:"$variantTxt",Variant.txt `
        "$root\single\SingleSetup.cs"
    if ($LASTEXITCODE -ne 0) { throw "csc failed for $slug" }
    Write-Host ("built " + $exe)
}

Write-Host ""
Write-Host ("OUTPUT DIR: " + $outDir)
Get-ChildItem -LiteralPath $outDir -Filter "*.exe" | Sort-Object Name | ForEach-Object { Write-Host ("OUTPUT: " + $_.FullName) }
