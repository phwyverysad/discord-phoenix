import io, os, sys

path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'src', 'Installer.template.ps1')
s = open(path, encoding='utf-8').read()

if 'Get-CustomLoader' not in s:
    fn = '''    function Get-CustomLoader {
        $cache = Join-Path $sync.Root '.cache'
        $null = New-Item -ItemType Directory -Path $cache -Force
        $dst = Join-Path $cache 'phoenix-custom.dll'
        if (Test-Path $dst) {
            if ((Get-Item $dst).Length -gt 1MB) { return $dst }
            Remove-Item $dst -Force -ErrorAction SilentlyContinue
        }
        $url = 'https://raw.githubusercontent.com/phwyverysad/discord-phoenix/main/sunbird/phoenix.dll'
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $url -OutFile $dst -UseBasicParsing -TimeoutSec 120
            if ((Get-Item $dst).Length -lt 1MB) { throw 'downloaded loader is too small' }
            return $dst
        } catch {
            Add-ELog ('custom loader: ' + $_.Exception.Message)
            return $null
        }
    }

'''
    s = s.replace('    function Install-One($v) {', fn + '    function Install-One($v) {', 1)

if 'phoenix-custom.dll' in s and "Copy-Item -LiteralPath $custom" not in s:
    old = '''        Add-ELog ($sync.Lang.Copying + ' ' + $v.Short)
        Copy-Tree $baseApp $app
        Copy-Tree $baseSun $sun
'''
    new = '''        Add-ELog ($sync.Lang.Copying + ' ' + $v.Short)
        Copy-Tree $baseApp $app
        Copy-Tree $baseSun $sun

        $custom = Get-CustomLoader
        if ($custom) {
            Copy-Item -LiteralPath $custom -Destination (Join-Path $sun 'phoenix.dll') -Force
            $conf = @('auto_update=false', 'hide_tray=true') -join "`r`n"
            Set-Content -LiteralPath (Join-Path $sun 'launcher.conf') -Value $conf -Encoding ASCII
            Add-ELog $sync.Lang.CustomLoader
        } else {
            Add-ELog $sync.Lang.CustomLoaderMissing
        }
'''
    if old not in s:
        print('MISS Copy-Tree anchor')
    s = s.replace(old, new, 1)

open(path, 'w', encoding='utf-8', newline='\n').write(s)
print('custom loader applied to', path)
