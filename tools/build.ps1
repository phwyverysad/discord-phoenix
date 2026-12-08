$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

function B64([string]$s) {
    return [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s))
}
function Q([string]$s) {
    return $s.Replace("'", "''")
}

$variants = Get-Content (Join-Path $root 'src\variants.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$vlines = @()
foreach ($v in $variants) {
    $id = if ($v.id) { "'" + (Q $v.id) + "'" } else { '$null' }
    $main = if ($v.main) { '$true' } else { '$false' }
    $vlines += @"
    @{
        Slug = '$(Q $v.slug)'
        Short = '$(Q $v.short)'
        Name = '$(Q $v.name)'
        Sub = (T '$(B64 $v.sub)')
        Hex = '$(Q $v.hex)'
        Main = $main
        Id = $id
    }
"@
}
$vtext = $vlines -join "`r`n"

$lang = Get-Content (Join-Path $root 'src\lang.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$llines = @()
foreach ($code in @('TH','EN')) {
    $obj = $lang.$code
    $lines = @("    $code = @{")
    foreach ($p in $obj.PSObject.Properties) {
        if ($code -eq 'TH') {
            $lines += "        $($p.Name) = (T '$(B64 ([string]$p.Value))')"
        } else {
            $val = ([string]$p.Value).Replace([char]0x2014, '-').Replace([char]0x2022, '-')
            $lines += "        $($p.Name) = '$(Q $val)'"
        }
    }
    $lines += "    }"
    $llines += ($lines -join "`r`n")
}
$ltext = $llines -join "`r`n"

$ilines = @()
foreach ($v in $variants) {
    $png = Join-Path $root ('assets\icons\' + $v.slug + '.png')
    if (-not (Test-Path $png)) { throw "missing icon $png" }
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($png))
    $ilines += "    $($v.slug) = '$b64'"
}
$itext = $ilines -join "`r`n"

$tpl = Get-Content (Join-Path $root 'src\Installer.template.ps1') -Raw -Encoding UTF8
$cs = Get-Content (Join-Path $root 'src\PatchApp.cs') -Raw -Encoding UTF8
$launcherExe = Join-Path $root 'src\PhoenixLaunch.exe'
$launcherSrc = Join-Path $root 'src\Launcher.cs'
if (-not (Test-Path -LiteralPath $launcherExe) -or ((Get-Item -LiteralPath $launcherExe).LastWriteTime -lt (Get-Item -LiteralPath $launcherSrc).LastWriteTime)) {
    $fw = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
    & (Join-Path $fw 'csc.exe') /nologo /target:winexe /out:$launcherExe /r:"$fw\System.dll" $launcherSrc
    if ($LASTEXITCODE -ne 0) { throw 'launcher build failed' }
}
$launcherB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($launcherExe))
$baseIconsPath = Join-Path $root 'src\base-icons.bin'
$baseIconsB64 = ''
if (Test-Path -LiteralPath $baseIconsPath) {
    $baseIconsB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($baseIconsPath))
}
$baseCrashPath = Join-Path $root 'src\base-crash-icons.bin'
$baseCrashB64 = ''
if (Test-Path -LiteralPath $baseCrashPath) {
    $baseCrashB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($baseCrashPath))
}
$locatorsPath = Join-Path $root 'src\locators.seed.json'
$locatorsB64 = ''
if (Test-Path -LiteralPath $locatorsPath) {
    $locatorsB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($locatorsPath))
}

$out = $tpl
$out = $out.Replace('__VARIANTS_PS__', $vtext)
$out = $out.Replace('__LANG_PS__', $ltext)
$out = $out.Replace('__ICONS_PS__', $itext)
$out = $out.Replace('__PATCHER_CS__', $cs)
$out = $out.Replace('__LAUNCHER_B64__', $launcherB64)
$out = $out.Replace('__BASEICONS_B64__', $baseIconsB64)
$out = $out.Replace('__BASECRASH_B64__', $baseCrashB64)
$out = $out.Replace('__LOCATORS_B64__', $locatorsB64)
$out = $out.Replace([char]0x2014, '-')

$dest = Join-Path $root 'install.ps1'
[IO.File]::WriteAllText($dest, $out, (New-Object Text.UTF8Encoding($false)))

# syntax check
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($dest, [ref]$tokens, [ref]$errors)
if ($errors -and $errors.Count -gt 0) {
    $errors | ForEach-Object { Write-Host ("PARSE: " + $_.Message + " at line " + $_.Extent.StartLineNumber) }
    exit 1
}
Write-Host ("built " + $dest + " (" + (Get-Item $dest).Length + " bytes)")
