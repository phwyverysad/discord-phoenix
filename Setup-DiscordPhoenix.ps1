<#
    Discord Phoenix - single-file setup (download -> extract -> install)

    One self-contained PowerShell 5.1 file. Copy it to any Windows 10/11 64-bit PC
    and run it (or publish this file and use irm | iex). No repo files are needed
    at runtime: variants, icons, the C# icon/AppID patcher, the native launcher
    and locator seeds are embedded below. Payloads are downloaded from the pinned
    GitHub Release v.0.0.1 of phwyverysad/discord-phoenix, SHA256-verified, cached,
    then extracted/installed by Expand-PayloadFile / Ensure-Base.

    Usage (GUI is the default and only user-facing mode):
        powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-DiscordPhoenix.ps1

    Hidden switches exist for the automated tests (tests/test-base-install.ps1):
        -NoGui -PrepareBase | -Install <slug,...> | -Uninstall <slug,...> -Root <path>
        -RemoveBase -LegacyGui (switches kept compatible with install.ps1)
#>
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
    @{
        Slug = 'phoenix'
        Short = 'Phoenix'
        Name = 'Discord Phoenix'
        Sub = (T '4LiV4Lix4Lin4Lir4Lil4Lix4LiB4Liq4Liy4Lii4Lie4Lil4Lix4LiHIC8g4LmA4LiB4Li04LiU4LmD4Lir4Lih4LmI4Lie4Lij4LmJ4Lit4Lih4Lif4Li14LmA4LiI4Lit4Lij4LmM4LiI4Lix4LiU4LmA4LiV4LmH4Lih')
        Hex = 'FF7A00'
        Main = $false
        Id = 'com.discord.phoenix001'
    }
    @{
        Slug = 'titan'
        Short = 'Titan'
        Name = 'Discord Titan'
        Sub = (T '4LiV4Lix4Lin4LmD4Lir4LiN4LmIIOC4o+C4reC4h+C4o+C4seC4muC4h+C4suC4meC4q+C4meC4seC4geC5geC4peC4sOC5gOC4i+C4tOC4o+C5jOC4n+C5gOC4p+C4reC4o+C5jOC5gOC4ouC4reC4sA==')
        Hex = 'FF0000'
        Main = $false
        Id = 'com.discord.phoenix002'
    }
    @{
        Slug = 'hydra'
        Short = 'Hydra'
        Name = 'Discord Hydra'
        Sub = (T '4LmB4Lii4LiB4Lir4Lil4Liy4Lii4Lir4Lix4LinIOC4o+C4seC4meC4q+C4peC4suC4ouC5guC4m+C4o+C5hOC4n+C4peC5jOC4q+C4o+C4t+C4reC4muC4reC4l+C4nuC4o+C5ieC4reC4oeC4geC4seC4mQ==')
        Hex = '800000'
        Main = $false
        Id = 'com.discord.phoenix003'
    }
    @{
        Slug = 'valkyrie'
        Short = 'Valkyrie'
        Name = 'Discord Valkyrie'
        Sub = (T '4Lij4Lix4LiZ4LmA4Lij4LmH4LinIOC4hOC4peC5iOC4reC4h+C4leC4seC4pyDguJXguK3guJrguKrguJnguK3guIfguYTguKc=')
        Hex = 'FFFF00'
        Main = $false
        Id = 'com.discord.phoenix004'
    }
    @{
        Slug = 'atlas'
        Short = 'Atlas'
        Name = 'Discord Atlas'
        Sub = (T '4Lio4Li54LiZ4Lii4LmM4LiB4Lil4Liy4LiH4Lij4Lin4Lih4LiX4Li44LiB4Lia4Lix4LiN4LiK4Li14LmB4Lil4Liw4LiC4LmJ4Lit4Lih4Li54Lil')
        Hex = '0000FF'
        Main = $false
        Id = 'com.discord.phoenix005'
    }
    @{
        Slug = 'griffin'
        Short = 'Griffin'
        Name = 'Discord Griffin'
        Sub = (T '4Lic4Liq4Lih4Lic4Liq4Liy4LiZ4Lif4Li14LmA4LiI4Lit4Lij4LmM4LiX4Liz4LiH4Liy4LiZ4LmB4Lil4Liw4LmA4Lil4LmI4LiZ4LmA4LiB4Lih')
        Hex = '808000'
        Main = $false
        Id = 'com.discord.phoenix006'
    }
    @{
        Slug = 'orion'
        Short = 'Orion'
        Name = 'Discord Orion'
        Sub = (T '4Liq4Lit4LiU4Liq4LmI4Lit4LiHIOC5gOC4meC5ieC4meC4oeC4reC4meC4tOC5gOC4leC4reC4o+C5jOC5gOC4i+C4tOC4o+C5jOC4n+C5gOC4p+C4reC4o+C5jA==')
        Hex = '000080'
        Main = $false
        Id = 'com.discord.phoenix007'
    }
    @{
        Slug = 'kraken'
        Short = 'Kraken'
        Name = 'Discord Kraken'
        Sub = (T '4LiI4Lix4LiU4LiB4Liy4Lij4LmA4Lia4Li34LmJ4Lit4LiH4Lir4Lil4Lix4LiH4LmB4Lil4Liw4LmE4Lif4Lil4LmM4LiC4LiZ4Liy4LiU4LmD4Lir4LiN4LmI')
        Hex = '008080'
        Main = $false
        Id = 'com.discord.phoenix008'
    }
    @{
        Slug = 'genesis'
        Short = 'Genesis'
        Name = 'Discord Genesis'
        Sub = (T '4LmA4Lij4Li04LmI4Lih4LiV4LmJ4LiZIOC4muC4tOC4peC4lOC5jOC4l+C4lOC4peC4reC4h+C5guC4hOC4o+C4h+C4quC4o+C5ieC4suC4h+C5g+C4q+C4oeC5iA==')
        Hex = '00FF00'
        Main = $false
        Id = 'com.discord.phoenix009'
    }
    @{
        Slug = 'cerberus'
        Short = 'Cerberus'
        Name = 'Discord Cerberus'
        Sub = (T '4LmA4Lid4LmJ4Liy4Lij4Liw4Lin4Lix4LiH4LmB4Lil4Liw4Lib4LmJ4Lit4LiH4LiB4Lix4LiZIOC5gOC4meC5ieC4meC4hOC4p+C4suC4oeC4m+C4peC4reC4lOC4oOC4seC4og==')
        Hex = '008000'
        Main = $false
        Id = 'com.discord.phoenix010'
    }
    @{
        Slug = 'helios'
        Short = 'Helios'
        Name = 'Discord Helios'
        Sub = (T '4Liq4Lin4LmI4Liy4LiHIOC4hOC4oeC4iuC4seC4lCDguK3guYjguLLguJnguIfguYjguLLguKI=')
        Hex = '00FFFF'
        Main = $false
        Id = 'com.discord.phoenix011'
    }
    @{
        Slug = 'chronos'
        Short = 'Chronos'
        Name = 'Discord Chronos'
        Sub = (T '4LiE4Lin4Lia4LiE4Li44Lih4LmA4Lin4Lil4LiyIOC4leC4seC5ieC4h+C5gOC4p+C4peC4suC5geC4iOC5ieC4h+C5gOC4leC4t+C4reC4meC5geC4peC4sOC4o+C4seC4meC4reC4seC4leC5guC4meC4oeC4seC4leC4tA==')
        Hex = '800080'
        Main = $false
        Id = 'com.discord.phoenix012'
    }
)

$Lang = @{
    TH = @{
        WindowTitle = (T 'RGlzY29yZCBQaG9lbml4IOKAlCAxMiDguIrguLjguJQ=')
        Title = (T 'RGlzY29yZCBQaG9lbml4IOKAlCAxMiDguIrguLjguJQ=')
        Subtitle = (T '4LmA4Lil4Li34Lit4LiB4LiK4Li44LiU4LiX4Li14LmI4LiV4LmJ4Lit4LiH4LiB4Liy4Lij4LiV4Li04LiU4LiV4Lix4LmJ4LiHIOKAoiDguYHguKLguIHguILguYnguK3guKHguLnguKUg4LmB4Lii4LiB4LmE4Lit4LiE4Lit4LiZ4LiV4Liy4Lih4Liq4Li1')
        Root = (T '4LmC4Lif4Lil4LmA4LiU4Lit4Lij4LmM4LiV4Li04LiU4LiV4Lix4LmJ4LiH')
        Browse = (T '4LmA4Lil4Li34Lit4LiBLi4u')
        Install = (T '4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LiX4Li14LmI4LmA4Lil4Li34Lit4LiB')
        Uninstall = (T '4LiW4Lit4LiZ4LiB4Liy4Lij4LiV4Li04LiU4LiV4Lix4LmJ4LiH')
        Open = (T '4LmA4Lib4Li04LiU4LmC4Lif4Lil4LmA4LiU4Lit4Lij4LmM')
        Log = (T '4Lia4Lix4LiZ4LiX4Li24LiB')
        Ready = (T '4Lie4Lij4LmJ4Lit4Lih')
        Working = (T '4LiB4Liz4Lil4Lix4LiH4LiX4Liz4LiH4Liy4LiZLi4u')
        Done = (T '4LmA4Liq4Lij4LmH4LiI4Liq4Li04LmJ4LiZ')
        Error = (T '4Lic4Li04LiU4Lie4Lil4Liy4LiUOiB7MH0=')
        SelectOne = (T '4LmA4Lil4Li34Lit4LiB4Lit4Lii4LmI4Liy4LiH4LiZ4LmJ4Lit4LiiIDEg4LiK4Li44LiU')
        Main = (T '4LiV4Lix4Lin4Lir4Lil4Lix4LiB')
        Installed = (T '4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LmB4Lil4LmJ4Lin')
        NotInstalled = (T '4Lii4Lix4LiH4LmE4Lih4LmI4LiV4Li04LiU4LiV4Lix4LmJ4LiH')
        Disk = (T '4Lie4Li34LmJ4LiZ4LiX4Li14LmI4LmC4LiU4Lii4Lib4Lij4Liw4Lih4Liy4LiTOiB7MH0gR0I=')
        BaseMissing = (T '4LmE4Lih4LmI4Lie4LiaIERpc2NvcmQgUGhvZW5peCAvIFN1bmJpcmQg4LmD4LiZ4LmA4LiE4Lij4Li34LmI4Lit4LiHIOKAlCDguJXguLTguJTguJXguLHguYnguIfguJXguLHguKfguKvguKXguLHguIHguIHguYjguK3guJk=')
        ConfirmUninstall = (T '4Lii4Li34LiZ4Lii4Lix4LiZ4LiW4Lit4LiZ4LiB4Liy4Lij4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LiK4Li44LiU4LiX4Li14LmI4LmA4Lil4Li34Lit4LiBPw==')
        ThemeDark = (T '4LmC4Lir4Lih4LiU4Lih4Li34LiU')
        ThemeLight = (T '4LmC4Lir4Lih4LiU4Liq4Lin4LmI4Liy4LiH')
        LangBtn = (T 'RU4=')
        BrowseTitle = (T '4LmA4Lil4Li34Lit4LiB4LmC4Lif4Lil4LmA4LiU4Lit4Lij4LmM4LiV4Li04LiU4LiV4Lix4LmJ4LiH')
        Copying = (T '4LiB4Liz4Lil4Lix4LiH4LiE4Lix4LiU4Lil4Lit4LiB4LmE4Lif4Lil4LmMLi4u')
        Patching = (T '4LiB4Liz4Lil4Lix4LiH4LmA4Lib4Lil4Li14LmI4Lii4LiZ4LmE4Lit4LiE4Lit4LiZ4LmB4Lil4LiwIEFwcCBJRC4uLg==')
        Shortcut = (T '4LiB4Liz4Lil4Lix4LiH4Liq4Lij4LmJ4Liy4LiH4LiX4Liy4LiH4Lil4Lix4LiULi4u')
        FinishedVariant = (T '4LiV4Li04LiU4LiV4Lix4LmJ4LiHIHswfSDguYDguKrguKPguYfguIjguYHguKXguYnguKc=')
        ErrorVariant = (T '4LiV4Li04LiU4LiV4Lix4LmJ4LiHIHswfSDguYTguKHguYjguKrguLPguYDguKPguYfguIg6IHsxfQ==')
        Uninstalling = (T '4LiB4Liz4Lil4Lix4LiH4LiW4Lit4LiZ4LiB4Liy4Lij4LiV4Li04LiU4LiV4Lix4LmJ4LiHIHswfS4uLg==')
        Removed = (T '4LiW4Lit4LiZIHswfSDguYHguKXguYnguKc=')
        MainLocked = (T 'UGhvZW5peCDguYDguJvguYfguJnguJXguLHguKfguKvguKXguLHguIHguYHguKXguLDguJXguLTguJTguJXguLHguYnguIfguK3guKLguLnguYjguYHguKXguYnguKc=')
        Already = (T 'ezB9IOC4leC4tOC4lOC4leC4seC5ieC4h+C4reC4ouC4ueC5iOC5geC4peC5ieC4pw==')
        PhoenixApplied = (T '4Lib4Lij4Lix4Lia4LmE4Lit4LiE4Lit4LiZIFBob2VuaXgg4LmA4Lib4LmH4LiZ4Liq4Li14Liq4LmJ4Lih4LmB4Lil4LmJ4LinICjguIjguLDguKHguLXguJzguKXguYDguKHguLfguYjguK3guYDguJvguLTguJTguYPguKvguKHguYgp')
        InstallDone = (T '4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LmA4Liq4Lij4LmH4LiI4Liq4Li04LmJ4LiZ')
        UninstallDone = (T '4LiW4Lit4LiZ4LiB4Liy4Lij4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LmA4Liq4Lij4LmH4LiI4Liq4Li04LmJ4LiZ')
        NoBase = (T '4LmE4Lih4LmI4Lie4Lia4LmE4Lif4Lil4LmM4LiQ4Liy4LiZ4LiC4Lit4LiHIERpc2NvcmQgUGhvZW5peA==')
        PreparingBase = (T '4LiB4Liz4Lil4Lix4LiH4LmA4LiV4Lij4Li14Lii4Lih4LiQ4Liy4LiZIERpc2NvcmQgUGhvZW5peCAo4LiE4Lij4Lix4LmJ4LiH4LmB4Lij4LiB4LmA4LiX4LmI4Liy4LiZ4Lix4LmJ4LiZKS4uLg==')
        DownloadingBase = (T '4LiB4Liz4Lil4Lix4LiH4LiU4Liy4Lin4LiZ4LmM4LmC4Lir4Lil4LiU4LiV4Lix4Lin4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LiQ4Liy4LiZIERpc2NvcmQgUGhvZW5peC4uLg==')
        WaitingBase = (T '4LiB4Liz4Lil4Lix4LiH4Lij4Lit4LiV4Lix4Lin4LiV4Li04LiU4LiV4Lix4LmJ4LiH4LiQ4Liy4LiZIERpc2NvcmQgUGhvZW5peC4uLg==')
        BaseReady = (T '4LiQ4Liy4LiZIERpc2NvcmQgUGhvZW5peCDguJ7guKPguYnguK3guKHguYHguKXguYnguKc=')
        DiskUnit = (T 'R0I=')
        DefenderExclusions = (T '4LmA4Lie4Li04LmI4LihIERlZmVuZGVyIGV4Y2x1c2lvbnMg4LmB4Lil4LmJ4Lin')
        DefenderBlocked = (T '4LmA4Lie4Li04LmI4LihIERlZmVuZGVyIGV4Y2x1c2lvbnMg4LmE4Lih4LmI4Liq4Liz4LmA4Lij4LmH4LiIIChUYW1wZXIgUHJvdGVjdGlvbiDguK3guLLguIjguJrguKXguYfguK3guIEp')
        CustomLoader = (T '4LmD4LiK4LmJIFN1bmJpcmQg4Lij4Li44LmI4LiZ4LiL4LmI4Lit4LiZIHRyYXkg4LmB4Lil4LmJ4Lin')
        CustomLoaderMissing = (T '4LiU4Liy4Lin4LiZ4LmM4LmC4Lir4Lil4LiUIFN1bmJpcmQg4Lij4Li44LmI4LiZ4LiL4LmI4Lit4LiZIHRyYXkg4LmE4Lih4LmI4LmE4LiU4LmJIOKAlCDguYPguIrguYnguJXguLHguKfguYDguJTguLTguKEgKOC4ouC4seC4h+C4oeC4teC5hOC4reC4hOC4reC4mSB0cmF5KQ==')
    }
    EN = @{
        WindowTitle = 'Discord Phoenix - 12 Variants'
        Title = 'Discord Phoenix - 12 Variants'
        Subtitle = 'Pick variants to install - separate data and colored icons'
        Root = 'Install folder'
        Browse = 'Browse...'
        Install = 'Install selected'
        Uninstall = 'Uninstall'
        Open = 'Open folder'
        Log = 'Log'
        Ready = 'Ready'
        Working = 'Working...'
        Done = 'Done'
        Error = 'Error: {0}'
        SelectOne = 'Select at least one variant'
        Main = 'MAIN'
        Installed = 'Installed'
        NotInstalled = 'Not installed'
        Disk = 'Estimated size: {0} GB'
        BaseMissing = 'Discord Phoenix / Sunbird not found - install the base first'
        ConfirmUninstall = 'Uninstall the selected variants?'
        ThemeDark = 'Dark mode'
        ThemeLight = 'Light mode'
        LangBtn = 'TH'
        BrowseTitle = 'Choose install folder'
        Copying = 'Copying files...'
        Patching = 'Applying icon and App ID...'
        Shortcut = 'Creating shortcut...'
        FinishedVariant = '{0} installed'
        ErrorVariant = '{0} failed: {1}'
        Uninstalling = 'Uninstalling {0}...'
        Removed = '{0} removed'
        MainLocked = 'Phoenix is the main install'
        Already = '{0} is already installed'
        PhoenixApplied = 'Phoenix icon set to orange (takes effect on next launch)'
        InstallDone = 'Install complete'
        UninstallDone = 'Uninstall complete'
        NoBase = 'Base Discord Phoenix files not found'
        PreparingBase = 'Preparing the Discord Phoenix base (first run only)...'
        DownloadingBase = 'Downloading the Discord Phoenix base installer...'
        WaitingBase = 'Waiting for the Discord Phoenix base installer...'
        BaseReady = 'Discord Phoenix base is ready'
        DiskUnit = 'GB'
        DefenderExclusions = 'Defender exclusions added'
        DefenderBlocked = 'Could not apply Defender exclusions (Tamper Protection may block it)'
        CustomLoader = 'Using the Sunbird build with the tray icon hidden'
        CustomLoaderMissing = 'Could not download the tray-hidden Sunbird build; using the existing loader (tray icon stays)'
    }
}

$IconB64 = @{
    phoenix = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEE0lEQVR42q1Xy27TQBS94zhpQ15GICg0C1iA1FXzB4QvoH8ACxasaKouqITES42QANH0T8IXNJ/QbCokkApSAy1Sadw0feRhc+94ph7bkzRJGcnyeGZ8H+eeuXeGwRjtTwke4avoulDAt8UYfwN+b+Krid/0rt2owJdRZbIRlFqOC2u4cAEVWKjM/1n8HR7D7yYOVQ0GS2hMc2IDUPlrFFYib+nbIOEjeOT4iwiVChrxdiwDyGtUvIHdguqpzttBY6HxTRx/qEPD0Cgv4I/bpJyECUgDSi5qcr38n2SRTJI9FAHh+TbFepDHI3JgECIUkrsqEkbI8g0ZbwbjeT0MDcUGGdpoCHYX4Y2EHQSRGNNAq/GMCXK6GqNpTpJShkPo8kMgoRd7OwJh3wHo4RNDc5MmwGkPx3BNTBhB/TjOJWIAJz1PIc3R+gHhOQ+FKTyr6JRT6/QB0nGA3DR+lMXkSwbHXW9bSrQ6T7fAuj/nxQ/n7VOAo65nWCAcng5L6HzCRewtwoHOABJsooDra5ORYa/EuDyD6VG4uQ5XDYSfZzi5SNk6HPbki52JCZhe2eEywnINr2+RbhO9LDLBhrD3mQRAamZ2YgPo317C44UR2vyC0EUyJpIcXOG9+2zr8tsQZXBZ+jRcIMNy2hyNs9a9uch489vXgcrau43IGMlggytOzpQlNZzZclPR1c1lBq0OQAv7M+8PIZ7OnCveX817oUti6D4G/SVZ7W40d4BAINIo/ulEdPzwzNvrvCquZn1hn/MQx/Ep3NR/T6L/TZuDs6qBE3U5KYuIM2TXOWKeDJHtStzjjKMkJ7XRVu67waIm+nVCoBkmIDegHLUiu7jFU+e1ZGge+wQzzaWfj0XcpulSrQZ4MMpqTsp1PTzZTy5kx90hqNvAeNZ4khDEoPgSZPb3INs7Ry0k268LhdIaWhuJNfOTkaKrJlMxhSEn06Qj0mcKs2DqlpeIOq1D6LzLcTYT3NNmUAEVKBtJmkI+JF7ZkMh4eLR/N+D4Q54XNIMFUrGNqdiSYqr4PFatJSP2y3mIpZBASw3Mareht9yATnkWDk59IyUxqU9EzKw0uHJCIrY2C/ttf+eEWjVcjn+oKIBS37uOVxGJyX3lgBE+EdGLl2HmV0IJeagQ2di/Q+WY5wHq4HglnJAMwQny4KzvKVdjqa6X/KE1tFZ6rRY5hXwVeSwLAINcoIvFvLTa0Zxuxj0Tqsd5MV7H2Be0Z0L8uUjwSDgZu3QtOj+uifZT6NAfywkWWoCW2q4bhW4S5UrWI+UL4bvBsItJjcLxny4mdXJMdzEZ6h+dXnFBSZbsCa5mNhFuZt0/BU90ORUHSDq65UYkIfGoiv3SpS6nGmMWxBFOXs/nhQF1Kiw8tzN+Pa+OKvQfezHmhPlu6PcAAAAASUVORK5CYII='
    titan = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADlUlEQVR42q1XXXISQRDumRA08reWVgDDgz744FNyA/EEcpR4As0J5Ch4gnAEeEn5VxWtSkKgCt1NiEYkjN07vWEyzJCFuFVdOzs7Pf33dc+0gCWeAcBrfNUVwA6+A6HfgN8dfIVCv9ubAB/S7ilSCA2mAO9xYQMpUA5mew6/Q6SWBHiDyoQrK4DC3+JGu2QtfUtLmG/D6eyTvNJEJfaWUmCgLd0HdrG5KI0HHGs7OP/K5Q3pEL6DjIckXMxceqvlYAlWzMsKxXsO2CCvB9jyQ8Eu98Q3DQZ8HqGQPDM9IS3N95N4iyWtXuQNQ4kktPMhOAV4l7gdGEjC41rbMjNMagEok3CwrNlc4nrO7TkXXiFNkNaQNpAueW6N19B4HSmL9JsFrjF5wnMdCsmWNV3C6Rmz0BpSVSnUVEEFxw85VgGPs58O4n+0Zot5xv5wBCxTf/cBfroUIEsySI/VamjoCxHvJz1eKKPucsAVThoLkviS2zd6RysDMI+8E8e+Uo8Dkp1BK+uudCLrC0i5ytbKChDvhHEh3YCuS+EoDoqtV58P7p6GuMfEk9IkmxQr+Wp08PzF3Hz45aNX2MXp8dwc7bHgwCmJgUM5cn+OYmiBL0RQnfO4cn4G6/nCteBhtRaPKSMKFt8I+S5cdd8zFyuQd8yfca7Hp2KhOPMWCqc6cA/ph4Pv/oKqKvFHV1mVbrogplOmrDH3gDEzNYqT+WS4WJmVksddMia0ARgr4Mj9IgKK4vnI/o/jEuMmvxxww4zSZ/XLNKtjUHqKUhHni8sfVB2JLmgLo1BIdln09Sbax6NzBNvJrZvSGlrrApuwKJFNpTiMU8IIATHkTo4gV9WFaIyoHxdLMZpLDCzzoQMq4uzJnkWQZZBe9I7h15NajAF5sxRHZaMCt2xtSYkhMl5SCqFVtKHEzeiAoYODMr7HdMxz9I/W0FriId6hIdx6WvZx/M30gpkVfzktr5iE50akjGN4xEe0sNYn1uP46fVxvKmv0U37GiWZKOX+sHBpbQoWfq54bdbgd1zNmsm17EaV7OvGYlvMX69XvhOa13me75aN80daAuqMJfsut/JjKfSdZbhL8aa+KlHrFam0rVOKroetJ+ENuzdY1Ji0KRz/qTHpkmGpGpPEE2XdTFBLFdmNhg+EjkaGePdoL1+PmKo55Qyhq1spJQgJRy0c796pOXUo0+ArXNKeb7MCXdCp3JG6PW+l3fQfqRhdab2T1JkAAAAASUVORK5CYII='
    hydra = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADIUlEQVR42rVXzW7TQBBeOz8EShtXXCj0AAcOnJo3IDwBeZQiESGK3DRCalWlEnmU8ATNIySXqkClgtQfLoDTUkEDiZmpZ93BmXUcJ4w0sr2emW92dnZ21lITUFWpZ/AoA5eAHXoidYA9erYbSr1LatNKAOr4Sr0FwQqBJiEPdFqg87wROJbOAQCvwWNVA6Own2BGTAbBm+BEfSIHqgHgLgvxtIRL81SKhiWAlwjcUbMlj5zoGB2gmR/+B3DuxEMeCTsisMvXe1bEbOmlVSMOvFBqg6+5KdnixhPqlAjr2rlxoUcDQxLOAf+hb+09vmeIf5O8HR/FcCm0jaYJfACcBb4DvOP7agt4Ed5vAheI8X3t/d7VP5RxSGdgdsAhzDAC3yUH9Ey2fT/V2lctK67YeBCBRbtKFU4SwtCunx6lTr4N0B2ak9JBbNsPavtIAuF3Hnju7v3UDqBu3mCbnmXbEqqdTrqXH/am3oJoY2jYIYiNS1w0Zsqjx6ML93HfCHbx5TiRDUbFrKneF4SxV5BUl/S+fX6mcrfnQ2B3aTnU24wkLY71ZQdKtmnfSw5c0l7HJHozvxCObwG4Tf9+CnrZmBCgXldyIDOm4uXYWI5yxhdqO9IN+i9Q11aRI1IDrAl7fx0SCmd/C9hl/2vwXqDIuJMlrpcFMx1QfJJEGhOqYShKmymKFWLjNmzzamVRGHsH/2Z7/8c5JNvJWKMog7JxjQfDautS7PHt6JNQ7eRIzS0FhagPWV9fKF5ls67//LzA8V9UvGpnPZWnJL04PVb1e8uhTUY9KMWOzpmW1Ne5oOjC1sNZocHXYGxAmf4V+BuxR2P4D2VQFnVQ15XBQ0x+HH+KFiWfzTAfOZZNO0Qfw322kwT5HvCD8DhuBG10U1o3iwwNxoBr+SHJZpi+4GhTt2XRnhAbxpWkLfgkLRmz1W2w6hutG2UKz8zAI7Y+E4YSHaCwhE7MmBC8Er0bxF1M2no5ZkBY7suJLiacsHu1gqtZMeXVrIcJt8O64FSXU2ogK3G9g7DNcJ+vTnU5FZypYBtlXV/PV1iIPTpX8HreSmr0L84UD5rZjzxWAAAAAElFTkSuQmCC'
    valkyrie = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAD60lEQVR42q1XW04bMRS9MwnhkddEIKBNPtqPVuKL7KDpCsoO2iXQFbSsoCwlXQFZAvlBlVqprRRaggRMXjySwPQej00cjwcmoZas8fhx77lv26EZ2ukpveNPLQioyl/PccSX+P+QPz7/49tYX6evSWk6CZh6d3f0hYnvcPeY2eSwPG3O8b/Pve669JHB+HMDYOafmNAupMU/E5xiZiXIFBmwatDKPoPYmwkApGZGBzys6pLapI2bM+YPef6tTRuuhXmVD/4EcxCTKn1Ucr2p/eo8aIEmaD+oASn5T9g6TuKEPhCnEZjkpa4J10B+oOxtEpq3KU3IpkwbNcHJCX1WakeDIzmOXbWmZLqZTNC6UypzSF4TEyjVy9iOqPD2lmg8JkqliJaXia6vwzn8o2G8sECUyRBdXYUMsYYeY557U6SlZPs25mjDIVEuR1Qsip33uC8vw7BU2hq2jsh7vUVeaEDqdIj6/RCYaQ7+epLnB6GBdpsubABAOM0Q19bmc4Z22xH0XNeuhY0NKrmsfpHh1CYtdITal8etuR0wF7QEDZMueIEneKdZypotnCB9Pk+ULZbnBpDdLNO4E/qF61oduuaqgmIuAnlwevT0MGQaglZgTdtV4CrG5XTv1VZk3v/+LZbZ4OQ4MgcaTnzFKTpshwg2qD+bhfdPL/m+Q71eON4sdWkhl79nfDasiHGpBNNNn+v3HRoMomaw1gIFAKFntm43jHVRFTOFibYKFRFui4tE5+fRc0tL8VnV5YWmWlSZTCunVnDoAKLaykroMyoBmQ2hjGSlZ0o5bkIDvumAIYAo5MLNkbDn6qq5HohEhbXc1UyO66dxneKDb5LsDp3SrstCIeAO55ipUB26bM+GShLosC9U1vkx7e3Dfo+d7c+jRLEHeyO2dic8NF4NlYp9ERLOxAQ4kL1tUfZZmIiGvS4NnaLwZqgbjqU3FCjkf0RPJuhQJh866eDvMV2mK8IHFAjpBx1OxV5anq9zf6+jBYizUYVSqHz+MWe15zTmcBuOynRxMQGpHBNjOGI+OKbMZkFoIuWVmQYDcqwhWDfL8S9dC3pUjEZhWEIKdJVYzBSOryrDqhLqNUCXnscvUI4FLgxkeZwiDNToCLmbG5pSo3khUf6DPdir8oVe5DTn21fXMme6fIqHxbYiaOaDee6E+nVezjfZ9lVrJuTDNajHcpebuxmAfkse9lQMtWADH+jY7n7zMNd8Ccx3zLfBQw+TBszxnx4mTQiW6GGiNAE7MQE8qTrmQyPOCS0PGZzdA624N2Kix6mMEFzdigmdEH5U5/Hukx6nFjA78gqnnufbEkAThSXM7eJ5Xk9K9B/viglbQUkFBwAAAABJRU5ErkJggg=='
    atlas = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADlklEQVR42q0X21JTMTAJpai9jw5Q8UEffPCJ/oH1C+RT8AuUL5BPqV9gPwHeFJ1BHqDQGe2VEUp74m6y6cnJSeC0NTN7miab3c3ew9lCo/sePk3GZAN+q4zxhl6XR/Dpw3/8bTO2+SUrRZ6BKTCKPgPqHgDMpee4uyZBGNliTHwAYforCND9CIT29W1xCIdZiGRk/qBWDkGIgwUFwFvLrzBppNGyaCCFC6bh73zaEB7mwFSeaubcqDTDzZnDWLL4PCOa3cYDGlA3P9W2Dt04kw+ENIImeWVrwtGAUnvVT2jZIW0hjGl9Jrj8FKudkSPxgGrdm9lmkvc4pTGH4mVTMapXse1R4QxgCrAG8BjghtbWCAfn6wB5gL/EcI3Aa565KUgD8tDPHMeEmL5gUtYB0ELbADWyVlXNe99/qz3EYWyHzkxC5qgST6OBq55fALxJDog+W8r6nF8RPRHQwlYNdrqU4YSFYOw7ZePO7dLuN+5MyXQuXeSFPLt7Obhl0x9OePsSK2xXlhagsI2mGJBfCJ9DN0VcUNzNKeudXKwchJrGNBDSvIFiVUJZuvr6TWq1/+NbkNn15XlqTdMIlpwK7HQ9oqH6C+B8RcepMIGNdGyMqmy9WJozLtZnhFWDcyXn3BixvJlf+AVDAYqe9SHFumD50sZ8tVivUR7AtT+ec4+CWRUEkMfxpslk0T1WjQjy1toTsnNkJSd75ChZ2ZlSzY+FjkfXASNQo8+hrsmeTxP7el5Re72T0SI+2s/pdoq/zYKNDiUD9UnKMnzLlCUzF6oj0IBox0mCk1vk2OBn0tsn4xE428NhiTiI67V2go/i1TapuK91yC0fEGx8cccK9R3y+iHbKAvy5go5lj1uKOkU2O0wAicta4E6ECHP8+QDwk7FgLxVNVHQSksbwcEZhNCNuhUSvO4MqcBg6cCY7xCc09pE4ShcOINnkUbMPDFabjn+ldSCHRV3FJaGGA90RNIqw2MKTe7gm9vzl1Y5xhZJl8ckYUGAKrx11Og2JMZ/ZoSbt86nWrND05Y5OfIKHxa7McHI090s2hPa7bxah7yz1QhkQt4kT3J7uRVGQqAz4hFKxagWRJADf++3DPO5L53p11XybXDfw6StzfFfHibH+mKZHiZGE2gneaBN4j40Qk6YesgMNA2k5X8jZnycqgjB1q2S0QkHOs75/oqP05Qwe9TCmec5mQgrKhY1rCuY2jdbWUn+A3gnY2psx2JTAAAAAElFTkSuQmCC'
    griffin = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADZ0lEQVR42rVX3U4TQRQ+u5R/K+udSi/0QhOu7BtYn8D6Amq80hgTSGgEtFQgqUBJ4EKfw/oE9BHoDTHRRE0seucWLD/lp55vd2Y77M6u21JPMpnZnTPnO3P+ZsagDiiXo/vcZbiluVmiB21xs0VfKZXoY1yZRgxQq9WidcOgrACNQzavKfOaKVbG7loBBi9wNymBWSCx4OgdnecB+AYrsdCRAtg1d5uKiS9KcM09nTUMDXhagFvUW7KFEluhCoidf/0P4KoSN1VLmD6GTdXfvSJFlnQtBRSYnqY3qs/Dgi3qf8w1aYHVdsG/TA8BZ2fuTvr7iU5O3G9TqI9xX5/bjo9dfsxFWNFzRUL82AgDPz0lGhggSiaJ5ubcrRSLBu3vtwEAOP1wm6zbE8730pI732y6SmnIEpiPpQV+6xSQO1lZaXXl+1zOoIh4stkCVwwGR4X7oCsy2P1i7geNXh3vSoHGrxrNl1IBKyhYD0weZHTBhW+YvltwENZChk626DMma5MOC7qXT7YvnIKQAVm6DAE24ngsbLF1ayLouM+fIk0eR4ZCY4mwej80FPw3O2vQ0ZE7Xlncpf5LSQ84v5ry1hWLrYAsZISG0mZY3usUADgCCkG0tHrZ+//2XcrJFswdHATXJRLhJoACVZ0CIfnrVTwUJEkYSz+bmi0NDrrzGqqaoioFAGTRUWn+2baz+5ERony+PV8otByLYS7/tKPAtRMMtsUL78bhRkCVSvqi5Pd7HAI20rCiViv0MGP9y/lob/7Z42DbiVF8dhzeiBNRxarIUmyr6QgXgKkwxVXwmluImnu7tLA85kQzzD08fL5i4v/hoVu8CjN1Gki6Qdr4WaOF9ZQnU6E6l2JLxmeZ2yN/qcxzGR0dJZp5XuOqdp1evajR69VxJ9L9hxHGCDTwAByWWH4/To1GO3N8VPYfx9/8RUlWL3kiqsdyWIbIY1g9CTX8dW43cBw7SYMBL97Q+Q0NgqBEFLjkBw945a51/MCS1zL/nRAXxjtxr+CdXMkUWVUGT4fdCTPCPD0D98n6LjBIq4Awi6dEjwngWf/bIOphUpHu6AGh3GdiPUxUwu2V/Tcps6OLp1kdAbe21r4Fd/U4FRfIbNTdQZNmyPPJCz1ONcpkcY0StyhLcVFVvIhxruB5Xo4r9C/80G03UzMT7AAAAABJRU5ErkJggg=='
    orion = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADKklEQVR42rVXzW4TMRC289eUpm0qLqS9wIEDp+4bEJ6APEElJDghQZCIEEhV2wuoSivCidcIT9A8QnIDigQcaLhANm0qSCAxM97ZjTdrbzbZMNJkN97xzOf5sceczUSVu/BTBLaA8/REagLb9GwwVn0XVSOPYBQMidcgWiKjUQjAiDrMeQJg7BgAKnvwUx4bRnERYU1CAcJqAOJgRgC4anaiuDguYWju6LyhAVCxyHieLZZsAtEMASBX/vk/GFdB3FA9kZgQOPHHe1Hk6XJDyzQAnu77Y25KtrDxSHMssqVCm+Z6VDAi8TTwX/rv4sf3JPEfkk+EedELhauhZjY+BE4BX2VCHAG/gvcN4GXgLPEy63y4J7+hjKMqRXO1lCebngc6egDOSoQ4nC/yvBJW7eCF6gZ4oEI7nE5oxHrtR3OnXq9dpvBokzKPtgGAKOqTC/9n2Mq1rbkBOHMzBt3yWQQA3DIlXefjTuwCdHSMDBXCLUzCdWOm3LwVDNzpe6Oxy+/fIulQaD1l3u+zmqR6Dr99+T64OGDp3KpnOFc49uYJ8VKja6AzYiXMdZ/VjPep1jnLrFa90VzhLdU9fvulmZcyugBntfQAklN2vLQyllbirFvTkqEaWCtBu1LAgBAvNAn1gEroCnzfHc8Qe+QxDjL3ZzqcwDcCjkd+O4o0JpQQVb1fAnGPQqKJZdjw71ZcurH7yZ/tg94FJNvZVJUog7LhvY9nq+Fuxba/HIUU6p09ZiuFLcr6c7a0dkjZnKWzQD0vcPy33Hj6588gSdccQG2okM03nk6FurAV592Mqev6utzmMZTerlwVKrxsPyRjmOk/gH8S2zQ2lDJSFubgXNShMe7ZVI/jL8FNSSgrzEwcy6YKcY/hgVJJAXlYPbuuHMfYIomaPm6cFA2nGHflRySbVOYHgNbctmyyJ8SGcTt6Cz5LS+bpgn2napl6wiK5Z4HGfbq+kg1mACDdooBYKKHx0uTdIOxi0hiHIza1nIVFupiohN0rL4+rY+arWddJuKP9mJdT2UCWwnoHTZnVnXtlrMtpAEzJaeG4ez3fVlxs07mC1/N6VJX/AA0CD5pQCf9KAAAAAElFTkSuQmCC'
    kraken = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADa0lEQVR42rVXS2/TQBAep3m0TULNjccFDiD1RP4B4RcQzkgFIZCoKkSLakErVWmpVDVxoEEC8TMIv6D5CckNCSTgQOEWhyZtkz7MjHf9XrvOg5E2dryz883Oa2clGIQU5S7+5nHkcMj8SdTAofFnHVT1c1SRUgRQGXR9BySpwEGjkIZrarhmCZXRhldAUYr4u2gBS8iu6+dsycVD4FVUYmMwBWjXALsOE49K5Jo7ImtIAvAcB5dhvKRxJRrBCrCdf/8P4E4lrjstEfMw7Lr8PS6yZZmuBb8Cy8vrLp8HBVvY92hrchzL4YLzTE8Czs7YThIJgJMT9j/G9af3iQk2jo8ZP80FW9FyRZx/qAaCn54CJJMA2Szoq6tM660tgIMDGwABW3P3Qb45y+Y3N9l8v8+U8pPMMR+aFmgJFeA70Uul4VyvKBASTxpa4KKE4FThPgmLDO6+o7yA9KWrQynQ/fMLMupbvxVsrHu4PT0vDC76j6YfFpzIWEvuE8lmz3wMtckFBV3r0dzIGWjIoCAVZQhiUxjPBC2Wb8z6Hff1S6jJo8hw0Ew8sN5PTvoVXlkB6PWM9/7rDUhksravy2+sdTpliVcWZYSfcrHAvBcoYIBTQGEQJcuq9Tnz/iPLe5o7PPSvi8cDTUAKNIUKiPPXrnhUkEyid9PPMcGeUik276dmjFclH4BZdFwBNf+EpdD0NOhra/aSYpFZDOdaTx8PdDjFEayBC29H4aaA0lVVbBiv36MQYlMa1l3Vip5oxvY3d7T3O/sYbHsRis+ewRtyIjqx6mYp1lzpSG5Aps7Sc0hfZoWov/8XUtslFs1k7qkp93lB34+OjMLTe/USktkLTKHfmCE77yyZDmpjKZbN8KzheOAtlRkVUyudhs7CPFa1K9B9tgDpcoVFuucwMt4x0IiHwMkSmQ+YHd2ulTkeqnmP4x++omRWL/NEdB7LQRliHsPOk9DP38ZxjY5jljPUIul6Veg3GiSIlAgDN/mJh3jNXYv4CYu3Zd6ekBrGW5Fb8EFaMltWE8FzQT1hnptnfOBuWT85BogVYGaxlRgvEXjBezcIu5jULXeMTk1jY5EuJk6i7lWSFq3sGPxq1jYCrlJZH+1yyhrIQljvIEizmnGvHOly6lemYLRwrIuSHS5q8htxwyjtqlqLKvMfODxtN8XXRHYAAAAASUVORK5CYII='
    genesis = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADsElEQVR42q0XW07bQHB2CaFtEmzUiofIR/vRj36RG5SeoBylPUHLCZqjpCeAI5AfVKmVKBIUyEdjgyMgELszu2Njr3eDE2ppEnt3dt4zOyNglmcAH/F3GxLo4L8PQv0Dfh/gb4Df9L8Pq/C9KklRgakPMXxDzB0EH5mVT5trCQqTQA8kfEZhgvkFGMAXJPRJaUuPNJi5KMbZF1mli0LszibAQGm6h2+dElYVC5RxD3D9g80a0sK8gwePFHORmfRxzcFgnPBZLZCmOWCFnBbQmh8pX4PTv1ViwGURcsmbvCWkIfle5m8xo9bTrPEgROpaiwvO4WtmduBAEg7Tmprl3ZRMCcrUHZpXbik1vc7tsgknCPcICwjPEW54bYFx6H0RoY5wzQwXGOzuyVwhWbOulTk9Y2baxq2NBBIfEdbxe4Wd5ev3YXCo9ggHNvnM2OkOn3ny5wUMrQKQJjVcejVfMIgLoelJhxXWYEWi+XWFkzmE1L9o9uj+ZO74i5IT7TqTrlTvPvGuoZbb1nQi7VsADW9zbgEa63g25LiQ1oDeltmFYm6i5MPB4ZOzUNG4d6Q08ia5PFeR9t++Ky0HP384mY3OT0triob7xvEE+qEsG5m/gUI3i1siQEpXnBwrl7DYbGWMm+O23sCMSFrGuQjPjayF37bEAjQt65ec63iqXl/OlpvLbV0HlhD+Ws49c1dViRv9bDOtZPEUp8YM9dzaCy5Uca445Z8aF6t8pdTvfany0QzAmP7KIg9vD7U/Xxb31bun42Z4PVPgBjXVTgl4XwWbAipx2DJZxnXyyvpMF9WBRCfsZ0VCcFSgycJfxWgfR1cYbH8epUk4hGuNNmEA8k5LcaDSUeRiAA9EkxNobOhCNL66hCXh6Wj2OLDyD11Qoc6e2ySEeksH6egMM6TW1jEgC6U4xFLsp1nQK0mLQjTv2iBuhNKKCI6iU33B0M1BKX/GcMpruEc4ChfP0FmikTEvPj3zOv5dsEI+K+44LScMwtERJblrOOIrWhj4qfYCXj9cx6uqje6W2ijJQCl3C0Uzmg1JGj8Txq3nzpdbs27alhWL5IUaLLYygrGlu5m1J8y383q9j77v2CuhwJtRh5LZy83/FAU6Zh6OUryqWiUavUJr7zcP84dYOlbTlTEbTBtM9pU7/s9g0leKVRpMUkusqWFiV7nEHDRcQVgeZEJFg2g5ZsRqw6nOEGrdvIpBGKo8FzhXPmk4LQuzwy1cOp5vsQB9danRvSLVeN6rSvMfRSNjbX1BwR4AAAAASUVORK5CYII='
    cerberus = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADM0lEQVR42rVXzW7TQBBeOz8tNCWuuIDIAQ4cONVvQHgC8gyIAxyQqCASIFUFDvw0lZoDD5I+QfMIySVCAgmQWuACcdpU0ECzzOyO7XW86zhOGGljxzs73+z87azFZqE6uw2/VRguDIeeSB0YHj3brMH20oq0UoA6jLNd4KwRaBryYE0L1myAMl52BepsC34fBsDIzVNsiSuKMNYEJV7MpkBdAO4rJp6X0DW3dNawNOAugTtsseSREh2zAnLnn/4DuKrENdUS9gTDfsTfi6JQlu9aFlfgMXse8bkp2JK+p1vjEpai2zTTo4AxcRdg/KX/vvr4nqPxh/jtRCsGrvBFNI3gZzDyMC6C3B3O+GuQvgb/z8FYpgHv/bs9MYc8QlKe1urJIczAAn2tArQT/pZnc33dSkp2DyywZgO4rHA6JjDtcOMgc+wNHx1I9+iD0kFsG3ZZ1QYX/i8ytnLpSmYFxNqiQbZ8Vm3QxjUFXf9Ob+4MFDLGhgwBbAzCsjFSrt+IO+7DeyPYyffDVDIUKueN9X5Zo/BTcN6pfB+9PGKF0moAXNquBOv4Kx6XNdKiuLYx7zUKCPCcDKLi9oXgc+ldReY9zv3SrMubTYDLuloFclMqXkH5VmChn3VbWmL6bABsm6pSDIA/i0dN/35PptB5mN8M5/kWlxaDuf69mQLXywNYBxbeTMONAcUb+qIU83saAmxMw3akWlnSjIOP0WgfDY8h2L5OlYk8yJvY+oRYbb8Ue5F05JIJq+DKZVmIRsdHbOlNWUYz1f/IeYHff8vidfpkwIqrMkhPvkGG7FYCmQoNoBQ7fsi0dH1dqVFh1qYldoUCTx4cSjCM9B8wftLw6BvMIY/ghTW4FmVowANM9Tj+HCtKXNlhceJYNmWIfwyPlEyK8w9gXA2P44Zoo5tav1kk6GwKuM8/Jt6csj6uaNNvyyZ7QmwY11O34LO0ZKGsLoC7pp6wSuZZHHhU1hfCYHoFpFlCJRZLCF6bvBskXUzagTvmp67YWKqLiUrYvVrialbOeDUbiIDbCbvgbJdT2UDWknoHTZq1xL1yrstpXJmaaOGs4Hq+rpjYo3MFr+ettDL/AW2LD5po5EVBAAAAAElFTkSuQmCC'
    helios = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAD7UlEQVR42q1XXVIaQRDuGRF/AFmihSa+JA9JlU9yg5ATxBskRzAnSDxBPAo5gRxB3lKVVCVW5Ud4EBBQ+Z10T+8su7OzCmu6athldqb76/8ZActQq/UWf6ugVAWfHghR0fNKneNvB//Tsw7l8pdFWYoFhHowm31G5kc4PBQW2u1vt+eU6uCogZQfEEwnPYBW6yMyOtbaEkkZFebkiCxnM/OPrHKKIE6WA0BaK3WGb5WIpi5tk+ai8+c4/8ZlDekQXsGNP7RwYsYmfVjzMJn1Zj/xIp7E+14LsOY/tK+TNF4sBpIsQi55EbaEtJCfBf62GaUlYwkm41qHCy4vPwVmJ6JAEsJtWluzsJts0OGgNO5gWSEXGNNzbsdNOJ0CTCYAKysAGxsAd3c8R/+J6H11FSCbBbi9ZYH0jYbbPYErMr5mp07hRKMRQD4PUCyCCqO+ueG09K3V/nUB3qsD5OLx924XoN9nYLY7lPJ8me/ZAs1m2wmANMlkQO3spHK/aDaZn5RuK+zuliSanyucWTRPHW32/mSYOv76asKus/mSLJKJsjOoZdWZTqR9oQA5NH1ayu3tsysoLqR0BXRVBg3F/ojI260/j85CzYOs4EpplE2wikk13Xt5EJvufPuaKGxw+Ts2p3mIxJZTFOiHODQyfy4HiqI/jKmDBazX4+QoebCaLwSC86MpLyqVQBUK0X2UDYNB3A3OXmAAWMI1XV9zriOjbHYtmM5vlTjd1nDu6iq+b309sapK/NAIPppKNm+nbnA0CIihzU32sylANmEq62IVrpT83pA6H+0AREYuvO3hgP25vR35rt8pW/Bb+7a3TIxiJaTjlBCvF1lNAZXUntTWFgCNvb1lGtW5RH/WgyJBgwIFTdb9Ho32Ub+HwfZwWtIaWht3toSIHJZVN6W4o9PRlEnyJW7oT8eQe7rPAHrXsCYkRzOZmwIrTNSgqOhg9gzVDLKFLQb0FzMkk+UYMCA4DrpYir2Mv72G410ELYLIj6eacb9zhVXtmdYuR3PtdgAyCEx6x0AcqClk/bV57wkArRdTVwrW7Hb8M2KFcFaMx5yWpAUNU1jsEk5P04ZNJwz3gLD2Qjyndsyw6IjE7THKmFDToJQbDqNmtA8kJn5oDa3160Wkyc2D79Qcy6I1stmki8VhwNCuB2nOhOHjPM830PcVdyUUoqrNEz/LpacooAtfRkIpJrPQAqW6zrNfGuHzWLrQtyvrbnDfxaSu3fF/LiYNrdhCFxNjCfKTUifaJfZFIykI4xeZruZBvBLuiItdTjlD6OhWXDAIuzrPhTh+3OU0DubIP8KZ6/mhD6Chmxr1FSrt5XJtUZ7/AOL9D1FXIjDdAAAAAElFTkSuQmCC'
    chronos = 'iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADX0lEQVR42rVXy3ISQRS9M5L4QJJxJ7jRhVZlJX8gfoG4tkpd6MJyIVpQMVFCMFUoBVFc+RniF4RPgJ2iVeoi4E4Ixgc+xnsm3WNn6JkMD++tqZ6Z7r7n9n11t0FjUI5yl7hJ8ZPkxxItqMlPT7SNClVehZVphAC1bLKfGWSkBWgY6vGcOs+5y8r0JlaAwQvcZCQwCyQWfMCK9o0BeI2VKI6lAFbNzZZi4mkJrrmos4ahAU8KcItmSz2hRNNXAbHy9/8BXFXijGoJ0zNgS/X3rEiRJV1LIwpkKbuu+twv2IL+h5yTFFj/XHCQ6SHgDzNWMsf8ixnfptAf74cE/2TGePQFWNF1RUT8qPmB/2aeZ44xr9qrzr+SUaKvzBIAgNk3V8g6t+R8bxgbTv+QGUppyBKY16UFPusUkCsp2+WJfJ8zchQQTz22wAkekkOFe6krMlj9o+49ip48NZECu5+2aS3+dMQKCtZlk19SuuDCN0w/KTgIcyFDJ1u0KZO1SfoF3XL76tQpCBmQpcsQYCOMF/0mW2eXRh339nWgycPIUGgx4lfvjzB7acVYoR/MoPKgSHPHYy5wPr7pzivZpRFZyAgNJU2/vNcpAHAEFIJoI1Zx/z+Ov3CyBX3fmL0UoYivCaBAS6eAT/66FQ8FSRLepZ9NGl3TYWb0a6hliqo0AiCLjkpr7ZvO6o8x5+28+79gFxyLoS/fvjHW5hRhsCZPvBBmNAKqYle0fV6/hyFgIw0barVCCzP23+2P9uGXAQdbJ0Tx6ThjA3ZEFashS3FPTUe4AIMKnTsUje8VouFgh4oLZSeaYe6jzGrFxP/vzCg8hZ1lmo8t7CnU3aZi4rkrU6E+l2JLhmedn2veUplPbFKU+X73Fle1BD3o3qaH8aoT6d7NCO8INIwBOCzxhLNjl1lmjofq3u34g7coyeold0R1W/bLELkNqzuhZnyfn9PYjp2cwQtPrun8BoYgKBEELsdjDMbKVevGA0sey7xnQhwYz4c9go9zJFNktRg86XcmTAnzzAzcI+ujwCCtAsIsrhIzJoCnvXeDoItJQ7pjBoRynwp1MVEJp1f2X0ZmxwRXsz4CrkrV9akup+IAmQ46O2jSDHmemepyqlEmjWOUOEVZiota4kaMfQXX83pYoX8BmoZtN8237SIAAAAASUVORK5CYII='
}

$PatcherCs = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Text;

public static class PhoenixPatcher
{
    const string OldAumid = "com.discord.libdiscord";

    private class Section
    {
        public uint Va, VSize, RawSize, RawPtr;
    }

    private class Entry
    {
        public uint Id;
        public uint Type;
        public int LeafOff;
        public int DataOff;
        public int Size;
        public bool IsGroup;
    }

    public static string Patch(string path, string hex, string newAumid)
    {
        return Patch(path, hex, newAumid, null);
    }

    public static string Patch(string path, string hex, string newAumid, string oldAumid)
    {
        byte[] data = File.ReadAllBytes(path);
        string result = PatchData(data, hex, newAumid, oldAumid);
        File.WriteAllBytes(path, data);
        return result;
    }

    public static string PatchCopy(string source, string dest, string hex, string newAumid, string oldAumid)
    {
        byte[] data = File.ReadAllBytes(source);
        string result = PatchData(data, hex, newAumid, oldAumid);
        File.WriteAllBytes(dest, data);
        return result;
    }

    public static string PatchGate(string path)
    {
        byte[] data = File.ReadAllBytes(path);
        string result = ApplyGate(data, ParseSections(data));
        File.WriteAllBytes(path, data);
        return result;
    }

    const uint GateRva = 0x737CD8D;
    const uint EnforcedRva = 0x471029;
    const uint ExpiryStateRva = 0x3BABE6;
    const uint ExpiryTailRva = 0x3BABE8;
    const uint KrispHostRva = 0xE5D281B;

    private static string ApplyGate(byte[] data, List<Section> secs)
    {
        int gate = RvaToOff(secs, GateRva);
        int enf = RvaToOff(secs, EnforcedRva);
        int st = RvaToOff(secs, ExpiryStateRva);
        int tl = RvaToOff(secs, ExpiryTailRva);
        if (gate < 0 || enf < 0 || st < 0 || tl < 0) return " gate=skip";
        int done = 0;
        if (data[gate] == 0xB0 && data[gate + 1] == 0x02 && data[gate + 2] == 0xC3) done |= 1;
        else if (data[gate] == 0x55 && data[gate + 1] == 0x56 && data[gate + 2] == 0x57)
        {
            data[gate] = 0xB0; data[gate + 1] = 0x02; data[gate + 2] = 0xC3; done |= 1;
        }
        if (data[enf] == 0x31 && data[enf + 1] == 0xC0 && data[enf + 2] == 0xC3)
        {
            data[enf] = 0x48; data[enf + 1] = 0x83; data[enf + 2] = 0xEC;
        }
        bool exp = data[st] == 0x89 && data[st + 1] == 0x01 && data[st + 2] == 0x48 && data[st + 3] == 0x89 && data[st + 4] == 0xC8 && data[st + 5] == 0xC3;
        if (!exp && data[tl] == 0x89 && data[tl + 1] == 0x01 && data[tl + 2] == 0x48 && data[tl + 3] == 0x89 && data[tl + 4] == 0xC8 && data[tl + 5] == 0xC3)
        {
            Array.Copy(data, tl, data, st, 6);
            exp = true;
        }
        if (exp) done |= 4;
        int krisp = ApplyKrisp(data, secs);
        return " gate=" + done + " krisp=" + krisp;
    }

    private static int ApplyKrisp(byte[] data, List<Section> secs)
    {
        int off = RvaToOff(secs, KrispHostRva);
        if (off < 0 || off + 9 > data.Length) return 0;
        if (data[off] == 0xC6 && data[off + 1] == 0x01 && data[off + 2] == 0x02 &&
            data[off + 3] == 0xB8 && data[off + 4] == 0x02 && data[off + 5] == 0x00 &&
            data[off + 6] == 0x00 && data[off + 7] == 0x00 && data[off + 8] == 0xC3) return 2;
        if (data[off] == 0x55 && data[off + 1] == 0x41 && data[off + 2] == 0x57 &&
            data[off + 3] == 0x41 && data[off + 4] == 0x56 && data[off + 5] == 0x56 &&
            data[off + 6] == 0x57 && data[off + 7] == 0x53)
        {
            byte[] patched = { 0xC6, 0x01, 0x02, 0xB8, 0x02, 0x00, 0x00, 0x00, 0xC3 };
            Array.Copy(patched, 0, data, off, 9);
            return 1;
        }
        return 0;
    }

    private static List<Section> ParseSections(byte[] data)
    {
        uint pe = BitConverter.ToUInt32(data, 0x3C);
        int coff = (int)pe + 4;
        int nsec = BitConverter.ToUInt16(data, coff + 2);
        int optsize = BitConverter.ToUInt16(data, coff + 16);
        int opt = coff + 20;
        List<Section> secs = new List<Section>();
        int so = opt + optsize;
        for (int i = 0; i < nsec; i++)
        {
            int o = so + i * 40;
            Section s = new Section();
            s.VSize = BitConverter.ToUInt32(data, o + 8);
            s.Va = BitConverter.ToUInt32(data, o + 12);
            s.RawSize = BitConverter.ToUInt32(data, o + 16);
            s.RawPtr = BitConverter.ToUInt32(data, o + 20);
            secs.Add(s);
        }
        return secs;
    }

    public static string PatchIcons(string path, string hex)
    {
        byte[] data = File.ReadAllBytes(path);
        string result = PatchIconResources(data, hex);
        File.WriteAllBytes(path, data);
        return result;
    }

    private static string PatchIconResources(byte[] data, string hex)
    {
        uint pe = BitConverter.ToUInt32(data, 0x3C);
        int coff = (int)pe + 4;
        int optsize = BitConverter.ToUInt16(data, coff + 16);
        int opt = coff + 20;
        ushort magic = BitConverter.ToUInt16(data, opt);
        int dd = opt + (magic == 0x10B ? 96 : 112);
        uint resRva = BitConverter.ToUInt32(data, dd + 16);

        List<Section> secs = ParseSections(data);
        int resOff = RvaToOff(secs, resRva);
        if (resOff < 0) return "icons=0 skipped=0";

        List<Entry> entries = new List<Entry>();
        Walk(data, resOff, 0, new List<uint>(), entries, secs);

        Dictionary<uint, int> newSizes = new Dictionary<uint, int>();
        int patchedIcons = 0;
        int skipped = 0;

        foreach (Entry e in entries)
        {
            if (e.IsGroup) continue;
            if (e.DataOff < 0 || e.Size < 8) continue;
            if (!IsPng(data, e.DataOff)) continue;
            byte[] newPng = RecolorPng(data, e.DataOff, e.Size, hex);
            if (newPng == null) { skipped++; continue; }
            if (newPng.Length <= e.Size)
            {
                Array.Clear(data, e.DataOff, e.Size);
                Array.Copy(newPng, 0, data, e.DataOff, newPng.Length);
                WriteU32(data, e.LeafOff + 4, (uint)newPng.Length);
                newSizes[e.Id] = newPng.Length;
                patchedIcons++;
            }
            else
            {
                skipped++;
            }
        }

        foreach (Entry e in entries)
        {
            if (!e.IsGroup) continue;
            if (e.DataOff < 0 || e.Size < 6) continue;
            int count = BitConverter.ToUInt16(data, e.DataOff + 4);
            for (int i = 0; i < count; i++)
            {
                int eo = e.DataOff + 6 + i * 14;
                if (eo + 14 > e.DataOff + e.Size) break;
                ushort nid = BitConverter.ToUInt16(data, eo + 12);
                int len;
                if (newSizes.TryGetValue((uint)nid, out len))
                    WriteU32(data, eo + 8, (uint)len);
            }
        }

        return string.Format("icons={0} skipped={1}", patchedIcons, skipped);
    }

    public static string ExportIcons(string path, string outFile)
    {
        byte[] data = File.ReadAllBytes(path);
        List<Section> secs = ParseSections(data);
        List<Entry> entries = CollectIconEntries(data, secs);
        int groups = 0;
        int icons = 0;
        using (FileStream fs = File.Create(outFile))
        using (BinaryWriter bw = new BinaryWriter(fs))
        {
            bw.Write(Encoding.ASCII.GetBytes("PXIC1"));
            List<Entry> groupEntries = new List<Entry>();
            foreach (Entry e in entries) if (e.Type == 14) groupEntries.Add(e);
            bw.Write(groupEntries.Count);
            foreach (Entry e in groupEntries)
            {
                bw.Write(e.Id);
                bw.Write(e.DataOff);
                bw.Write(e.Size);
                bw.Write(data, e.DataOff, e.Size);
                groups++;
            }
            List<Entry> iconEntries = new List<Entry>();
            foreach (Entry e in entries) if (e.Type == 3) iconEntries.Add(e);
            bw.Write(iconEntries.Count);
            foreach (Entry e in iconEntries)
            {
                bw.Write(e.Id);
                bw.Write(e.DataOff);
                bw.Write(e.Size);
                bw.Write(data, e.DataOff, e.Size);
                icons++;
            }
        }
        return string.Format("groups={0} icons={1}", groups, icons);
    }

    public static string ImportIcons(string path, string inFile)
    {
        if (!File.Exists(inFile)) return "no baseline";
        byte[] data = File.ReadAllBytes(path);
        List<Section> secs = ParseSections(data);
        List<Entry> entries = CollectIconEntries(data, secs);
        int restored = 0;
        int skipped = 0;
        using (FileStream fs = File.OpenRead(inFile))
        using (BinaryReader br = new BinaryReader(fs))
        {
            string magic = Encoding.ASCII.GetString(br.ReadBytes(5));
            if (magic != "PXIC1") return "bad baseline";
            int groupCount = br.ReadInt32();
            for (int i = 0; i < groupCount; i++) RestoreEntry(data, entries, br, 14, ref restored, ref skipped);
            int iconCount = br.ReadInt32();
            for (int i = 0; i < iconCount; i++) RestoreEntry(data, entries, br, 3, ref restored, ref skipped);
        }
        File.WriteAllBytes(path, data);
        return string.Format("restored={0} skipped={1}", restored, skipped);
    }

    private static void RestoreEntry(byte[] data, List<Entry> entries, BinaryReader br, uint type, ref int restored, ref int skipped)
    {
        int id = br.ReadInt32();
        int offset = br.ReadInt32();
        int size = br.ReadInt32();
        byte[] bytes = br.ReadBytes(size);
        Entry found = null;
        foreach (Entry e in entries)
        {
            if (e.Type == type && e.Id == (uint)id) { found = e; break; }
        }
        if (found != null && found.DataOff == offset && size > 0 && offset >= 0 && offset + size <= data.Length)
        {
            Array.Copy(bytes, 0, data, offset, size);
            WriteU32(data, found.LeafOff + 4, (uint)size);
            restored++;
        }
        else
        {
            skipped++;
        }
    }

    private static List<Entry> CollectIconEntries(byte[] data, List<Section> secs)
    {
        uint pe = BitConverter.ToUInt32(data, 0x3C);
        int coff = (int)pe + 4;
        int optsize = BitConverter.ToUInt16(data, coff + 16);
        int opt = coff + 20;
        ushort magic = BitConverter.ToUInt16(data, opt);
        int dd = opt + (magic == 0x10B ? 96 : 112);
        uint resRva = BitConverter.ToUInt32(data, dd + 16);
        int resOff = RvaToOff(secs, resRva);
        List<Entry> entries = new List<Entry>();
        if (resOff >= 0) Walk(data, resOff, 0, new List<uint>(), entries, secs);
        return entries;
    }

    private static string PatchData(byte[] data, string hex, string newAumid, string oldAumid)
    {
        List<Section> secs = ParseSections(data);
        string iconResult = string.IsNullOrEmpty(hex) ? "icons=0 skipped=0" : PatchIconResources(data, hex);

        int aumidCount = 0;
        string oldId = string.IsNullOrEmpty(oldAumid) ? OldAumid : oldAumid;
        if (!string.IsNullOrEmpty(newAumid) && newAumid.Length == oldId.Length)
        {
            byte[] oldB = Encoding.ASCII.GetBytes(oldId);
            byte[] newB = Encoding.ASCII.GetBytes(newAumid);
            for (int i = 0; i <= data.Length - oldB.Length; i++)
            {
                bool match = true;
                for (int j = 0; j < oldB.Length; j++)
                {
                    if (data[i + j] != oldB[j]) { match = false; break; }
                }
                if (match)
                {
                    Array.Copy(newB, 0, data, i, newB.Length);
                    aumidCount++;
                    i += oldB.Length - 1;
                }
            }
        }

        string gate = ApplyGate(data, secs);
        return string.Format("{0} aumid={1}{2}", iconResult, aumidCount, gate);
    }

    private static void WriteU32(byte[] data, int off, uint val)
    {
        data[off] = (byte)(val & 0xFF);
        data[off + 1] = (byte)((val >> 8) & 0xFF);
        data[off + 2] = (byte)((val >> 16) & 0xFF);
        data[off + 3] = (byte)((val >> 24) & 0xFF);
    }

    private static bool IsPng(byte[] data, int off)
    {
        if (off + 8 > data.Length) return false;
        return data[off] == 0x89 && data[off + 1] == 0x50 && data[off + 2] == 0x4E && data[off + 3] == 0x47;
    }

    private static int RvaToOff(List<Section> secs, uint rva)
    {
        foreach (Section s in secs)
        {
            uint size = Math.Max(s.VSize, s.RawSize);
            if (rva >= s.Va && rva < s.Va + size)
                return (int)(s.RawPtr + (rva - s.Va));
        }
        return -1;
    }

    private static void Walk(byte[] data, int baseOff, int dirOff, List<uint> path, List<Entry> entries, List<Section> secs)
    {
        int o = baseOff + dirOff;
        int named = BitConverter.ToUInt16(data, o + 12);
        int ids = BitConverter.ToUInt16(data, o + 14);
        int total = named + ids;
        for (int i = 0; i < total; i++)
        {
            int e = o + 16 + i * 8;
            uint name = BitConverter.ToUInt32(data, e);
            uint off2 = BitConverter.ToUInt32(data, e + 4);
            List<uint> np = new List<uint>(path);
            np.Add(name & 0x7FFFFFFF);
            if ((off2 & 0x80000000) != 0)
            {
                Walk(data, baseOff, (int)(off2 & 0x7FFFFFFF), np, entries, secs);
            }
            else
            {
                int leaf = baseOff + (int)off2;
                uint rva = BitConverter.ToUInt32(data, leaf);
                uint size = BitConverter.ToUInt32(data, leaf + 4);
                Entry ent = new Entry();
                ent.LeafOff = leaf;
                ent.DataOff = RvaToOff(secs, rva);
                ent.Size = (int)size;
                ent.Type = (np.Count > 0 ? np[0] : 0);
                ent.IsGroup = (np.Count > 0 && np[0] == 14);
                ent.Id = (np.Count > 1 ? np[1] : 0);
                entries.Add(ent);
            }
        }
    }

    private static byte[] RecolorPng(byte[] data, int off, int size, string hex)
    {
        try
        {
            using (MemoryStream srcMs = new MemoryStream(data, off, size, false))
            using (Bitmap raw = new Bitmap(srcMs))
            {
                int w = raw.Width, h = raw.Height;
                using (Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb))
                {
                    using (Graphics g = Graphics.FromImage(bmp))
                    {
                        g.CompositingMode = System.Drawing.Drawing2D.CompositingMode.SourceCopy;
                        g.DrawImage(raw, 0, 0, w, h);
                    }

                    int tr = Convert.ToInt32(hex.Substring(0, 2), 16);
                    int tg = Convert.ToInt32(hex.Substring(2, 2), 16);
                    int tb = Convert.ToInt32(hex.Substring(4, 2), 16);
                    double th, ts, tv;
                    RgbToHsv(tr, tg, tb, out th, out ts, out tv);

                    double maxv = 0.0;
                    for (int y = 0; y < h; y++)
                    {
                        for (int x = 0; x < w; x++)
                        {
                            Color c = bmp.GetPixel(x, y);
                            if (c.A == 0) continue;
                            double hh, ss, vv;
                            RgbToHsv(c.R, c.G, c.B, out hh, out ss, out vv);
                            if (ss >= 0.20 && vv > maxv) maxv = vv;
                        }
                    }
                    if (maxv <= 0.0) maxv = 1.0;

                    for (int y = 0; y < h; y++)
                    {
                        for (int x = 0; x < w; x++)
                        {
                            Color c = bmp.GetPixel(x, y);
                            if (c.A == 0) continue;
                            double hh, ss, vv;
                            RgbToHsv(c.R, c.G, c.B, out hh, out ss, out vv);
                            if (ss < 0.12 || vv < 0.04) continue;
                            double nv = tv * (vv / maxv);
                            if (nv > 1.0) nv = 1.0;
                            if (nv < 0.0) nv = 0.0;
                            int rr, gg, bb;
                            HsvToRgb(th, ts, nv, out rr, out gg, out bb);
                            bmp.SetPixel(x, y, Color.FromArgb(c.A, rr, gg, bb));
                        }
                    }

                    using (MemoryStream ms = new MemoryStream())
                    {
                        bmp.Save(ms, ImageFormat.Png);
                        return ms.ToArray();
                    }
                }
            }
        }
        catch
        {
            return null;
        }
    }

    private static void RgbToHsv(int r, int g, int b, out double h, out double s, out double v)
    {
        double rr = r / 255.0, gg = g / 255.0, bb = b / 255.0;
        double max = Math.Max(rr, Math.Max(gg, bb));
        double min = Math.Min(rr, Math.Min(gg, bb));
        v = max;
        double d = max - min;
        s = max == 0 ? 0 : d / max;
        if (d == 0) { h = 0; return; }
        if (max == rr) h = ((gg - bb) / d) % 6.0;
        else if (max == gg) h = ((bb - rr) / d) + 2.0;
        else h = ((rr - gg) / d) + 4.0;
        h /= 6.0;
        if (h < 0) h += 1.0;
    }

    private static void HsvToRgb(double h, double s, double v, out int r, out int g, out int b)
    {
        double c = v * s;
        double hp = h * 6.0;
        double x = c * (1.0 - Math.Abs((hp % 2.0) - 1.0));
        double rr = 0, gg = 0, bb = 0;
        if (hp < 1) { rr = c; gg = x; }
        else if (hp < 2) { rr = x; gg = c; }
        else if (hp < 3) { gg = c; bb = x; }
        else if (hp < 4) { gg = x; bb = c; }
        else if (hp < 5) { rr = x; bb = c; }
        else { rr = c; bb = x; }
        double m = v - c;
        r = (int)Math.Round((rr + m) * 255.0);
        g = (int)Math.Round((gg + m) * 255.0);
        b = (int)Math.Round((bb + m) * 255.0);
    }
}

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

    $LauncherExeB64 = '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aWcAa2V5AHZhcmlhYmxlAFN5c3RlbS5SdW50aW1lLkNvbXBpbGVyU2VydmljZXMAQ29tcGlsYXRpb25SZWxheGF0aW9uc0F0dHJpYnV0ZQAuY3RvcgBSdW50aW1lQ29tcGF0aWJpbGl0eUF0dHJpYnV0ZQBTVEFUaHJlYWRBdHRyaWJ1dGUAU3lzdGVtLklPAEZpbGUARXhpc3RzAFN0cmluZ0NvbXBhcmVyAGdldF9PcmRpbmFsSWdub3JlQ2FzZQBJRXF1YWxpdHlDb21wYXJlcmAxAFJlYWRBbGxMaW5lcwBTdHJpbmcASW5kZXhPZgBTdWJzdHJpbmcAVHJpbQBzZXRfSXRlbQBUcnlHZXRWYWx1ZQBJc051bGxPckVtcHR5AFBhdGgAR2V0RGlyZWN0b3J5TmFtZQBzZXRfVXNlU2hlbGxFeGVjdXRlAHNldF9DcmVhdGVOb1dpbmRvdwBzZXRfV29ya2luZ0RpcmVjdG9yeQBQcm9jZXNzAFN0YXJ0AFN5c3RlbS5Db2xsZWN0aW9ucy5TcGVjaWFsaXplZABTdHJpbmdEaWN0aW9uYXJ5AGdldF9FbnZpcm9ubWVudFZhcmlhYmxlcwAAAAAAB2UAeABlAAAPdwBvAHIAawBkAGkAcgAAC2wAbwBjAGEAbAAAGUwATwBDAEEATABBAFAAUABEAEEAVABBAAAPcgBvAGEAbQBpAG4AZwAAD0EAUABQAEQAQQBUAEEAAAlkAGEAdABhAAAnTABJAEIARABJAFMAQwBPAFIARABfAEQAQQBUAEEAXwBEAEkAUgAAAAAAHVYL9yiCVEaMdctEuq8gsQAIt3pcVhk04IkFAAEBHQ4NAAQBEgkVEg0CDg4ODgQgAQEIAyAAAQQBAAAABAABAg4EAAASIQYVEg0CDg4JIAEBFRIlARMABQABHQ4OBCABCAMFIAIOCAgDIAAOBCABDggHIAIBEwATAQggAgITABATAQQAAQ4OBCABAQ4EIAEBAgYAARIxEgkTBwoOFRINAg4ODggODhIJAh0OCAQgABI1BSACAQ4OBAcCDgIIAQAIAAAAAAAeAQABAFQCFldyYXBOb25FeGNlcHRpb25UaHJvd3MBeCgAAAAAAAAAAAAAjigAAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAoAAAAAAAAAABfQ29yRXhlTWFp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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAAAwAAACgOAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA='
    $BaseIconsB64 = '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'
    $BaseCrashB64 = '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'
    $LocatorsB64 = 'eyJrZXkiOiJkOGI5ZDczOGM4ZDM0NWUxOjUyNjMzMzg4MDoxNzk2Njk3NTI4NTkxNjI5NTAwOjE2MDg4NDk4NTk5NTk1MzA5NDMxIiwiYmFzZSI6MTQwNzAwNzEzMDI5NjMyLCJlbmQiOjE0MDcwMTIzOTY0MzEyMCwicmVzdWx0cyI6eyJhdXRvY29tcGxldGU6OmF1dG9jb21wbGV0ZSI6eyJPayI6eyJhYnNlbnQiOls2NCw4OCwxMTIsMTM2LDE2MCwxODQsMjA4LDIzMiwyNjRdLCJidWlsZCI6MTQwNzAwNzI0MzE1ODYxLCJpbnNlcnQiOjQwLCJpdGVtX3NpemUiOjMwNCwiaXRlbXMiOjU2LCJsYWJlbCI6MTYsIm5vbmUiOjIsInF1ZXJ5IjozMiwic3RhdGVfc2l6ZSI6MTg0LCJ0cmlnZ2VyIjoxNzZ9fSwiYnVpbGRfZXhwaXJ5OjpzdGF0ZSI6eyJFcnIiOiJidWlsZCBleHBpcnkgc3RhdGUgbWF0Y2hlZCAwIHRpbWVzIn0sImNhbGxfaWRsZTo6ZG1faWRsZSI6eyJPayI6MTQwNzAwODk2NDEwNjg4fSwiY2FsbF9pZGxlOjpndWlsZF9hZmsiOnsiT2siOnsiZGlzY29ubmVjdF9wb2xsIjoxNDA3MDA5NTEzODQ3MzYsIm1vdmVfcG9sbCI6MTQwNzAwOTUxMzg0Mzg0fX0sImNhbGxzOjpjYWxsX2J1dHRvbnMiOnsiT2siOnsiZnVuYyI6MTQwNzAwOTQzNTI3MjY0LCJ2aWRlbyI6MzJ9fSwiY2hhbm5lbDo6Y2hhbm5lbF9yb3ciOnsiT2siOnsiYXJncyI6eyJhcHAiOjQ5NDQsIndpbmRvdyI6NDg1Nn0sImNoYW5uZWwiOjUwMzIsImZyYW1lIjp7IlJlZyI6NTh9LCJmdW5jIjoxNDA3MDA3MjQ4MzU2NTUsImxhYmVsIjoyNTYsIm5hbWUiOjMwMjQsInNldHRlciI6MTQwNzAwNzI0ODc3MTAzLCJzaXRlIjoxNDA3MDA3MjQ4NDk0OTh9fSwiY2hhbm5lbDo6Y2hhbm5lbF9zaWRlYmFyIjp7Ik9rIjp7ImNvbHVtbiI6MTQwNzAwODQ5OTM3MzY4LCJjb2x1bW5fc2l0ZSI6MTQwNzAwODQ5OTM3Mzc3LCJnYXRlIjp7IkNhbGwiOnsiY292ZXJlZCI6MTQwNzAwNzE4NTA1NDQxLCJzaXRlIjoxNDA3MDA4NDk0OTE0MDJ9fSwicHVibGlzaCI6MTQwNzAwODQ5OTM3OTQ3LCJyYWlsIjoxNDA3MDA3MTg1MDU0NDEsIndpZHRoIjoxNDA3MDA4NDk5Mzc0MTV9fSwiY2hhbm5lbDo6Y2hhbm5lbF90b29sYmFyIjp7Ik9rIjp7ImFwcGVuZCI6MTQwNzAwODYzNjA1MTYwLCJidXR0b24iOjE0MDcwMDg1MDA3MDc2MSwiYnV0dG9uX3NpemUiOjE1NzYsIm1lbWJlcnNfaWQiOjE0MDcwMTA4NTQzNjIzNywib25fY2xpY2siOjE1MjAsInRvb2xiYXJfc2l6ZSI6MTM2fX0sImNoYXQ6OnBhbmVfY29tbWFuZHMiOnsiT2siOnsiZWRpdCI6MTQwNzAwODQyNDQ1MTE0LCJwYW5lX3R5cGUiOls1Miw3MCwyNDEsMjQ3LDc4LDcwLDE3Miw3OSwxNDcsMjIwLDQzLDE5NSwyMTcsNzUsMjM3LDY0XSwicmVwbHkiOjE0MDcwMDg0MjQ0NTQzMn19LCJjbGlja2FibGU6OmNsaWNrYWJsZSI6eyJPayI6eyJpbm5lciI6MzkyLCJpbm5lcl9zaXplIjoxMzYsImludG9fYW55IjoxNDA3MDA3MTg5MTUwMDgsIm5ldyI6MTQwNzAwODY2ODExMjAwLCJzaXplIjo2NTYsInRvb2x0aXAiOjY1MX19LCJjb21tYW5kczo6Y2xpZW50X25ldyI6eyJPayI6MTQwNzAwNzEzNDI0NDc1fSwiY29tbWFuZHM6OmNvbW1hbmRzIjp7Ik9rIjp7InBlbmRpbmdfZ2V0IjoxNDA3MDA3MjQzMTUzMTIsInJ1bm5lciI6MTQwNzAwNzI4OTI1NDI0fX0sImNvbXBvc2VyOjpjb21wb3Nlcl9idXR0b25zIjp7Ik9rIjoxNDA3MDA4NDU4ODAyOTJ9LCJjb21wb3Nlcjo6Y29tcG9zZXJfZ2lmdCI6eyJPayI6eyJsZW4iOjIsInBhdGNoZWQiOlsxNDQsMjMzLDAsMF0sInNoaXBwZWQiOlsxNSwxMzMsMCwwXSwic2l0ZSI6MTQwNzAwODQ1ODgzMjEwfX0sImNvdW50czo6aG9tZV9iYWRnZSI6eyJPayI6eyJmcmllbmRfcmVxdWVzdHMiOiJDYWxsZWQiLCJmdW5jIjoxNDA3MDA5MjI3MDIwODB9fSwiY291bnRzOjpob21lX2NvdW50Ijp7Ik9rIjp7ImZyaWVuZF9yZXF1ZXN0cyI6IkNhbGxlZCIsImZ1bmMiOjE0MDcwMDkyMjY0ODI4OH19LCJjb3VudHM6OnBlbmRpbmdfY291bnRzIjp7Ik9rIjp7ImJhZGdlcyI6WzE0MDcwMDcxOTc2MDM1OCwxNDA3MDA3MTk3NTI5ODhdLCJmcmllbmRfcmVxdWVzdHMiOjE0MDcwMDcxOTcxMDE5MiwibWVzc2FnZV9yZXF1ZXN0cyI6MTQwNzAwNzE3Mzg5MzYwfX0sImNvdW50czo6cmVsYXRpb25zaGlwX2NvdW50cyI6eyJPayI6WzE0MDcwMDcyMDUxMjgwMF19LCJkaXNtaXNzX3N0YWNrOjpkaXNtaXNzX3N0YWNrIjp7Ik9rIjp7ImJ1aWxkIjoxNDA3MDA3Mjk1NzU2MjQsImtpbmQiOjE1LCJvbl9kaXNtaXNzIjoxNDA3MDEwMjY1MDQ0OTYsInJlZ2lzdGVyIjoxNDA3MDA4ODAwNDAwOTZ9fSwiZmF2b3JpdGVfbWVkaWE6OmZhdm9yaXRlX21lZGlhIjp7Ik9rIjp7ImFjY2Vzc29yeSI6MTQwNzAwODQxMTEwNTE4LCJhbmltYXRlZF9jYWxsIjoxNDA3MDA3MjU2MDY2OTQsImFuaW1hdGlvbiI6ODAsImJ1aWxkIjoxNDA3MDA3MjU2MDU3NzksImNsaWNrYWJsZSI6MTQwNzAwODM4NzQ2MzA2LCJlbWJlZF9hbmltYXRlZF9jYWxsIjoxNDA3MDA5MTI4ODUwMTYsImZhdm9yaXRlIjo0ODgsImdpZiI6eyJoZWlnaHQiOjUyLCJzaXplIjo2NCwic3JjIjoyNCwidXJsIjowLCJ2aWRlbyI6NTYsIndpZHRoIjo0OH0sImdpZl9mb3JtYXQiOjIsImhlaWdodCI6NTYwLCJpbWFnZV9raW5kIjowLCJpdGVtX3NpemUiOjcwNCwia2luZCI6Njk4LCJwb3N0ZXIiOnsiY29tcG9uZW50IjoxNDA3MDA5MzQ0NDA3MTksImNvbnRleHRfY2xvbmUiOjE0MDcwMDgzOTk2NTU1NywiY29udGV4dF9kcm9wIjoxNDA3MDA4Mzc1NDMwNjgsImNvbnRleHRfc2l6ZSI6MjU2LCJjb3ZlciI6MTQwNzAwODQxMjc3NDg1LCJlbGVtZW50X3NpemUiOjIyNCwibm9kZV9uZXciOjE0MDcwMDgzODAwOTAwOCwicHVzaCI6MTQwNzAwOTM0Mzg1NzIyfSwicmVuZGVyIjoxNDA3MDA4NDEyNjI0NjcsInN0cmluZ19mcm9tX3NsaWNlIjoxNDA3MDA4NTUzMDk0OTYsInVybCI6MzIsInZpZGVvIjp7ImNoaWxkcmVuIjoxNDA3MDA4ODE5MjY4NjQsImNvbnRleHQiOjE2LCJkaXZfc2l6ZSI6MTM2LCJmYXZvcml0ZSI6NjAwLCJmaW5pc2giOjE0MDcwMDgzOTU3ODIyMCwiaWQiOjc0NCwibm9fYWNjZXNzb3J5IjoyLCJyZW5kZXIiOjE0MDcwMDgzOTU3NjQxNiwic2l6ZSI6NzY4LCJzcmMiOjQwOH0sIndpZHRoIjo1NTJ9fSwiZmllbGRzOjp0ZXh0X2ZpZWxkcyI6eyJPayI6eyJhcmNfZHJvcF9zbG93IjoxNDA3MDA4NjY3Nzc1MDQsImN4X25ld19tdWx0aWxpbmUiOjE0MDcwMDc0NjgyNjAzMiwiY3hfbmV3X3NpbmdsZSI6MTQwNzAwNzI4Mjg3ODQwLCJlbnRpdHlfZG93bmdyYWRlIjoxNDA3MDA3MTUwNzQ0MTYsImVudGl0eV9tYXBfZ2V0IjoxNDA3MDA3MTUxMDI0MTYsImxheW91dCI6eyJhcHBfZW50aXRpZXMiOjQwLCJwZW5kaW5nX3ZhbHVlIjo2NCwicGxhY2Vob2xkZXJzIjp7IkVsZW1lbnRzIjp7InRleHRfYXJlYSI6MjY0LCJ0ZXh0X2lucHV0Ijo0ODB9fSwidGV4dF9hcmVhX2VudGl0eSI6MzIwLCJ0ZXh0X2FyZWFfcm93cyI6NDAwLCJ0ZXh0X2FyZWFfc2l6ZSI6NDI0LCJ0ZXh0X2lucHV0X2VudGl0eSI6NjQ4LCJ0ZXh0X2lucHV0X3NpemUiOjc2MCwid2Vha19wdHIiOjh9LCJzZXRfdmFsdWUiOjE0MDcwMDczNjkxNTk4OCwidGV4dF9hcmVhX2ludG9fYW55IjoxNDA3MDA4NzU0NDcwNzIsInRleHRfYXJlYV9uZXciOjE0MDcwMDg3MzQ3ODM2OCwidGV4dF9nZXQiOjE0MDcwMDg3NzQwMDg5NiwidGV4dF9pbnB1dF9pbnRvX2FueSI6MTQwNzAwODcwNzg4NDAwLCJ0ZXh0X2lucHV0X25ldyI6MTQwNzAwODY5Mzk4MzM2LCJ1cGRhdGVfZW50aXR5X2R5biI6MTQwNzAwNzE1MDk5NzkyLCJ3ZWFrX2Ryb3AiOjE0MDcwMDc1MTY5MDc4NH19LCJmb2xkZXJfaWNvbjo6Zm9sZGVyX2dyaWQiOnsiT2siOnsiYXJncyI6MTAsImZvbGRlcl9pZCI6MTQwNzAwNzcyNTQ5MjgwLCJncmlkIjoxNDA3MDA3NzIyMDg2MzUsImlkIjp7ImtleV9hdCI6OCwidGFnIjo1LCJ0YWdfYXQiOjB9LCJsYXllciI6MTQwNzAwODc3NzA0ODQ4LCJsYXlvdXQiOnsiaW1hZ2UiOjEsInNpemUiOjU2LCJzb3VyY2UiOjMyfSwibWFza19zaXplIjo0NDAsInNvdXJjZSI6MTQwNzAwOTMwMjQ2MTI4fX0sImZvcndhcmQ6OnN0YXlfYWZ0ZXJfZm9yd2FyZCI6eyJPayI6eyJsZW4iOjEsInBhdGNoZWQiOlsxOTUsMCwwLDBdLCJzaGlwcGVkIjpbNzIsMCwwLDBdLCJzaXRlIjoxNDA3MDA4Mzk4Mjk5MjN9fSwiZnJhbWVzOjp3aW5kb3dfZnJhbWVzIjp7Ik9rIjp7ImRhbWFnZV9zd2l0Y2giOjE0MDcwMTEzNTQzMDMzNiwibmVlZHNfcHJlc2VudCI6MTM3NjAsInByZXNlbnQiOjE0MDcwMDcyMTgyNzA3Mn19LCJnYXRld2F5OjpkaXNwYXRjaF9vYnNlcnZlcnMiOnsiT2siOnsibG9jayI6MjkxMDQsInJlZ2lzdGVyIjoxNDA3MDA3MTM3NDkyMDB9fSwiZ2F0ZXdheTo6cmVjdiI6eyJPayI6eyJzdHJlYW1zIjpbeyJwb2xsX25leHQiOjE0MDcwMDk4OTkxMzk2OCwic2xvdHMiOlsxNDA3MDExMTk4NDczNjBdfSx7InBvbGxfbmV4dCI6MTQwNzAwOTg5OTE0ODk2LCJzbG90cyI6WzE0MDcwMTExOTg0NzMyMF19XX19LCJnYXRld2F5OjpzZW5kIjp7Ik9rIjp7Im9rX3RhZyI6MTg0NDY3NDQwNzM3MDk1NTE2MTQsInN0YXJ0X3NlbmRfZm4iOjE0MDcwMDk4OTkxOTY0OCwic3RhcnRfc2VuZF9zbG90cyI6WzE0MDcwMTExOTg0NzI3Ml19fSwiZ2lmX21lbnU6OmdpZl9pdGVtIjp7Ik9rIjp7ImNsb25lIjoxNDA3MDA3ODQ3NDE2NjIsImdpZl9zcmMiOjcyLCJoZWlnaHQiOjEyNCwic3JjIjo0OCwidXJsIjoyNCwid2lkdGgiOjEyMH19LCJnaWZfbWVudTo6Z2lmX21lbnUiOnsiT2siOnsiYnVpbGQiOjE0MDcwMDc4NTQzNDIwNiwiZW50cnkiOjEyMCwiZW50cnlfc2l6ZSI6NTYsImljb24iOjgsImljb25fdGFnIjo1LCJpdGVtX25ldyI6MTQwNzAwODY2MTcwNDc5LCJpdGVtX3NpemUiOjIwMCwibWVudV9zaXplIjoxNjgsIm9uX2NsaWNrIjoxNDA3MDA3ODMyMzEyOTYsInB1c2giOjE0MDcwMDg2NjE3MzMwNCwid2l0aF9pY29uIjoxNDA3MDA4NzM3OTI3Njh9fSwiZ2lmX3BpY2tlcjo6Z2lmX3BpY2tlciI6eyJPayI6eyJoZWFkZXJfcm93IjoxNDA3MDA3ODU1NTU4MzYsInJlbmRlciI6MTQwNzAwNzg1NTUyNDExLCJzZWFyY2hfYmFyIjoxNDA3MDA3ODM1OTk4ODR9fSwiZ3B1aTo6YXBwX2JvcnJvdyI6eyJPayI6eyJhcHBfcHRyIjoxMjgsImFwcF90aGlzIjo3NjgsImJvcnJvd19mbGFnIjoxMjAsImVudGl0aWVzIjp7ImFwcF9lbnRpdGllcyI6NDAsImdlbmVyYXRpb24iOjQsImxlbiI6MTYsInB0ciI6OCwic3RyaWRlIjoyNCwidmFjYW50IjowLCJ2YWNhbnRfbWFzayI6MjU1fSwiZmluaXNoX3VwZGF0ZSI6MTQwNzAwNzE1MDc0NzUyLCJwb3N0X3VwZGF0ZSI6MTQwNzAwNzEzOTY2NzIwLCJwb3N0X3VwZGF0ZV9hcmciOiJBcHAiLCJxdWl0dGluZyI6MTY1MSwic3Ryb25nX2Ryb3AiOjE0MDcwMDkyOTk2ODQwMCwidXBkYXRlX2RlcHRoIjoxNTEyfX0sImdwdWk6OmNvbXBvc2VyX2lucHV0Ijp7Ik9rIjp7ImFjdGl2ZSI6MTM3MzYsImVkaXRvciI6NTg5NiwiaW5zZXJ0IjoxNDA3MDA3NDYyMDE4OTV9fSwiZ3B1aTo6aG92ZXJfc3R5bGUiOnsiT2siOnsiZGVmYXVsdCI6bnVsbCwic2xvdCI6MTEyMH19LCJncHVpOjp2aWV3X25vdGlmeSI6eyJPayI6eyJlbnRpdHlfc3RhY2tfbGVuIjoxMDcyMCwiZW50aXR5X3N0YWNrX3B0ciI6MTA3MTIsIm5vdGlmeSI6MTQwNzAwNzE3MDA4MDk2fX0sImdwdWk6OndpbmRvd192YWxpZGF0aW9uIjp7Ik9rIjo2NjQwfSwiZ3B1aV9sYXlvdXQ6OmdwdWlfbGF5b3V0cyI6eyJPayI6eyJidXR0b24iOnsib25fY2xpY2siOjY4OCwic2NhbGUiOjc4OSwic2l6ZSI6ODAwLCJ2YXJpYW50Ijo3OTZ9LCJkaXYiOnsiY2hpbGRyZW4iOjY0LCJpbnRlcmFjdGl2aXR5Ijo4LCJpbnRlcmFjdGl2aXR5X3NpemUiOjEyNTYsInNpemUiOjEzNn0sInN0eWxlIjp7ImFsaWduX2l0ZW1zIjo2MzMsImJhY2tncm91bmQiOjMzNiwiYm9yZGVyX2NvbG9yIjo1OTIsImJvcmRlcl93aWR0aHMiOlsyNzIsMjgwLDI4OCwyOTZdLCJieXRlcyI6NjQwLCJjb3JuZXJfcmFkaWkiOlszMDQsMzEyLDMyMCwzMjhdLCJkaXNwbGF5Ijo2MzEsImZsZXhfc2hyaW5rIjoyNDgsImZsZXhfd3JhcCI6NjMwLCJmb250X2ZhbWlseSI6OTYsImZvbnRfc2l6ZSI6NTYsImZvbnRfd2VpZ2h0Ijo0OCwiZ2FwIjpbNDQwLDQ0OF0sImluc2V0IjpbNDU2LDQ2NCw0NzIsNDgwXSwianVzdGlmeV9jb250ZW50Ijo2MzYsImxpbmVfaGVpZ2h0Ijo4OCwibWF4X3NpemUiOls1MjAsNTI4XSwibWluX3NpemUiOls1MDQsNTEyXSwibW91c2VfY3Vyc29yIjo2MzcsIm9wYWNpdHkiOjI1Niwib3ZlcmZsb3dfeCI6NjI0LCJvdmVyZmxvd195Ijo2MjUsInBhZGRpbmciOls0MDgsNDE2LDQyNCw0MzJdLCJwb3NpdGlvbiI6NjI5LCJyZXN0cmljdF9zY3JvbGwiOjYyOCwic2l6ZSI6WzQ4OCw0OTZdLCJ0ZXh0X2NvbG9yIjoxMzYsIndoaXRlX3NwYWNlIjoyMDV9LCJzd2l0Y2giOnsiZGVzY3JpcHRpb24iOjE3NiwibGFiZWwiOjE1Miwib25fY2hhbmdlIjo1NzYsInNpemUiOjYwMH19fSwiaGVhZGVyOjptZXNzYWdlX2hlYWRlciI6eyJPayI6eyJjaGlsZF9ub2RlIjoxNDA3MDA5MzQzODU2ODUsInNpdGVzIjpbeyJidWlsZGVyIjoxNDA3MDA4MzgyMDY5MjMsInByb2R1Y2VyIjoxNDA3MDA4MzgxNTE0NjIsInNpdGUiOjE0MDcwMDgzODE5NTgxNCwic2xvdCI6MzkyfSx7ImJ1aWxkZXIiOjE0MDcwMDgzODI0MjkxMywicHJvZHVjZXIiOjE0MDcwMDgzODE1MTQ2Miwic2l0ZSI6MTQwNzAwODM4MTk2Mzc1LCJzbG90Ijo5Njh9XSwic3ZnIjp7ImNvbG9yIjo4LCJuZXciOjE0MDcwMDcyNTY4MDE0NCwicHVzaCI6MTQwNzAwODM3MjU2NDI2LCJzaXplIjo1Nn19fSwiaGVhZGVyOjpuYW1lX2NvbG9yIjp7Ik9rIjp7InByb2R1Y2VycyI6WzE0MDcwMDgzODE1MTQ2Ml19fSwiaGVhZGVyOjpuYW1lX3N0eWxlIjp7Ik9rIjp7ImhlaWdodCI6MjIuMCwibGluZV9oZWlnaHQiOjE0MDcwMDkzNDQ4MTcyNywic2NhbGUiOjE0MDcwMDg0MDM0Nzk2OSwic3R5bGUiOjE5LCJ0eXBvZ3JhcGh5IjoxNDA3MDA5MzQ3MjcwMDV9fSwiaGVhZGVyOjpub2RlX3RleHQiOnsiT2siOnsiY29sb3IiOjE0MDcwMDkzNDcyNjgwMSwibmV3IjoxNDA3MDA4MzgwMDkwMDgsInB1c2giOjE0MDcwMDkzNDM4NTgzMX19LCJodHRwOjpodHRwX3RyYW5zcG9ydCI6eyJPayI6eyJob3N0X2FsbG9jIjoxNDA3MDA3MTMxMTEwNDAsImhvc3RfZGVhbGxvYyI6MTQwNzAwNzEzMTEyNjA4LCJwb2xsX2ZuIjoxNDA3MDA3MTczNTgwNDgsInBvbGxfc2xvdHMiOlsxNDA3MDExMTAwMDc3MTJdLCJyZXF1ZXN0Ijp7ImJvZHkiOjEyMCwibWV0aG9kIjoyNDgsInNpemUiOjM2MCwidXJsIjoxNzZ9LCJyZXNwb25zZSI6eyJPayI6eyJTdHJlYW1lZCI6eyJzdGF0dXMiOjQ0OH19fSwic2VuZF9mbiI6MTQwNzAwNzE3MzM1ODI0LCJzZW5kX3Nsb3RzIjpbMTQwNzAxMTEwMTQxMDMyXX19LCJpbWFnZTo6aW1nX2J1aWxkZXJzIjp7Ik9rIjp7ImludG9fYW55IjoxNDA3MDA3MjM1ODQ0MTYsIm5ldyI6MTQwNzAwODc5MTc3MzkyLCJzaXplIjoxMzY4LCJzdHlsZV9ib3giOjEwNDAsInRha2VzX2N4Ijp0cnVlfX0sImxvY2F0ZTo6YWNjZXNzX2VuZm9yY2VkIjp7Ik9rIjoxNDA3MDA3MTc2ODI3Mjl9LCJsb2NhdGU6OmFjY2Vzc19nYXRlIjp7Ik9rIjoxNDA3MDA4MzQxMjMxNDl9LCJsb2NhdGU6OmVtb2ppX2NoZWNrIjp7Ik9rIjp7ImFyZ3MiOjIsImNvbnRleHQiOjEsImZ1bmMiOjE0MDcwMDkxNTYxMDQ2NCwiaW50ZW50aW9uIjozNn19LCJsb2NhdGU6OmdwdWk6OmdwdWkiOnsiT2siOnsiYWN0aW9uX3JvdyI6MTQwNzAwNzI5NjQ2NTg5LCJhbGxvY19vcl9vb20iOjE0MDcwMDczMDU1MDgzNiwiYnV0dG9uX25ldyI6MTQwNzAwODY2ODEzNTYyLCJidXR0b25fb25fY2xpY2siOjE0MDcwMDcyOTAxMTc4OCwiY2FsbGVyX2xvYyI6MTQwNzAxMDI2NTYzNzA0LCJkaXZfY2hpbGRfYnV0dG9uIjoxNDA3MDA4NTk5NzEyMzgsImRpdl9jaGlsZF9kaXYiOjE0MDcwMDcxNjU0MDI4OCwiZGl2X2ZsZXgiOjE0MDcwMDcxODEwNDY4OCwiZGl2X2ZsZXhfY29sIjoxNDA3MDA3MTgxMDQ4MzIsImRpdl9pbnRvX2FueSI6MTQwNzAwNzE2NTAzNTY4LCJkaXZfbmV3IjoxNDA3MDA3MTY1MDA3ODQsImRpdl9wdXNoX2FueSI6MTQwNzAwODgyNzI5MTM2LCJkaXZfc3R5bGVfbXV0IjoxNDA3MDA3MTY1MDI2NzIsInN0cl9pbnRvX2FueSI6MTQwNzAwNzE5NjcyMDk2LCJzd2l0Y2hfZGVzYyI6MTQwNzAwODY5MzQzMTY4LCJzd2l0Y2hfaW50b19kaXYiOjE0MDcwMDcyOTU0NTI2MSwic3dpdGNoX2xhYmVsIjoxNDA3MDA3MjkxNTg2NzEsInN3aXRjaF9uZXciOjE0MDcwMDg2MzQwMDM5OCwic3dpdGNoX29uX2NoYW5nZSI6MTQwNzAwNzMxMjY2NTg2LCJ0ZXh0X2Jsb2NrIjoxNDA3MDA3Mjk0NTYzOTl9fSwibG9jYXRlOjptZWRpYV9mZXRjaCI6eyJPayI6MTQwNzAwNzI0NDMwODY0fSwibG9jYXRlOjpyZXNvbHZlX2ZvbnQiOnsiT2siOjE0MDcwMDcxOTEyMzE1Mn0sImxvY2F0ZTo6c2V0dGluZ3NfcGFnZV9jaGFuZ2VkIjp7Ik9rIjoxNDA3MDA3MjgyOTg1MTB9LCJsb2NhdGU6OnNldHRpbmdzX3NlY3Rpb24iOnsiT2siOnsiZnVuYyI6MTQwNzAwNzI4NDI2ODg0LCJwYWdlX29mZnNldCI6MTQ2OH19LCJsb2NhdGU6OnNldHRpbmdzX3NpZGViYXJfZ3JvdXAiOnsiT2siOnsiYWZ0ZXIiOjE0MDcwMTAyNjU2MzAwMCwiaGVhZGluZyI6MTQwNzAwNzI4MzY1MDc5LCJpY29ucyI6WzU0Nyw1MDYsNTQ3LDE2Nl0sImtpbmQiOjAsInNlcGFyYXRvciI6N319LCJsb2NhdGU6OnNldHRpbmdzX3NpZGViYXJfcm93cyI6eyJPayI6eyJjbGlja19vZmZzZXQiOjg4LCJjbGlja192dGFibGUiOjE0MDcwMTAyNjQ5OTgzMiwiZW50cnlfc2l6ZSI6MTY4LCJnZWFyIjo1NDcsInB1c2giOjE0MDcwMDczMDQ4MTMwMSwicm93IjoxNDA3MDA3Mjk0NTM3MTksInNlbGVjdGVkIjoxNDA3MDA3MjgzNDQxNTIsInNlbGVjdGVkX2NhbGwiOjE0MDcwMDczMDUxMjQ5Mywic2VsZWN0ZWRfdmlhIjpudWxsLCJzaWRlYmFyIjoxNDA3MDA3MzA1MDY3NjUsInNpZGViYXJfYXJncyI6NX19LCJsb2NhdGU6OnNldHRpbmdzX3RpdGxlIjp7Ik9rIjp7ImNhbGwiOjE0MDcwMDczMDU0MzAzMSwiaGVhZGVyIjoxNDA3MDA3MzA1NDI2MzIsIm5hbWUiOjE0MDcwMDcyODM2NTE4Nywic3RhdGVfYXJnIjoxLCJ0cmFuc2xhdGUiOjE0MDcwMDcxNTEzNDQ4MH19LCJsb2NhdGU6OnNldHRpbmdzX3Zpc2liaWxpdHkiOnsiT2siOlt7ImNtcCI6MTQwNzAwNzI4MzY0OTUzLCJsZW4iOjR9XX0sImxvY2F0ZTo6c3RhZmY6OnN0YWZmIjp7Ik9rIjp7ImNoZWNrIjpudWxsLCJmaWVsZCI6eyJ0YWciOjM2MzM2LCJ2YWx1ZSI6MzYzNDR9fX0sImxvY2F0ZTo6d2luZG93c19yZXN0YXJ0X3NjcmlwdCI6eyJPayI6MTQwNzAxMTEzMjE0MjI0fSwibWFuYV90aGVtZTo6bWFuYV90aGVtZSI6eyJPayI6eyJjb2xvcnNfc2l6ZSI6MzAwMCwiZHJvcF9pbl9wbGFjZSI6MTQwNzAwODc5MDkwNzIwLCJnZXRfbXV0IjoxNDA3MDA3MTQ1MTgzNzUsImxheW91dCI6eyJhcmNfY29sb3JzX2RhdGEiOjE2LCJhcmNfdGhlbWVfY29sb3JzIjo2NCwiYmFzZV90aGVtZSI6MTg0LCJjb2xvcnNfcmVmIjoxNiwiZ3JhZGllbnRfbm9uZSI6MiwiZ3JhZGllbnRfdGFnIjoxNjAsInByZV9maWx0ZXIiOjMyLCJ0aGVtZV9yZWYiOjB9LCJzZXRfZ2xvYmFsIjoxNDA3MDA3MTQ2OTg3MDQsInNpemUiOjE5Miwic3luY19wb29sIjoxNDA3MDA3MjM0MzE2OTYsInN5bmNfdGhlbWUiOjE0MDcwMDcxNDcwNTM5Mn19LCJtYW5hX3RoZW1lOjpzY2VuZV9kcmF3Ijp7Ik9rIjp7ImRyYXciOjE0MDcwMDg4MTQyMzAyNCwicXVhZHMiOjE3MDQsInNoYWRvd3MiOjE2ODB9fSwibWVkaWFfdmlld2VyOjphdmF0YXJfdmlld2VyIjp7Ik9rIjp7ImJ1aWxkIjoxNDA3MDA5MTM0NTU5ODEsImNvcHkiOjc0OCwiaGlkZV9vcHRpb25zIjozMywiaXRlbXMiOjgsInNhdmUiOjc0OX19LCJtZW51OjppY29uX25hbWVzIjp7Ik9rIjpbIkEiLCJBY2Nlc3NpYmlsaXR5IiwiQWNoaWV2ZW1lbnRzIiwiQWN0aXZpdGllcyIsIkFjdGl2aXRpZXNQbHVzIiwiQWlycGxheSIsIkFuYWx5dGljcyIsIkFuZ2xlQnJhY2tldHMiLCJBbm5vdW5jZW1lbnRzIiwiQW5ub3VuY2VtZW50c0NoYXQiLCJBbm5vdW5jZW1lbnRzTG9jayIsIkFubm91bmNlbWVudHNTcG9pbGVyIiwiQW5ub3VuY2VtZW50c1dhcm5pbmciLCJBbm5vdW5jZW1lbnRzV2ViIiwiQXBwbGVCcmFuZExpZ2h0IiwiQXBwbGVOZXV0cmFsIiwiQXBwcyIsIkFwcHNMb2NrIiwiQXBwc1Nwb2lsZXIiLCJBcHBzV2FybmluZyIsIkFycm93QW5nbGVEb3duTGVmdCIsIkFycm93QW5nbGVMZWZ0RG93biIsIkFycm93QW5nbGVMZWZ0VXAiLCJBcnJvd0FuZ2xlUmlnaHREb3duIiwiQXJyb3dBbmdsZVJpZ2h0VXAiLCJBcnJvd0FuZ2xlVXBMZWZ0IiwiQXJyb3dMYXJnZURvd24iLCJBcnJvd0xhcmdlTGVmdCIsIkFycm93TGFyZ2VSaWdodCIsIkFycm93TGFyZ2VVcCIsIkFycm93U21hbGxEb3duIiwiQXJyb3dTbWFsbExlZnQiLCJBcnJvd1NtYWxsUmlnaHQiLCJBcnJvd1NtYWxsVXAiLCJBcnJvd3NMZWZ0UmlnaHQiLCJBcnJvd3NVcERvd24iLCJBc3Npc3QiLCJBc3RlcmlzayIsIkF0IiwiQXR0YWNobWVudCIsIkIiLCJCYWNrc3BhY2UiLCJCYWRnZSIsIkJhbmsiLCJCYXR0bGVuZXRCcmFuZCIsIkJhdHRsZW5ldE5ldXRyYWwiLCJCZWFrZXIiLCJCZWxsIiwiQmVsbFNsYXNoIiwiQmVsbFoiLCJCaWN5Y2xlIiwiQmlsbCIsIkJsdWVza3lCcmFuZCIsIkJsdWVza3lOZXV0cmFsIiwiQmx1ZXRvb3RoIiwiQmx1ckJhY2tncm91bmQiLCJCb2xkIiwiQm9vayIsIkJvb2tDaGVjayIsIkJvb2ttYXJrIiwiQm9va21hcmtPdXRsaW5lIiwiQm9vc3RHZW0iLCJCb29zdEdlbU91dGxpbmUiLCJCb29zdEdlbVNsYXNoIiwiQm9vc3RUaWVyMSIsIkJvb3N0VGllcjFTaW1wbGUiLCJCb29zdFRpZXIyIiwiQm9vc3RUaWVyMlNpbXBsZSIsIkJvb3N0VGllcjMiLCJCb29zdFRpZXIzU2ltcGxlIiwiQnJvd3NlciIsIkJyb3dzZXJDaGVja2VyZWQiLCJCcm93c2VyTGluayIsIkJyb3dzZXJQbHVzIiwiQnJvd3NlclF1ZXN0aW9uTWFyayIsIkJ1ZyIsIkJ1cmdlciIsIkNhbGVuZGFyIiwiQ2FsZW5kYXJNaW51cyIsIkNhbGVuZGFyUGx1cyIsIkNhbGVuZGFyUmV0cnkiLCJDYWxlbmRhclgiLCJDYW1lcmEiLCJDYW1lcmFTd2FwIiwiQ2FuZHkiLCJDYXIiLCJDaGFubmVsTGlzdCIsIkNoYW5uZWxMaXN0TWFnbmlmeWluZ0dsYXNzIiwiQ2hhbm5lbExpc3RNaW51cyIsIkNoYW5uZWxMaXN0UGx1cyIsIkNoYW5uZWxMaXN0UmV0cnkiLCJDaGFubmVsTm90aWZpY2F0aW9uIiwiQ2hhbm5lbHNGb2xsb3dlZCIsIkNoYXQiLCJDaGF0QXJyb3dSaWdodCIsIkNoYXRDaGVjayIsIkNoYXREb3RzIiwiQ2hhdEV5ZSIsIkNoYXRNYXJrVW5yZWFkIiwiQ2hhdE1pbnVzIiwiQ2hhdE5vdGlmaWNhdGlvbiIsIkNoYXRQbHVzIiwiQ2hhdFJldHJ5IiwiQ2hhdFNoaWVsZCIsIkNoYXRTbG93TW9kZSIsIkNoYXRTbWlsZSIsIkNoYXRTcGVhayIsIkNoYXRXYXJuaW5nIiwiQ2hhdFgiLCJDaGVja21hcmtMYXJnZSIsIkNoZWNrbWFya0xhcmdlQm9sZCIsIkNoZWNrbWFya1NtYWxsIiwiQ2hlY2ttYXJrU21hbGxCb2xkIiwiQ2hldnJvbkxhcmdlRG93biIsIkNoZXZyb25MYXJnZUxlZnQiLCJDaGV2cm9uTGFyZ2VSaWdodCIsIkNoZXZyb25MYXJnZVVwIiwiQ2hldnJvblNtYWxsRG93biIsIkNoZXZyb25TbWFsbExlZnQiLCJDaGV2cm9uU21hbGxSaWdodCIsIkNoZXZyb25TbWFsbFVwIiwiQ2lyY2xlQ2hlY2siLCJDaXJjbGVFcnJvciIsIkNpcmNsZUluZm9ybWF0aW9uIiwiQ2lyY2xlTWludXMiLCJDaXJjbGVQbGF5IiwiQ2lyY2xlUGx1cyIsIkNpcmNsZVF1ZXN0aW9uIiwiQ2lyY2xlWCIsIkNsYXBwZXJib2FyZCIsIkNsaXBib2FyZENoZWNrIiwiQ2xpcGJvYXJkTGlzdCIsIkNsaXBzIiwiQ2xpcHNBdXRvIiwiQ2xpcHNBdXRvbW9udGFnZSIsIkNsaXBzR2FsbGVyeSIsIkNsb2NrIiwiQ2xvY2tXYXJuaW5nIiwiQ2xvY2tYIiwiQ2xvc2VkQ2FwdGlvbnMiLCJDbG9zZWRDYXB0aW9uc091dGxpbmUiLCJDbG91ZCIsIkNsb3VkRG93bmxvYWQiLCJDbG91ZFVwbG9hZCIsIkNseWRlIiwiQ29sbGFwc2VMaXN0IiwiQ29sbGVjdGlvbiIsIkNvbXBhc3MiLCJDb25uZWN0aW9uQXZlcmFnZSIsIkNvbm5lY3Rpb25CYWQiLCJDb25uZWN0aW9uRmluZSIsIkNvbm5lY3Rpb25Vbmtub3duIiwiQ29udGFjdHMiLCJDb3B5IiwiQ3JlZGl0Q2FyZCIsIkNyb3AiLCJDcm93biIsIkNydW5jaHlyb2xsQnJhbmRMaWdodCIsIkNydW5jaHlyb2xsTmV1dHJhbCIsIkRlbnkiLCJEaWNlIiwiRG9vckVudGVyIiwiRG9vckV4aXQiLCJEb3VibGVDaGVja21hcmsiLCJEb3VibGVDaGV2cm9uU21hbGxMZWZ0IiwiRG91YmxlQ2hldnJvblNtYWxsUmlnaHQiLCJEb3dubG9hZCIsIkRwYWQiLCJEcmFnIiwiRHlpbmdSb3NlIiwiRWR1Y2F0aW9uIiwiRW1iZWQiLCJFbW8iLCJFbW9qaUFuZ3J5RmFjZVdpdGhIb3JucyIsIkVtb2ppQW5ndWlzaGVkRmFjZSIsIkVtb2ppQXN0b25pc2hlZEZhY2UiLCJFbW9qaUJsYXNlRmFjZSIsIkVtb2ppQ29sZEZhY2UiLCJFbW9qaUNvbmZvdW5kZWRGYWNlIiwiRW1vamlDb25mdXNlZEZhY2UiLCJFbW9qaUNvd2JveUhhdEZhY2UiLCJFbW9qaUNyeWluZ0ZhY2UiLCJFbW9qaURlYWRwYW5GYWNlIiwiRW1vamlEaXNhcHBvaW50ZWRGYWNlIiwiRW1vamlEaXNndWlzZWRGYWNlIiwiRW1vamlEb3R0ZWRMaW5lRmFjZSIsIkVtb2ppRWxhdGVkRmFjZSIsIkVtb2ppRW5yYWdlZEZhY2UiLCJFbW9qaUV4cHJlc3Npb25sZXNzRmFjZSIsIkVtb2ppRmFjZUJsb3dpbmdBS2lzcyIsIkVtb2ppRmFjZVNhdm9yaW5nRm9vZCIsIkVtb2ppRmFjZVZvbWl0aW5nIiwiRW1vamlGYWNlV2l0aENyb3NzZWRPdXRFeWVzIiwiRW1vamlGYWNlV2l0aERpYWdvbmFsTW91dGgiLCJFbW9qaUZhY2VXaXRoSGVhZEJhbmRhZ2UiLCJFbW9qaUZhY2VXaXRoTWVkaWNhbE1hc2siLCJFbW9qaUZhY2VXaXRoTW9ub2NsZSIsIkVtb2ppRmFjZVdpdGhPcGVuTW91dGgiLCJFbW9qaUZhY2VXaXRoUmFpc2VkRXllYnJvdyIsIkVtb2ppRmFjZVdpdGhTcGlyYWxFeWVzIiwiRW1vamlGYWNlV2l0aFRlYXJzT2ZKb3kiLCJFbW9qaUZhY2VXaXRoVG9uZ3VlIiwiRW1vamlGYWNlV2l0aG91dE1vdXRoIiwiRW1vamlGcm93bmluZ0ZhY2UiLCJFbW9qaUZyb3duaW5nRmFjZVdpdGhPcGVuTW91dGgiLCJFbW9qaUdyaW1hY2luZ0ZhY2UiLCJFbW9qaUdyaW5uaW5nRmFjZSIsIkVtb2ppR3Jpbm5pbmdGYWNlV2l0aEJpZ0V5ZXMiLCJFbW9qaUdyaW5uaW5nRmFjZVdpdGhTbWlsaW5nRXllcyIsIkVtb2ppR3Jpbm5pbmdGYWNlV2l0aFN3ZWF0IiwiRW1vamlHcnVtcHlGYWNlIiwiRW1vamlIYXBweVdpbmtpbmdGYWNlIiwiRW1vamlIb3RGYWNlIiwiRW1vamlKb2tpbmdGYWNlIiwiRW1vamlLaXNzaW5nRmFjZSIsIkVtb2ppS2lzc2luZ0ZhY2VXaXRoQ2xvc2VkRXllcyIsIkVtb2ppTWVsdGluZ0ZhY2UiLCJFbW9qaU1vbmV5TW91dGhGYWNlIiwiRW1vamlOYXVzZWF0ZWRGYWNlIiwiRW1vamlOZXJkRmFjZSIsIkVtb2ppTmV1dHJhbEZhY2UiLCJFbW9qaVBhcnR5aW5nRmFjZSIsIkVtb2ppUGVvcGxlIiwiRW1vamlQZXJzZXZlcmluZ0ZhY2UiLCJFbW9qaVJlbGlldmVkRmFjZSIsIkVtb2ppUm9sbGluZ09uVGhlRmxvb3JMYXVnaGluZyIsIkVtb2ppU2FkRmFjZVdpdGhDcm9zc2VkT3V0RXllcyIsIkVtb2ppU2FsdXRpbmdGYWNlIiwiRW1vamlTa3VsbCIsIkVtb2ppU2xlZXBpbmdGYWNlIiwiRW1vamlTbGlnaHRseUZyb3duaW5nRmFjZSIsIkVtb2ppU2xpZ2h0bHlTbWlsaW5nRmFjZSIsIkVtb2ppU21pbGluZ0ZhY2VXaXRoSGFsbyIsIkVtb2ppU21pbGluZ0ZhY2VXaXRoSGVhcnRzIiwiRW1vamlTbWlsaW5nRmFjZVdpdGhIb3JucyIsIkVtb2ppU21pbGluZ0ZhY2VXaXRoU21pbGluZ0V5ZXMiLCJFbW9qaVNtaWxpbmdGYWNlV2l0aFN1bmdsYXNzZXMiLCJFbW9qaVNtaWxpbmdGYWNlV2l0aFRlYXIiLCJFbW9qaVNtaXJraW5nRmFjZSIsIkVtb2ppU25lZXppbmdGYWNlIiwiRW1vamlTcXVpbnRpbmdGYWNlV2l0aFRvbmd1ZSIsIkVtb2ppVGlyZWRGYWNlIiwiRW1vamlVbmFtdXNlZEZhY2UiLCJFbW9qaVVwc2lkZURvd25GYWNlIiwiRW1vamlXZWFyeUZhY2UiLCJFbW9qaVdpbmtpbmdGYWNlIiwiRW1vamlXaW5raW5nRmFjZVdpdGhUb25ndWUiLCJFbW9qaVdvb3p5RmFjZSIsIkVtb2ppV29ycmllZEZhY2UiLCJFbW9qaVphbnlGYWNlIiwiRW52ZWxvcGUiLCJFcGljR2FtZXNCcmFuZERhcmsiLCJFcGljR2FtZXNOZXV0cmFsIiwiRXhwYW5kR2lmIiwiRXhwZXJpbWVudGFsQmFubmVyIiwiRXhwZXJpbWVudGFsQmFubmVyUGx1cyIsIkV4cGVyaW1lbnRhbENoZWNrcG9pbnQiLCJFeHBlcmltZW50YWxDb21tb24iLCJFeHBlcmltZW50YWxDb25mZXR0aSIsIkV4cGVyaW1lbnRhbENvdWNoIiwiRXhwZXJpbWVudGFsQ3JlYXRlRW1vamkiLCJFeHBlcmltZW50YWxEaXJlY3RTZWxlY3QiLCJFeHBlcmltZW50YWxFcGljIiwiRXhwZXJpbWVudGFsR2FtZUNvbnRyb2xsZXJMaW5rIiwiRXhwZXJpbWVudGFsR3JhcGhNYWpvck5lZ2F0aXZlIiwiRXhwZXJpbWVudGFsR3JhcGhNYWpvclBvc2l0aXZlIiwiRXhwZXJpbWVudGFsR3JhcGhNaW5vciIsIkV4cGVyaW1lbnRhbEdyYXBoTW9kZXJhdGUiLCJFeHBlcmltZW50YWxMZmciLCJFeHBlcmltZW50YWxMZmdMb2NrIiwiRXhwZXJpbWVudGFsTG9vdGJveCIsIkV4cGVyaW1lbnRhbE1pY3JvcGhvbmVTcGFya2xlIiwiRXhwZXJpbWVudGFsTWljcm9waG9uZVNwYXJrbGVNdXRlZCIsIkV4cGVyaW1lbnRhbE1pY3JvcGhvbmVTcGVha2luZyIsIkV4cGVyaW1lbnRhbE15dGhpYyIsIkV4cGVyaW1lbnRhbFBpbmVhcHBsZUhvdXNlIiwiRXhwZXJpbWVudGFsUmFyZSIsIkV4cGVyaW1lbnRhbFNub3dmbGFrZSIsIkV4cGVyaW1lbnRhbFdlYiIsIkV4cGVyaW1lbnRhbFdlYkJhZGdlIiwiRXllIiwiRXllRHJvcHBlciIsIkV5ZVBsdXMiLCJFeWVTbGFzaCIsIkZhY2Vib29rTmV1dHJhbCIsIkZhbmRvbUJyYW5kIiwiRmFuZG9tTmV1dHJhbCIsIkZpbGUiLCJGaWxlRGVueSIsIkZpbGVVcCIsIkZpbGVXYXJuaW5nIiwiRmlsdGVyIiwiRmlsdGVyc0hvcml6b250YWwiLCJGaXJlIiwiRmxhZyIsIkZsYWdNaW51cyIsIkZsYWdQbHVzIiwiRmxhZ1JldHJ5IiwiRmxhc2giLCJGbGlwSG9yaXpvbnRhbCIsIkZsaXBWZXJ0aWNhbCIsIkZvbGRlciIsIkZvbGRlclBsdXMiLCJGb29kIiwiRm9ydW0iLCJGb3J1bUxvY2siLCJGb3J1bVNwb2lsZXIiLCJGb3J1bVdhcm5pbmciLCJGcmllbmRzIiwiRnVsbHNjcmVlbkVudGVyIiwiRnVsbHNjcmVlbkV4aXQiLCJHYW1lQ29udHJvbGxlciIsIkdpZiIsIkdpZnQiLCJHbG9iZUVhcnRoIiwiR29hbCIsIkdvb2dsZU5ldXRyYWwiLCJHb29nbGVQbGF5QnJhbmQiLCJHb29nbGVQbGF5TmV1dHJhbCIsIkdyaWRIb3Jpem9udGFsIiwiR3JpZFNxdWFyZSIsIkdyaWRWZXJ0aWNhbCIsIkdyb3VwIiwiR3JvdXBBcnJvd0Rvd24iLCJHcm91cEFycm93UmlnaHQiLCJHcm91cE1pbnVzIiwiR3JvdXBQbHVzIiwiR3JvdXBSZXRyeSIsIkhhbW1lciIsIkhhbW1lck1pbnVzIiwiSGFtbWVyUGx1cyIsIkhhbW1lclJldHJ5IiwiSGFtbWVyWCIsIkhhbmRSZXF1ZXN0RGVueSIsIkhhbmRSZXF1ZXN0U3BlYWsiLCJIYW5kUmVxdWVzdFNwZWFrTGlzdCIsIkhhc2htYXJrIiwiSGQiLCJIZWFkcGhvbmVzIiwiSGVhZHBob25lc0RlbnkiLCJIZWFkcGhvbmVzU2xhc2giLCJIZWFydCIsIkhlYXJ0T3V0bGluZSIsIkhvbWUiLCJIb21lU2xhc2giLCJIb3VyZ2xhc3MiLCJIdWIiLCJJZCIsIklkQ2FyZCIsIkltYWdlIiwiSW1hZ2VCcm9rZW4iLCJJbWFnZUZpbGUiLCJJbWFnZUZpbGVVcCIsIkltYWdlTG9jayIsIkltYWdlUGx1cyIsIkltYWdlU3BhcmtsZSIsIkltYWdlU3BvaWxlciIsIkltYWdlVGV4dCIsIkltYWdlV2FybmluZyIsIkltYWdlcyIsIkluYm94IiwiSW5zdGFncmFtTmV1dHJhbCIsIkludmVudG9yeSIsIkl0YWxpYyIsIkl0Y2hCcmFuZCIsIkl0Y2hOZXV0cmFsIiwiSm95c3RpY2siLCJLZXkiLCJLZXlib2FyZCIsIkxhbmd1YWdlIiwiTGFwdG9wIiwiTGFwdG9wUGhvbmUiLCJMZWFndWVPZkxlZ2VuZHNCcmFuZCIsIkxldHRlcnMiLCJMaWdodGJ1bGIiLCJMaW5rIiwiTGlua0V4dGVybmFsTWVkaXVtIiwiTGlua0V4dGVybmFsU21hbGwiLCJMaW5rUGx1cyIsIkxpbmtzaGVsbCIsIkxpc3RCdWxsZXRzIiwiTGlzdE51bWJlcmVkIiwiTGlzdFZpZXciLCJMb2NhdGlvbiIsIkxvY2siLCJMb2NrVW5sb2NrZWQiLCJNYWdpY0Rvb3IiLCJNYWdpY1dhbmQiLCJNYWduaWZ5aW5nR2xhc3MiLCJNYWduaWZ5aW5nR2xhc3NNaW51cyIsIk1hZ25pZnlpbmdHbGFzc1BsdXMiLCJNYW5hIiwiTWFzdG9kb25CcmFuZCIsIk1hc3RvZG9uTmV1dHJhbCIsIk1heGltaXplIiwiTWVkYWwiLCJNZW51IiwiTWljcm9waG9uZSIsIk1pY3JvcGhvbmVBcnJvd1JpZ2h0IiwiTWljcm9waG9uZURlbnkiLCJNaWNyb3Bob25lU2xhc2giLCJNaWNyb3Bob25lV2FybmluZyIsIk1pbmVjcmFmdEJyYW5kIiwiTWluZWNyYWZ0TmV1dHJhbCIsIk1pbmltaXplIiwiTWludXMiLCJNb2JpbGVQaG9uZSIsIk1vYmlsZVBob25lQ29udHJvbGxlciIsIk1vYmlsZVBob25lRGVueSIsIk1vYmlsZVBob25lUGx1cyIsIk1vYmlsZVBob25lU2V0dGluZ3MiLCJNb2JpbGVQaG9uZVNoYXJlIiwiTW9iaWxlUGhvbmVTcGVha2VyIiwiTW9iaWxlUGhvbmVWaWRlbyIsIk1vYmlsZVBob25lWCIsIk1vZGVyYXRpb24iLCJNb3JlSG9yaXpvbnRhbCIsIk1vcmVWZXJ0aWNhbCIsIk11c2ljIiwiTXVzaWNBbGJ1bSIsIk11c2ljQXJ0aXN0IiwiTXVzaWNTbGFzaCIsIk5hdHVyZSIsIk5lYXJieVNjYW4iLCJOZXdVc2VyIiwiTmV3VXNlclNpbXBsZSIsIk5pbnRlbmRvU3dpdGNoTmV1dHJhbCIsIk5pdHJvV2hlZWwiLCJPYmplY3QiLCJPcmJzIiwiUGFpbnRQYWxldHRlIiwiUGFpbnRicnVzaFRoaWNrIiwiUGFpbnRicnVzaFRoaWNrTWludXMiLCJQYWludGJydXNoVGhpY2tQbHVzIiwiUGFpbnRicnVzaFRoaWNrUmV0cnkiLCJQYWludGJydXNoVGhpbiIsIlBhaW50YnJ1c2hUaGluTWludXMiLCJQYWludGJydXNoVGhpblBsdXMiLCJQYWludGJydXNoVGhpblJldHJ5IiwiUGFuZWxDbG9zZWQiLCJQYW5lbE9wZW4iLCJQYXBlciIsIlBhcGVyQ2xvY2siLCJQYXBlckxvY2siLCJQYXBlclBsdXMiLCJQYXVzZSIsIlBhd1ByaW50IiwiUGF5bWVudFR5cGVBbWVyaWNhbkV4cHJlc3MiLCJQYXltZW50VHlwZUFwcGxlUGF5IiwiUGF5bWVudFR5cGVBdGgiLCJQYXltZW50VHlwZUJhbmNvbnRhY3QiLCJQYXltZW50VHlwZUJjQ2FyZCIsIlBheW1lbnRUeXBlQm9sZXRvIiwiUGF5bWVudFR5cGVDYXJ0ZXNCYW5jYWlyZXMiLCJQYXltZW50VHlwZUNhc2hBcHAiLCJQYXltZW50VHlwZURpbmFDYXJkIiwiUGF5bWVudFR5cGVEaW5lcnNDbHViIiwiUGF5bWVudFR5cGVEaXNjb3ZlciIsIlBheW1lbnRUeXBlRWxvQ2FyZEJyIiwiUGF5bWVudFR5cGVFcHNVYmVyd2Vpc3VuZyIsIlBheW1lbnRUeXBlR0Nhc2giLCJQYXltZW50VHlwZUdpZnRDYXJkIiwiUGF5bWVudFR5cGVHaXJvcGF5IiwiUGF5bWVudFR5cGVHb1BheSIsIlBheW1lbnRUeXBlR29vZ2xlUGF5IiwiUGF5bWVudFR5cGVHcmFiUGF5IiwiUGF5bWVudFR5cGVIaXBlcmNhcmQiLCJQYXltZW50VHlwZUlEZWFsV2VybyIsIlBheW1lbnRUeXBlSW50ZXJhYyIsIlBheW1lbnRUeXBlSmNiIiwiUGF5bWVudFR5cGVLYWthb1BheSIsIlBheW1lbnRUeXBlS2xhcm5hIiwiUGF5bWVudFR5cGVLb29rbWluQmFuayIsIlBheW1lbnRUeXBlTWFlc3RybyIsIlBheW1lbnRUeXBlTWFzdGVyY2FyZCIsIlBheW1lbnRUeXBlTW9Nb1dhbGxldCIsIlBheW1lbnRUeXBlTXVsdGliYW5jbyIsIlBheW1lbnRUeXBlUGF5UGFsIiwiUGF5bWVudFR5cGVQYXlzYWZlQ2FyZCIsIlBheW1lbnRUeXBlUGl4TG9nbyIsIlBheW1lbnRUeXBlUGl4TG9nb3R5cGUiLCJQYXltZW50VHlwZVByemVsZXd5MjQiLCJQYXltZW50VHlwZVVuaW9uUGF5IiwiUGF5bWVudFR5cGVWZW5tbyIsIlBheW1lbnRUeXBlVmlzYSIsIlBlbmNpbCIsIlBlbmNpbFNwYXJrbGUiLCJQaG9uZSIsIlBob25lQ2FsbCIsIlBob25lSGFuZ1VwIiwiUGlnZ3lCYW5rIiwiUGluIiwiUGluVXByaWdodCIsIlBpblVwcmlnaHRTbGFzaCIsIlBsYW5lIiwiUGxhbmVUcmF2ZWwiLCJQbGF5IiwiUGxheWJhY2tPZmYiLCJQbGF5YmFja09uIiwiUGxheXN0YXRpb25OZXV0cmFsIiwiUGx1c0xhcmdlIiwiUGx1c01lZGl1bSIsIlBsdXNTbWFsbCIsIlBvbGxzIiwiUG90aW9uIiwiUHJpdmFjeUFuZFNhZmV0eSIsIlB1enpsZVBpZWNlIiwiUHV6emxlUGllY2VNaW51cyIsIlB1enpsZVBpZWNlUGx1cyIsIlB1enpsZVBpZWNlUmV0cnkiLCJRckNvZGUiLCJRdWVzdHMiLCJRdWVzdHNBcmVuYSIsIlF1ZXN0c0JvdW50aWVzIiwiUXVlc3RzTWlzc2lvbnMiLCJRdWVzdHNOb3RpZmljYXRpb24iLCJRdW90ZSIsIlJlYWN0aW9uIiwiUmVhY3Rpb25NaW51cyIsIlJlYWN0aW9uUGx1cyIsIlJlY2VpcHQiLCJSZWNvcmRQbGF5ZXIiLCJSZWRkaXROZXV0cmFsIiwiUmVkbyIsIlJlZnJlc2giLCJSZW1peCIsIlJlbW92ZVJlYWN0aW9uIiwiUmV0cnkiLCJSaWJib24iLCJSaW90R2FtZXNCcmFuZCIsIlJpb3RHYW1lc05ldXRyYWwiLCJSb2Jsb3hCcmFuZERhcmsiLCJSb2Jsb3hOZXV0cmFsIiwiUm9ib3QiLCJSb3RhdGUiLCJTYXZlIiwiU2NpZW5jZSIsIlNjcmVlbiIsIlNjcmVlbkFycm93IiwiU2NyZWVuRGVueSIsIlNjcmVlblNsYXNoIiwiU2NyZWVuU3RyZWFtIiwiU2NyZWVuU3lzdGVtUmVxdWlyZW1lbnRzIiwiU2NyZWVuWCIsIlNlbmRNZXNzYWdlIiwiU2VydmVyIiwiU2VydmVyR3JpZCIsIlNldHRpbmdzIiwiU2V0dGluZ3NBcnJvd1VwIiwiU2V0dGluZ3NDaXJjbGUiLCJTZXR0aW5nc0luZm8iLCJTZXR0aW5nc1BsdXMiLCJTaGFyZSIsIlNoaWVsZCIsIlNoaWVsZEF0IiwiU2hpZWxkTG9jayIsIlNoaWVsZFVzZXIiLCJTaG9wIiwiU2hvcENpcmNsZSIsIlNob3BNaW51cyIsIlNob3BQbHVzIiwiU2hvcFNwYXJrbGUiLCJTaWduUG9zdCIsIlNraXBCYWNrd2FyZCIsIlNraXBGb3J3YXJkIiwiU2t1bGwiLCJTbGFzaCIsIlNsYXNoQm94IiwiU2xhc2hNaW51cyIsIlNsYXNoUGx1cyIsIlNsYXNoUmV0cnkiLCJTb3VuZGJvYXJkIiwiU291bmRib2FyZERlbnkiLCJTb3VuZGJvYXJkU2xhc2giLCJTcGFya2xlcyIsIlNwZWVkb21ldGVyIiwiU3BvaWxlciIsIlNwb3RpZnlCcmFuZCIsIlNwb3RpZnlOZXV0cmFsIiwiU3RhZmZCYWRnZSIsIlN0YWdlIiwiU3RhZ2VMaXN0IiwiU3RhZ2VMb2NrIiwiU3RhZ2VNaW51cyIsIlN0YWdlTW9kZXJhdG9yIiwiU3RhZ2VQbHVzIiwiU3RhZ2VSZXRyeSIsIlN0YWdlU3BvaWxlciIsIlN0YWdlV2FybmluZyIsIlN0YWdlWCIsIlN0YW1wIiwiU3RhbXBYIiwiU3RhciIsIlN0YXJPdXRsaW5lIiwiU3RhclNob290aW5nIiwiU3RlYW1CcmFuZERhcmsiLCJTdGVhbUJyYW5kTGlnaHQiLCJTdGVhbU5ldXRyYWwiLCJTdGlja2VyIiwiU3RpY2tlckRlYWQiLCJTdGlja2VyTWludXMiLCJTdGlja2VyUGx1cyIsIlN0aWNrZXJSZXRyeSIsIlN0aWNrZXJTYWQiLCJTdGlja2VyU21hbGwiLCJTdGlja2VyV2luazEiLCJTdGlja2VyV2luazIiLCJTdG9wIiwiU3RyaWtldGhyb3VnaCIsIlN1YnNjcmlwdGlvbiIsIlN1cGVyUmVhY3Rpb24iLCJUYWciLCJUYWdzIiwiVGVhY3VwIiwiVGV4dCIsIlRleHRDb250cm9sbGVyIiwiVGV4dExvY2siLCJUZXh0U3BvaWxlciIsIlRleHRVc2VyIiwiVGV4dFdhcm5pbmciLCJUaGVtZURhcmsiLCJUaGVtZUdyYXkiLCJUaGVtZUxpZ2h0IiwiVGhlbWVNaWRuaWdodCIsIlRocmVhZCIsIlRocmVhZExvY2siLCJUaHJlYWRNaW51cyIsIlRocmVhZFBsdXMiLCJUaHJlYWRSZXRyeSIsIlRocmVhZFNwb2lsZXIiLCJUaHJlYWRXYXJuaW5nIiwiVGh1bWJzRG93biIsIlRodW1ic1VwIiwiVGlja2V0IiwiVGlrdG9rTmV1dHJhbCIsIlRpbWVyIiwiVG9waWNzIiwiVHJhaW4iLCJUcmFuc2NyaXB0IiwiVHJhbnNjcmlwdE91dGxpbmUiLCJUcmFzaCIsIlRyZWVob3VzZSIsIlRyb3BoeSIsIlR2IiwiVHdpdGNoTmV1dHJhbCIsIlR3aXR0ZXJOZXV0cmFsIiwiVW5kZXJsaW5lIiwiVW5kbyIsIlVua25vd25HYW1lIiwiVW5zZW5kIiwiVXBsb2FkIiwiVXNlciIsIlVzZXJBcnJvd0RpYWdvbmFsQm90dG9tUmlnaHQiLCJVc2VyQ2hlY2siLCJVc2VyQ2lyY2xlIiwiVXNlckNpcmNsZVN0YXR1cyIsIlVzZXJDbG9jayIsIlVzZXJNaW51cyIsIlVzZXJQbGF0Zm9ybSIsIlVzZXJQbGF5IiwiVXNlclBsdXMiLCJVc2VyUmV0cnkiLCJVc2VyU3F1YXJlIiwiVXNlclN0YXR1cyIsIlVzZXJXYXJuaW5nIiwiVmVpbiIsIlZpZGVvIiwiVmlkZW9EZW55IiwiVmlkZW9Mb2NrIiwiVmlkZW9TZWxmaWUiLCJWaWRlb1NsYXNoIiwiVmlld1JlYWN0aW9uIiwiVm9pY2VCbHVldG9vdGgiLCJWb2ljZUxvY2siLCJWb2ljZUxvdyIsIlZvaWNlTm9ybWFsIiwiVm9pY2VOb3JtYWxTcG9pbGVyIiwiVm9pY2VXYXJuaW5nIiwiVm9pY2VYIiwiVnJIZWFkc2V0IiwiV2FsbGV0IiwiV2FybmluZyIsIldhdGVyaW5nQ2FuIiwiV2F2ZWZvcm0iLCJXYXZlZm9ybVNsYXNoIiwiV2ViaG9vayIsIldlYmhvb2tQbHVzIiwiV2lkZ2V0cyIsIldpZGdldHNNaW51cyIsIldpZGdldHNQbHVzIiwiV2lkZ2V0c1JldHJ5IiwiV2luZG93TGF1bmNoIiwiV2luZG93UmV0dXJuIiwiV2luZG93VG9wIiwiV2luZG93VG9wT3V0bGluZSIsIldyZW5jaCIsIlhMYXJnZSIsIlhMYXJnZUJvbGQiLCJYTmV1dHJhbCIsIlhTbWFsbCIsIlhTbWFsbEJvbGQiLCJYWHNtYWxsIiwiWFhzbWFsbEJvbGQiLCJYYm94TmV1dHJhbCIsIllvdXR1YmVOZXV0cmFsIl19LCJtZW51OjptZXNzYWdlX2NvbnRleHRfbWVudSI6eyJPayI6eyJidWlsZF9mbiI6MTQwNzAwODQ1MjM3MTQ4LCJjaGFubmVsX2lkX29mZnNldCI6MTI4LCJsYXlvdXQiOnsiYWN0aW9uX3RhZyI6Miwib25fY2xpY2siOjE2LCJvbl9jbGlja190YWciOjgsInByb3BzIjozMiwicHJvcHNfc2l6ZSI6NDgwLCJzaXplIjo1Mjh9LCJtZXNzYWdlIjoxMTIsIm1lc3NhZ2VfY2hhbm5lbF9vZmZzZXQiOjQ4MCwibWVzc2FnZV9pZF9vZmZzZXQiOjEzNiwicHJvcHNfbmV3IjoxNDA3MDA4NjQ4OTQwMDMsInNlcGFyYXRvcl90YWciOm51bGwsInZlY19wdXNoIjoxNDA3MDA4NDUwMjUwNTAsIndpdGhfY29sb3IiOjE0MDcwMDg0OTczMzMzMCwid2l0aF9pY29uIjoxNDA3MDA4NDQ5NDkxNzksIndpdGhfaWQiOjE0MDcwMDg0MjM5MDU0NX19LCJtZW51OjpzdWJtZW51Ijp7Ik9rIjp7ImJ1aWxkZXIiOjgsImtpbmQiOjI0LCJraW5kX3ZhbHVlIjoyLCJwcm9wcyI6NDgsInByb3BzX3NpemUiOjQ4MCwidGFnIjoxfX0sIm1lbnU6OnRhcmdldF9tZW51cyI6eyJPayI6eyJjaGFubmVsIjoxNDA3MDA3OTk0ODU3MzMsImd1aWxkIjoxNDA3MDA3OTk0Mjg0MDcsInJvd3MiOlsxNDA3MDA4NjQ1OTY3MzIsMTQwNzAwODQ5MDQyNjY1LDE0MDcwMDg0OTA0MjY2NV0sInVzZXIiOjE0MDcwMDc1MTQ0MDc1Mn19LCJtZXNzYWdlOjptZXNzYWdlX2JvZHkiOnsiT2siOnsiZnVuYyI6MTQwNzAwODQwNDI5NjE2LCJtZXNzYWdlX2lkIjo1MDQsInJvd19jb2xvcnMiOjQ4OH19LCJtZXNzYWdlOjptZXNzYWdlX2pzb24iOnsiT2siOnsiZHJvcF92YWx1ZSI6MTQwNzAwODgzMTk3MDQwLCJ0b192YWx1ZSI6MTQwNzAwODg4MTY3NTUxfX0sIm1lc3NhZ2U6Om1lc3NhZ2Vfcm93Ijp7Ik9rIjp7ImFueV9lbGVtZW50Ijp0cnVlLCJmdW5jIjoxNDA3MDA5MzQ1OTkwMDgsImlkIjoyMDA4LCJtZXNzYWdlX2lkIjo0NzIsInJjIjoxOTg0LCJyZWRyYXciOnsiYXBwIjoxMCwid2luZG93Ijo5fSwidmFsdWUiOjE2fX0sIm1lc3NhZ2VfZmFkZTo6bWVzc2FnZV9mYWRlIjp7Ik9rIjp7ImFycml2YWwiOjE0MDcwMDg1OTAwMDc0NywiZGVsZXRpb24iOjE0MDcwMDg0MTUxMTM5M319LCJtb2RhbDo6YW5pbWF0aW9uX2ZyYW1lIjp7Ik9rIjoxNDA3MDA4NzgwNDExNTJ9LCJtb2RhbDo6bW9kYWwiOnsiT2siOnsiZGlzbWlzcyI6eyJoaXRib3hfaXNfaG92ZXJlZCI6MTQwNzAwNzIxNzU2OTkyLCJsaXN0ZW5lcl9wdXNoIjoxNDA3MDA3MzA0ODAzMjMsIm1vdXNlX2Rvd25fbGlzdGVuZXJzIjo0MDgsInByb3BhZ2F0ZV9ldmVudCI6MTUyMH0sImRpdl9pZCI6MTQwNzAwNzE2NTM4MjI0LCJsYXlvdXQiOnsiY2hpbGRyZW4iOjI0LCJmb290ZXIiOjQ4LCJvbl9jbG9zZSI6NTM2LCJzY2FsZSI6ODY2LCJzaXplIjo4NzIsInN1YnRpdGxlIjozMTJ9LCJtb2RhbF9jaGlsZF9kaXYiOjE0MDcwMDg2MzMzMDE1MSwibW9kYWxfZm9vdGVyX2J1dHRvbiI6MTQwNzAwODYzMzMwMzkzLCJtb2RhbF9pbnRvX2FueSI6MTQwNzAwODc2MDI1MjY0LCJtb2RhbF9uZXciOjE0MDcwMDg3MTE2MTkwNCwib3ZlcmxheV9hcmdzIjo0LCJvdmVybGF5X3JlbmRlciI6MTQwNzAwODQ5NTkyODcyLCJ2ZWNfcHVzaF9hbnkiOjE0MDcwMDczMDQ4MTE3Nn19LCJwcm9maWxlX3JvbGVzOjpleHBhbmRfcm9sZXMiOnsiT2siOlt7ImxlbiI6MSwicGF0Y2hlZCI6WzAsMCwwLDBdLCJzaGlwcGVkIjpbMSwwLDAsMF0sInNpdGUiOjE0MDcwMDc0ODAwODIwNH0seyJsZW4iOjIsInBhdGNoZWQiOlsxNDQsMjMzLDAsMF0sInNoaXBwZWQiOlsxNSwxMzIsMCwwXSwic2l0ZSI6MTQwNzAwNzQ4MDA4NTMxfV19LCJyYWlsOjppdGVtIjp7Ik9rIjoxNDA3MDA3NzI3MDg4Mzl9LCJyYWlsOjpsaXN0Ijp7Ik9rIjp7ImJvcnJvdyI6MTYsImZpZWxkIjo4MjQsInJlbWVhc3VyZSI6MTQwNzAwNzE5MjU3NzEyLCJyZW5kZXIiOjE0MDcwMDc3MjY3NTU5Nn19LCJyZWFjdGlvbnM6OnF1aWNrX3JlYWN0aW9uX3Rha2UiOnsiT2siOjE0MDcwMDcyNTQ4ODE5Mn0sInJlYWR5OjpyZWFkeV9zZXNzaW9uIjp7Ik9rIjp7ImZ1bmMiOjE0MDcwMDkxOTI1ODU5Miwia2luZCI6MzE0LCJyYXciOjI4OCwicmF3X2tpbmQiOjE1LCJyYXdfbGVuIjoyOTZ9fSwicmVhZHk6OnJlYWR5X3RleHQiOnsiT2siOjE0MDcwMDcyMjYzODk2MH0sInJlZ2lzdHJ5OjpnYXRld2F5Ijp7Ik9rIjpbeyJoYW5kbGVyIjoxNDA3MDA5MjM1MTQ3MzYsIm5hbWUiOiJVU0VSX0FQUExJQ0FUSU9OX0lERU5USVRZX1JFTU9WRSIsInNsb3RzIjpbMTQwNzAxMTEwNzM4ODU2XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MTU0MjQsIm5hbWUiOiJVU0VSX0FQUExJQ0FUSU9OX0lERU5USVRZX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzM4ODgwXX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2Nzk3MjgsIm5hbWUiOiJDSEFOTkVMX01FTUJFUl9DT1VOVF9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDczODk5Ml19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjMxMTg0LCJuYW1lIjoiQ0hBTk5FTF9DUkVBVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTA0OF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjI5OTY4LCJuYW1lIjoiQ0hBTk5FTF9ERUxFVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTA3Ml19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjMxMTg0LCJuYW1lIjoiQ0hBTk5FTF9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTA5Nl19LHsiaGFuZGxlciI6MTQwNzAwOTE5NjY4MzUyLCJuYW1lIjoiVVNFUl9DT05ORUNUSU9OU19DQUxMQkFDSyIsInNsb3RzIjpbMTQwNzAxMTEwNzM5MTYwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MTI5MjgsIm5hbWUiOiJFTUJFRERFRF9BQ1RJVklUWV9VUERBVEVfVjIiLCJzbG90cyI6WzE0MDcwMTExMDczOTI0OF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNDU0NDk2LCJuYW1lIjoiRVhQRVJJTUVOVF9TRVNTSU9OX09WRVJSSURFX0NSRUFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzM5MzQ0XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM0NTUwNzIsIm5hbWUiOiJFWFBFUklNRU5UX1NFU1NJT05fT1ZFUlJJREVfREVMRVRFIiwic2xvdHMiOlsxNDA3MDExMTA3MzkzNjhdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzY0ODAzMiwibmFtZSI6IkNIQU5ORUxfUkVDSVBJRU5UX0FERCIsInNsb3RzIjpbMTQwNzAxMTEwNzM5NDgwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2NTAxNzYsIm5hbWUiOiJDSEFOTkVMX1JFQ0lQSUVOVF9SRU1PVkUiLCJzbG90cyI6WzE0MDcwMTExMDczOTUwNF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjYyMDY0LCJuYW1lIjoiR1VJTERfUFJVTkVfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3Mzk1NjBdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzU2OTQ0MCwibmFtZSI6IkdVSUxEX0NSRUFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzM5NzA0XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1NzM1ODQsIm5hbWUiOiJHVUlMRF9ERUxFVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTcyOF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNTY4ODQ4LCJuYW1lIjoiR1VJTERfUk9MRV9DUkVBVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTc1Ml19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjA4NzY4LCJuYW1lIjoiR1VJTERfUk9MRV9ERUxFVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTc3Nl19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjA4NzY4LCJuYW1lIjoiR1VJTERfUk9MRV9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDczOTgwMF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNTk0MjA4LCJuYW1lIjoiR1VJTERfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3Mzk4MjRdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzYwMzA4OCwibmFtZSI6IlBBU1NJVkVfVVBEQVRFX1YyIiwic2xvdHMiOlsxNDA3MDExMTA3Mzk4NDhdfSx7ImhhbmRsZXIiOjE0MDcwMDkxOTY3MjQwMCwibmFtZSI6IklOVEVSQUNUSU9OX0NSRUFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzM5OTUyXX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2NzQxMjgsIm5hbWUiOiJJTlRFUkFDVElPTl9GQUlMVVJFIiwic2xvdHMiOlsxNDA3MDExMTA3Mzk5NzZdfSx7ImhhbmRsZXIiOjE0MDcwMDkxOTY3NDU5MiwibmFtZSI6IklOVEVSQUNUSU9OX1NVQ0NFU1MiLCJzbG90cyI6WzE0MDcwMTExMDc0MDAwMF19LHsiaGFuZGxlciI6MTQwNzAwNzI1MzYyODMyLCJuYW1lIjoiR1VJTERfTUVNQkVSU19DSFVOSyIsInNsb3RzIjpbMTQwNzAxMTEwNzQwMTI4XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2MTEwMDgsIm5hbWUiOiJHVUlMRF9NRU1CRVJfQUREIiwic2xvdHMiOlsxNDA3MDExMTA3NDAxNTJdfSx7ImhhbmRsZXIiOjE0MDcwMDcyNzU4MDg2NCwibmFtZSI6IkdVSUxEX01FTUJFUl9MSVNUX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQwMTc2XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2MTA1NzYsIm5hbWUiOiJHVUlMRF9NRU1CRVJfUkVNT1ZFIiwic2xvdHMiOlsxNDA3MDExMTA3NDAyMDBdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzYxMTAwOCwibmFtZSI6IkdVSUxEX01FTUJFUl9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MDIyNF19LHsiaGFuZGxlciI6MTQwNzAwOTE5NzE3Nzc2LCJuYW1lIjoiTUVTU0FHRV9DUkVBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MDI4OF19LHsiaGFuZGxlciI6MTQwNzAwOTE5NzM4NDQ4LCJuYW1lIjoiTUVTU0FHRV9ERUxFVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MDMxMl19LHsiaGFuZGxlciI6MTQwNzAwOTE5NzM4NDQ4LCJuYW1lIjoiTUVTU0FHRV9ERUxFVEVfQlVMSyIsInNsb3RzIjpbMTQwNzAxMTEwNzQwMzM2XX0seyJoYW5kbGVyIjoxNDA3MDA5MTk3NDM4NDAsIm5hbWUiOiJNRVNTQUdFX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQwMzYwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM0NzE4MDgsIm5hbWUiOiJBQ1RJVklUWV9TVEFSVCIsInNsb3RzIjpbMTQwNzAxMTEwNzQwNDI0XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM0MjgzMDQsIm5hbWUiOiJHVUlMRF9KT0lOX1JFUVVFU1RfQ1JFQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDA1MjBdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzQyODMwNCwibmFtZSI6IkdVSUxEX0pPSU5fUkVRVUVTVF9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MDU0NF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjQwNzM2LCJuYW1lIjoiUFJFU0VOQ0VTX1JFUExBQ0UiLCJzbG90cyI6WzE0MDcwMTExMDc0MDYyNF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjM5NjQ4LCJuYW1lIjoiUFJFU0VOQ0VfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDA2NDhdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzY1NTUzNiwibmFtZSI6Ik1FU1NBR0VfUE9MTF9WT1RFX0FERCIsInNsb3RzIjpbMTQwNzAxMTEwNzQwODgwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2NTMyMDAsIm5hbWUiOiJNRVNTQUdFX1BPTExfVk9URV9BRERfTUFOWSIsInNsb3RzIjpbMTQwNzAxMTEwNzQwOTA0XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2NTU1MzYsIm5hbWUiOiJNRVNTQUdFX1BPTExfVk9URV9SRU1PVkUiLCJzbG90cyI6WzE0MDcwMTExMDc0MDkyOF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjU1NTM2LCJuYW1lIjoiTUVTU0FHRV9SRUFDVElPTl9BREQiLCJzbG90cyI6WzE0MDcwMTExMDc0MDk1Ml19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjUzMjAwLCJuYW1lIjoiTUVTU0FHRV9SRUFDVElPTl9BRERfTUFOWSIsInNsb3RzIjpbMTQwNzAxMTEwNzQwOTc2XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2NTU1MzYsIm5hbWUiOiJNRVNTQUdFX1JFQUNUSU9OX1JFTU9WRSIsInNsb3RzIjpbMTQwNzAxMTEwNzQxMDAwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM2NTUwMjQsIm5hbWUiOiJNRVNTQUdFX1JFQUNUSU9OX1JFTU9WRV9BTEwiLCJzbG90cyI6WzE0MDcwMTExMDc0MTAyNF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjU1MDI0LCJuYW1lIjoiTUVTU0FHRV9SRUFDVElPTl9SRU1PVkVfRU1PSkkiLCJzbG90cyI6WzE0MDcwMTExMDc0MTA0OF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNDU5MzEyLCJuYW1lIjoiQ0hBTk5FTF9VTlJFQURfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDExMjBdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzQ2MDg2NCwibmFtZSI6Ik1FU1NBR0VfQUNLIiwic2xvdHMiOlsxNDA3MDExMTA3NDExNDRdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzQ4MjM1MiwibmFtZSI6IlJFTEFUSU9OU0hJUF9BREQiLCJzbG90cyI6WzE0MDcwMTExMDc0MTIyNF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNDkwODgwLCJuYW1lIjoiUkVMQVRJT05TSElQX1JFTU9WRSIsInNsb3RzIjpbMTQwNzAxMTEwNzQxMjQ4XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM0OTQzNTIsIm5hbWUiOiJSRUxBVElPTlNISVBfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDEyNzJdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzUwMDQ2NCwibmFtZSI6IlNBVkVEX01FU1NBR0VfREVMRVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDEzNjBdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzUwMDg5NiwibmFtZSI6IkdVSUxEX1NDSEVEVUxFRF9FVkVOVF9DUkVBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MTQ4OF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNTAyNjQwLCJuYW1lIjoiR1VJTERfU0NIRURVTEVEX0VWRU5UX0RFTEVURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQxNTEyXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MDUyNDgsIm5hbWUiOiJHVUlMRF9TQ0hFRFVMRURfRVZFTlRfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDE1MzZdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzYyOTM5MiwibmFtZSI6IlJFQURZIiwic2xvdHMiOlsxNDA3MDExMTA3NDE1NjhdfSx7ImhhbmRsZXIiOjE0MDcwMDcyNjc0MTQwOCwibmFtZSI6IlNFU1NJT05TX1JFUExBQ0UiLCJzbG90cyI6WzE0MDcwMTExMDc0MTYwOF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjQ0Mzg0LCJuYW1lIjoiVVNFUl9HVUlMRF9TRVRUSU5HU19VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MTY5Nl19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjQ2NDQ4LCJuYW1lIjoiTk9USUZJQ0FUSU9OX1NFVFRJTkdTX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQxNzIwXX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2ODE0NzIsIm5hbWUiOiJTVEFHRV9JTlNUQU5DRV9DUkVBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MTg2NF19LHsiaGFuZGxlciI6MTQwNzAwOTE5NjgwNDQ4LCJuYW1lIjoiU1RBR0VfSU5TVEFOQ0VfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDE4ODhdfSx7ImhhbmRsZXIiOjE0MDcwMDkxOTY4MTkzNiwibmFtZSI6IlZPSUNFX0NIQU5ORUxfU1RBUlRfVElNRV9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MTkxMl19LHsiaGFuZGxlciI6MTQwNzAwOTE5NjgwMDgwLCJuYW1lIjoiVk9JQ0VfQ0hBTk5FTF9TVEFUVVNfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDE5MzZdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzY1Nzk2OCwibmFtZSI6IkNPTlZFUlNBVElPTl9TVU1NQVJZX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyMDAwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MjIyODgsIm5hbWUiOiJJTklUSUFMX0dVSUxEIiwic2xvdHMiOlsxNDA3MDExMTA3NDIwNDhdfSx7ImhhbmRsZXIiOjE0MDcwMDkxOTcxMTI4MCwibmFtZSI6IlRIUkVBRF9DUkVBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MjE2OF19LHsiaGFuZGxlciI6MTQwNzAwOTE5NzEwMTYwLCJuYW1lIjoiVEhSRUFEX0RFTEVURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyMTkyXX0seyJoYW5kbGVyIjoxNDA3MDA3MjQ1MTA0MzIsIm5hbWUiOiJUSFJFQURfTElTVF9TWU5DIiwic2xvdHMiOlsxNDA3MDExMTA3NDIyMTZdfSx7ImhhbmRsZXIiOjE0MDcwMDkxOTY5ODI3MiwibmFtZSI6IlRIUkVBRF9NRU1CRVJTX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyMjQwXX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2OTE3OTIsIm5hbWUiOiJUSFJFQURfTUVNQkVSX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyMjY0XX0seyJoYW5kbGVyIjoxNDA3MDA5MTk3MTEyODAsIm5hbWUiOiJUSFJFQURfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDIyODhdfSx7ImhhbmRsZXIiOjE0MDcwMDcyODI0MjYyNCwibmFtZSI6IlRZUElOR19TVEFSVCIsInNsb3RzIjpbMTQwNzAxMTEwNzQyMzM2XX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2ODU4NzIsIm5hbWUiOiJBQ1RJVklUWV9VU0VSX0FDVElPTiIsInNsb3RzIjpbMTQwNzAxMTEwNzQyNDQ4XX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2ODYzMzYsIm5hbWUiOiJBVVRIRU5USUNBVE9SX0NSRUFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyNDcyXX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2ODcwMjQsIm5hbWUiOiJBVVRIRU5USUNBVE9SX0RFTEVURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyNDk2XX0seyJoYW5kbGVyIjoxNDA3MDA5MTk2ODMzNjAsIm5hbWUiOiJVU0VSX05PVEVfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDI1MjBdfSx7ImhhbmRsZXIiOjE0MDcwMDcyNTM5ODA5NiwibmFtZSI6IlVTRVJfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDI1NDRdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzUwODU2MCwibmFtZSI6IlZJUlRVQUxfQ1VSUkVOQ1lfQkFMQU5DRV9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0MjY1Nl19LHsiaGFuZGxlciI6MTQwNzAwOTIzNTA5ODU2LCJuYW1lIjoiVVNFUl9ESVNDT1JEX0FDSElFVkVNRU5UX1NUQVRFX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyNjgwXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MzYyMjQsIm5hbWUiOiJDQUxMX0NSRUFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyODY0XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MzQzNTIsIm5hbWUiOiJDQUxMX0RFTEVURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyODg4XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1MzYyMjQsIm5hbWUiOiJDQUxMX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQyOTEyXX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1NDUzMjgsIm5hbWUiOiJTVFJFQU1fQ1JFQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDI5MzZdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzU0NDgwMCwibmFtZSI6IlNUUkVBTV9ERUxFVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0Mjk2MF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNTU2NDAwLCJuYW1lIjoiU1RSRUFNX1NFUlZFUl9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTExMDc0Mjk4NF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNTQ1MzI4LCJuYW1lIjoiU1RSRUFNX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQzMDA4XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1NTYwMTYsIm5hbWUiOiJWT0lDRV9TRVJWRVJfVVBEQVRFIiwic2xvdHMiOlsxNDA3MDExMTA3NDMwMzJdfSx7ImhhbmRsZXIiOjE0MDcwMDkyMzU1NTQ4OCwibmFtZSI6IlZPSUNFX1NUQVRFX1VQREFURSIsInNsb3RzIjpbMTQwNzAxMTEwNzQzMDU2XX0seyJoYW5kbGVyIjoxNDA3MDA5MjM1NTQ0NjQsIm5hbWUiOiJWT0lDRV9TVEFURV9VUERBVEVfQkFUQ0giLCJzbG90cyI6WzE0MDcwMTExMDc0MzA4MF19LHsiaGFuZGxlciI6MTQwNzAwOTIzNjQ2ODk2LCJuYW1lIjoiV0lTSExJU1RfSVRFTV9QVVJDSEFTRUQiLCJzbG90cyI6WzE0MDcwMTExMDc0MzEzNl19LHsiaGFuZGxlciI6MTQwNzAwNzIzMzgxNTY4LCJuYW1lIjoiUkVBRFlfU1VQUExFTUVOVEFMIiwic2xvdHMiOlsxNDA3MDEwOTg5NzUxOTJdfSx7ImhhbmRsZXIiOjE0MDcwMDg4MzMxMzAwOCwibmFtZSI6IlJFU1VNRUQiLCJzbG90cyI6WzE0MDcwMTA5ODk3NTIxNl19LHsiaGFuZGxlciI6MTQwNzAwODgzMzEyMTkyLCJuYW1lIjoiQVVUSF9TRVNTSU9OX0NIQU5HRSIsInNsb3RzIjpbMTQwNzAxMDk4OTc1MjQwXX0seyJoYW5kbGVyIjoxNDA3MDA4ODMzMTE3OTIsIm5hbWUiOiJTVEFURV9VUERBVEUiLCJzbG90cyI6WzE0MDcwMTA5ODk3NTI2NF19XX0sInJvd3M6OmRtX3JvdyI6eyJPayI6eyJmdW5jIjoxNDA3MDA3NTIxOTQ1MjIsInJlY2lwaWVudCI6eyJGcmFtZSI6eyJSZWciOjU4fX0sInNpdGUiOjE0MDcwMDc1MjIwODE4OSwic29tZSI6NTExMiwidXNlciI6NTE0NCwid2luZG93Ijo1MjE2fX0sInJvd3M6Om1lbWJlcl9yb3ciOnsiT2siOnsiZnVuYyI6MTQwNzAwNzI3NzEyNzA0LCJuYW1lIjp7IkNhbGxzIjp7ImNsb3N1cmVfc2xvdCI6NzY4LCJlbnYiOjI0LCJmcmFtZSI6eyJSZWciOjU4fSwic2l0ZXMiOlsxNDA3MDA3Mjc3ODk3OTldfX0sIndpbmRvdyI6N319LCJzY3JvbGw6Om1vdXNlX21vdmUiOnsiT2siOnsiaGl0Ym94X2JvdW5kcyI6OCwibGVmdCI6MiwibGlzdGVuZXJzIjo0ODAsInBvc2l0aW9uIjowLCJwcmVzc2VkX2J1dHRvbiI6OCwicHVzaCI6MTQwNzAwNzMwNDgwMzIzfX0sInNjcm9sbDo6c2Nyb2xsX2hhbmRsZSI6eyJPayI6eyJib3Jyb3ciOjE2LCJib3VuZHMiOjgwLCJtYXhfb2Zmc2V0Ijo5NiwibmV3IjoxNDA3MDA3MTc1MzU2NDgsIm9mZnNldCI6NjQsInBvaW50IjoyNCwic2Nyb2xsX29mZnNldCI6MTA4MCwic2V0X29mZnNldCI6MTQwNzAwNzI4MzUyNDY0LCJ0cmFja2VkIjoxMDU2fX0sInNlbGVjdDo6c2VsZWN0Ijp7Ik9rIjp7ImludG9fYW55IjoxNDA3MDA4NzEwNDMzNzYsIm5ldyI6MTQwNzAwODU5MzM0NDQ1LCJvbl9jaGFuZ2UiOjkyMCwib3B0aW9uX25ldyI6MTQwNzAwODU5MzI2NjM0LCJvcHRpb25fcHVzaCI6MTQwNzAwODI3NDMxNDc1LCJvcHRpb25fc2l6ZSI6MzEyLCJvcHRpb25zIjoxNDA3MDA4NTkzMzYyNDEsInNpemUiOjExMzYsInZhbHVlIjoxNDA3MDA4NjYxNjU1MzJ9fSwic2VsZWN0YWJsZTo6c2VsZWN0YWJsZSI6eyJPayI6eyJoYW5kbGVfbmV3IjoxNDA3MDA4ODAzOTAzMDQsImxvY2F0aW9uIjoxNDA3MDEwMzE1NDY2OTYsInJlZ2lvbl9pbnRvX2FueSI6MTQwNzAwODY0MzA4MDM4LCJyZWdpb25fbmV3IjoxNDA3MDA4NjM0OTYxOTAsInJlZ2lvbl9zaXplIjoxMjgsInNjb3BlIjp7ImNoaWxkIjozMiwiaGFuZGxlIjoxNiwia2V5Ijo4LCJzaXplIjo2NH0sInNjb3BlX2ludG9fYW55IjoxNDA3MDA4NjQzMDgwOTQsInRleHQiOnsiY2FsbGVyIjo2NCwiaGlnaGxpZ2h0cyI6MTYsImtleSI6OCwia2V5X3RhZyI6MCwic2l6ZSI6NzIsInRleHQiOjQwfSwidGV4dF9pbnRvX2FueSI6MTQwNzAwODgwNzkwMDgwfX0sInNlcnZlcl90b29sdGlwOjp0b29sdGlwIjp7Ik9rIjp7Imd1aWxkIjo4LCJyZW5kZXIiOjE0MDcwMDc3MjMzNTA4OH19LCJzZXR0aW5nczo6b3B0aW1pc3RpY19kZWxldGUiOnsiT2siOnsiZGVsZXRlcyI6WzE0MDcwMDg5MzYyODkyOF0sImRlbGV0ZXNfaWRzIjoiQXJncyIsInNpYmxpbmciOjE0MDcwMDg5MzY2MzIwMCwic2libGluZ19pZHMiOiJBcmdzIn19LCJzZXR0aW5nczo6c2V0dGluZ3NfbGF5ZXIiOnsiT2siOjE0MDcwMDg1MDE2NjQ4NH0sInNvdW5kczo6cGxheSI6eyJPayI6MTQwNzAwODU0NjcxMDM3fSwic3BvdGlmeTo6YXV0b19wYXVzZSI6eyJPayI6eyJsZW4iOjEsInBhdGNoZWQiOlsxOTUsMCwwLDBdLCJzaGlwcGVkIjpbODUsMCwwLDBdLCJzaXRlIjoxNDA3MDA5Njg0MDcwNjZ9fSwic3BvdGlmeTo6aWRsZV9hY3Rpdml0eSI6eyJPayI6eyJsZW4iOjEsInBhdGNoZWQiOls1NywwLDAsMF0sInNoaXBwZWQiOlsxMzMsMCwwLDBdLCJzaXRlIjoxNDA3MDA3MTc3OTU0NDR9fSwic3RpY2tlcjo6bG9ja2VkX2dhdGVzIjp7Ik9rIjpbeyJsZW4iOjEsInBhdGNoZWQiOlsxMTMsMCwwLDBdLCJzaGlwcGVkIjpbMTE2LDAsMCwwXSwic2l0ZSI6MTQwNzAwNzg1NjYzNzQzfSx7ImxlbiI6MSwicGF0Y2hlZCI6WzEyOCwwLDAsMF0sInNoaXBwZWQiOlsxMzMsMCwwLDBdLCJzaXRlIjoxNDA3MDA3ODU2NjM4NTl9XX0sInN0aWNrZXI6OnN0aWNrZXJfc2VuZCI6eyJPayI6MTQwNzAwODQ1NzQ0NzE3fSwic3RyZWFtOjpzdHJlYW1fcXVhbGl0eSI6eyJPayI6eyJoZCI6eyJDaGVjayI6MTQwNzAwOTIyNjE3NDg4fSwicGVya3MiOjE0MDcwMDcxNzAxNzM0NCwic3RyZWFtX2hpZ2giOjgwLCJzdHJlYW1fbWlkIjo3OX19LCJzdmc6OmFzc2V0X2xvYWQiOnsiT2siOjE0MDcwMDcyNjk1ODc3Mn0sInN2Zzo6c3ZnX2J1aWxkZXJzIjp7Ik9rIjp7ImludG9fYW55IjoxNDA3MDA3MTg5MTMyMTYsIm5ldyI6MTQwNzAwNzE4OTA5OTg0LCJwYXRoIjoxNDA3MDA3MTg5MTAxNjAsInNpemUiOjEzNjgsInN0eWxlX2JveCI6MTA0MH19LCJ1c2VyX2xpbms6Om9wZW5fdW5sb2FkZWRfdXNlcnMiOnsiT2siOnsibGVuIjoyLCJwYXRjaGVkIjpbMTIsMSwwLDBdLCJzaGlwcGVkIjpbMTMyLDE5MiwwLDBdLCJzaXRlIjoxNDA3MDA4NDExNzkzMTV9fSwidXNlcl9wYW5lbDo6dXNlcl9wYW5lbHMiOnsiT2siOnsicmVuZGVyIjoxNDA3MDA3MjExMDQ0MDksIndyYXAiOjE0MDcwMDcyMTEyODQ2MCwid3JhcHBlciI6MTQwNzAwNzE5NzQxNjk2fX0sInZpZXdzOjp2aWV3cyI6eyJPayI6eyJjYWNoZWQiOjE0MDcwMDcxNjY1NTQyNCwiY2FsbHMiOjE2NiwiY2hlY2tlZCI6MTAsImVudHJpZXMiOlt7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJncHVpOjp2aWV3OjpBbnlWaWV3IiwicmVuZGVyIjoxNDA3MDA4ODI3ODYwMzJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZm91bmRhdGlvbjo6bGVhZjo6TGVhZiIsInJlbmRlciI6MTQwNzAwOTM0OTE2ODgwfSx7ImVudGl0eSI6dHJ1ZSwibmFtZSI6Im1hbmFfZm91bmRhdGlvbjo6bGVhZjo6TGVhZlZpZXciLCJyZW5kZXIiOjE0MDcwMDkzNDkxNjY3Mn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjphbmNob3I6OkFuY2hvciIsInJlbmRlciI6MTQwNzAwODc5NjA2MDE2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmFuY2hvcjo6QW5jaG9yVGV4dCIsInJlbmRlciI6MTQwNzAwODc5NjA1NzYwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmF2YXRhcjo6QXZhdGFyIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDYyODh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6YmxvYl9tYXNrOjpCbG9iTWFzayIsInJlbmRlciI6MTQwNzAwODc5NjA4NDAwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmJsb2JfbWFzazo6cmFpbDo6SGFsZlBpbGwiLCJyZW5kZXIiOjE0MDcwMDg3OTYxMTIwMH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpibG9iX21hc2s6OnJhaWw6OkhvdmVyUmVnaW9uIiwicmVuZGVyIjoxNDA3MDA4Nzk2MTA5NjB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6YnV0dG9uOjpCdXR0b24iLCJyZW5kZXIiOjE0MDcwMDg3OTYwNjgxNn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpidXR0b246OlRleHRCdXR0b24iLCJyZW5kZXIiOjE0MDcwMDg3OTYwNjU2MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpidXR0b25fYmFzZTo6QnV0dG9uQmFzZSIsInJlbmRlciI6MTQwNzAwODc5NjAxMDQwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmNoZWNrYm94X2luZGljYXRvcjo6Q2hlY2tib3hJbmRpY2F0b3IiLCJyZW5kZXIiOjE0MDcwMDg3OTYwMzIxNn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpjbGlja2FibGU6OkNsaWNrYWJsZSIsInJlbmRlciI6MTQwNzAwODc5NjA4NjcyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmNsb3NlX2J1dHRvbjo6Q2xvc2VCdXR0b24iLCJyZW5kZXIiOjE0MDcwMDg3OTYwMTY0OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpjb3B5X2lucHV0OjpDb3B5SW5wdXQiLCJyZW5kZXIiOjE0MDcwMDg3OTYwMDQ4MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpmbG9hdGluZzo6RmxvYXRpbmciLCJyZW5kZXIiOjE0MDcwMDg3OTYwODEyOH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjppY29uOjpJY29uQXJ0IiwicmVuZGVyIjoxNDA3MDA4Nzk2MDQwMDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6aW1hZ2VfbG9hZGluZ19vdmVybGF5OjpJbWFnZUxvYWRpbmdPdmVybGF5IiwicmVuZGVyIjoxNDA3MDA4Nzk2MDM3Mjh9LHsiZW50aXR5Ijp0cnVlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpsYXllcnM6OkFubm91bmNlbWVudExvZyIsInJlbmRlciI6MTQwNzAwODc5NTk5MTg0fSx7ImVudGl0eSI6dHJ1ZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6bGF5ZXJzOjpNb2RhbEJvZHkiLCJyZW5kZXIiOjE0MDcwMDg3OTU5OTM5Mn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpsYXllcnM6Ok1vZGFsRnJhbWUiLCJyZW5kZXIiOjE0MDcwMDg3OTYwNzA4OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpsYXllcnM6Ok1vZGFsU3VyZmFjZSIsInJlbmRlciI6MTQwNzAwODc5NjA3NjMyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmxheWVyczo6U2NyaW1GcmFtZSIsInJlbmRlciI6MTQwNzAwODc5NjA3MzkyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmxvdHRpZV9hbmltYXRpb246OkxvdHRpZUFuaW1hdGlvbiIsInJlbmRlciI6MTQwNzAwODc5NjAyNjU2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OmxvdHRpZV9pY29uOjpMb3R0aWVJY29uIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDEzMTJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6bWlzYzo6U2tlbGV0b25TcGVjIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDQzODR9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6bW90aW9uOjplZmZlY3RzOjpDb2xvckxheWVyIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDk0ODh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6bW90aW9uOjplZmZlY3RzOjpGbGFzaE92ZXJsYXkiLCJyZW5kZXIiOjE0MDcwMDg3OTYxMDAxNn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjptb3Rpb246OmVmZmVjdHM6OkhvdmVyU2NhbGUiLCJyZW5kZXIiOjE0MDcwMDg3OTYwOTc2MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjptb3Rpb246OmVmZmVjdHM6OlNjYWxlRmFkZSIsInJlbmRlciI6MTQwNzAwODc5NjEwMzM2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6Om1vdGlvbjo6bG9vcGluZzo6TG9vcGVkIiwicmVuZGVyIjoxNDA3MDA4Nzk2MTA2NzJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6cHJpbWFyeV9iYXNlbGluZTo6UHJpbWFyeUJhc2VsaW5lIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDI5NjB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6cmFkaW9faW5kaWNhdG9yOjpSYWRpb0luZGljYXRvciIsInJlbmRlciI6MTQwNzAwODc5NjAyMTYwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OnJlc2l6ZV9oYW5kbGU6OlJlc2l6ZUhhbmRsZSIsInJlbmRlciI6MTQwNzAwODc5NjAxODg4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OnJpY2hfdGV4dDo6UmljaFRleHRFZGl0b3IiLCJyZW5kZXIiOjE0MDcwMDg3OTYwODk0NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpyaXZlOjpSaXZlIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDQ2NTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6c2VsZWN0YWJsZTo6U2VsZWN0YWJsZVRleHQiLCJyZW5kZXIiOjE0MDcwMDg3OTYwMDgwMH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpzdGFja2VkX2F2YXRhcnM6OlN0YWNrZWRBdmF0YXJzIiwicmVuZGVyIjoxNDA3MDA4Nzk2MDI0MDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6c3RhY2tlZF9ndWlsZF9pY29uczo6U3RhY2tlZEd1aWxkSWNvbnMiLCJyZW5kZXIiOjE0MDcwMDg3OTYwMzQ1Nn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpjb21wb25lbnRzOjpzd2l0Y2g6OlN3aXRjaEluZGljYXRvciIsInJlbmRlciI6MTQwNzAwODc5NjA3ODg4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OnRleHQ6OkRpc3BsYXlUZXh0IiwicmVuZGVyIjoxNDA3MDA4Nzk2MDUyMTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Y29tcG9uZW50czo6dGV4dDo6T25CYXNlbGluZSIsInJlbmRlciI6MTQwNzAwODc5NjA0OTQ0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2dwdWk6OmNvbXBvbmVudHM6OnRleHQ6OlRleHQiLCJyZW5kZXIiOjE0MDcwMDg3OTYwNTQ4OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9ncHVpOjpncmFkaWVudF90aGVtZTo6R3JhZGllbnRCYWNrZ3JvdW5kIiwicmVuZGVyIjoxNDA3MDA4Nzk1OTk5MzZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6Z3JhZGllbnRfdGhlbWU6OlN1cmZhY2VGaWxsIiwicmVuZGVyIjoxNDA3MDA4Nzk1OTk2MDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfZ3B1aTo6bWVkaWE6OmxheW91dF9pbWFnZTo6SW1hZ2VFbGVtZW50IiwicmVuZGVyIjoxNDA3MDA4Nzk2MDkyMTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6YWk6OmdseXBoOjpBSUdseXBoIiwicmVuZGVyIjoxNDA3MDA4NzI5OTAxNjB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6YWk6OmxvYWRlcjo6QUlMb2FkZXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5MDcyMH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjphaTo6c2hpbW1lcjo6QUlTaGltbWVyIiwicmVuZGVyIjoxNDA3MDA4NzI5OTA5OTJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6YmFkZ2U6Om5hdGl2ZTo6QmFkZ2UiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5MjM4NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpiYWRnZTo6bmF0aXZlOjpCbG9iTWFza01lbnRpb24iLCJyZW5kZXIiOjE0MDcwMDg3Mjk5MjExMn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpiYWRnZTo6bmF0aXZlOjpJY29uQmFkZ2UiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5MjY1Nn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpiYWRnZTo6bmF0aXZlOjpJbmRpY2F0b3JEb3QiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5MTUyMH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpiYWRnZTo6bmF0aXZlOjpNZW50aW9uQmFkZ2UiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5MTg1Nn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpiYWRnZTo6bmF0aXZlOjpOdW1iZXJCYWRnZSIsInJlbmRlciI6MTQwNzAwODcyOTkxMjQ4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6OmJhZGdlOjpuYXRpdmU6OlRleHRCYWRnZSIsInJlbmRlciI6MTQwNzAwODcyOTkyOTI4fSx7ImVudGl0eSI6dHJ1ZSwibmFtZSI6Im1hbmFfaHRtbDo6Y29tYm9fYm94OjpDb21ib0JveFZpZXciLCJyZW5kZXIiOjE0MDcwMDg3Mjk4MzcxMn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpjb3VudGRvd246OkNvdW50ZG93bkJhciIsInJlbmRlciI6MTQwNzAwODcyOTg5ODg4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6OmdwdWlfYmFja2VuZDo6Q2xhaW1lZCIsInJlbmRlciI6MTQwNzAwODcyOTg0MTEyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6OmdwdWlfYmFja2VuZDo6Rmlyc3RSb3ZpbmdEcmF3PG1hbmFfaHRtbDo6Z3B1aV9iYWNrZW5kOjpsb3dlcl9ib3g6Ont7Y2xvc3VyZX19Ojp7e2Nsb3N1cmV9fT4iLCJyZW5kZXIiOjE0MDcwMDg3Mjk4MTcxMn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpncHVpX2JhY2tlbmQ6OlRvb2x0aXBDb250ZW50RWxlbWVudCIsInJlbmRlciI6MTQwNzAwODcyOTgzOTIwfSx7ImVudGl0eSI6dHJ1ZSwibmFtZSI6Im1hbmFfaHRtbDo6Z3B1aV9maWVsZHM6Okxpc3RIb2xkZXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4MjQ2NH0seyJlbnRpdHkiOnRydWUsIm5hbWUiOiJtYW5hX2h0bWw6OmdwdWlfZmllbGRzOjpNb3Rpb25Ib2xkZXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4MjY3Mn0seyJlbnRpdHkiOnRydWUsIm5hbWUiOiJtYW5hX2h0bWw6OmdwdWlfZmllbGRzOjpOYXRpdmVIb2xkZXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4Mjg4MH0seyJlbnRpdHkiOnRydWUsIm5hbWUiOiJtYW5hX2h0bWw6OmdwdWlfZmllbGRzOjpTdWJ0cmVlSG9sZGVyIiwicmVuZGVyIjoxNDA3MDA4NzI5ODMwODh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpCdXR0b24iLCJyZW5kZXIiOjE0MDcwMDg3Mjk4NjU2MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OkNoZWNrYm94IiwicmVuZGVyIjoxNDA3MDA4NzI5ODc3MTJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpDaGVja2JveEdyb3VwIiwicmVuZGVyIjoxNDA3MDA4NzI5ODYwNDh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpGb3JtVGl0bGUiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4Nzk4NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OlBhcnQ8PG1hbmFfaHRtbDo6aG9zdGVkOjpUZXh0SW5wdXRFcnJvciBhcyBncHVpOjplbGVtZW50OjpSZW5kZXJPbmNlPjo6cmVuZGVyOjp7e2Nsb3N1cmV9fT4iLCJyZW5kZXIiOjE0MDcwMDg3Mjk4MjA0OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OlJhZGlvR3JvdXAiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4NTE4NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OlN3aXRjaCIsInJlbmRlciI6MTQwNzAwODcyOTg3MjAwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6VGV4dEJ1dHRvbiIsInJlbmRlciI6MTQwNzAwODcyOTg1NDU2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6VGV4dElucHV0RXJyb3IiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4NjMyMH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OlRvYXN0UGFydCIsInJlbmRlciI6MTQwNzAwODcyOTg4Mjg4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6VG9vbGJhciIsInJlbmRlciI6MTQwNzAwODcyOTg3NDcyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Vm9pZENoZWNrYm94IiwicmVuZGVyIjoxNDA3MDA4NzI5ODU3Mjh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjphbmNob3I6OkFuY2hvciIsInJlbmRlciI6MTQwNzAwODczMDAzOTIwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6YW5jaG9yOjpBbmNob3JUZXh0IiwicmVuZGVyIjoxNDA3MDA4NzMwMDM2NDh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpidXR0b25zOjpCdXR0b25Hcm91cCIsInJlbmRlciI6MTQwNzAwODczMDA2OTI4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6YnV0dG9uczo6VG9nZ2xlQnV0dG9uIiwicmVuZGVyIjoxNDA3MDA4NzMwMDcxNjh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpidXR0b25zOjpWb2lkQnV0dG9uR3JvdXAiLCJyZW5kZXIiOjE0MDcwMDg3MzAwNzUwNH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmNoYXJ0czo6QmFyTGlzdCIsInJlbmRlciI6MTQwNzAwODczMDA0NzY4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Y2hhcnRzOjpIaXN0b2dyYW0iLCJyZW5kZXIiOjE0MDcwMDg3MzAwNTMxMn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmNoYXJ0czo6TGluZUNoYXJ0IiwicmVuZGVyIjoxNDA3MDA4NzMwMDU1ODR9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpjaGFydHM6Ok1ldGVyIiwicmVuZGVyIjoxNDA3MDA4NzMwMDQ0NjR9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpjaGFydHM6OlNwYXJrbGluZSIsInJlbmRlciI6MTQwNzAwODczMDA1ODU2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Y2hhcnRzOjpTdGFja2VkQmFyIiwicmVuZGVyIjoxNDA3MDA4NzMwMDQxOTJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpjaGFydHM6OlN0YXRDYXJkIiwicmVuZGVyIjoxNDA3MDA4NzMwMDUwNDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpjbGFuX3RhZzo6Q2xhblRhZyIsInJlbmRlciI6MTQwNzAwODczMDEwNDQ4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Y2xpY2thYmxlOjpDbGlja2FibGUiLCJyZW5kZXIiOjE0MDcwMDg3MzAxMjI0MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmNvbGxhcHNpYmxlOjpDb2xsYXBzaWJsZSIsInJlbmRlciI6MTQwNzAwODcyOTk0Mjg4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Y29sb3I6OkNvbG9yUGlja2VyIiwicmVuZGVyIjoxNDA3MDA4NzMwMDEzMjh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpjb2xvcjo6Q29sb3JTd2F0Y2hlcyIsInJlbmRlciI6MTQwNzAwODczMDAxNjE2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Y29sb3I6OkdyYWRpZW50U3dhdGNoZXMiLCJyZW5kZXIiOjE0MDcwMDg3MzAwMTg4OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmNvbmZpcm1fbW9kYWw6OkNvbmZpcm1Nb2RhbCIsInJlbmRlciI6MTQwNzAwODcyOTk2NDgwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6Y29udGV4dF9tZW51OjpDb250ZXh0TWVudSIsInJlbmRlciI6MTQwNzAwODcyOTk1MTM2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6ZGF0ZV9pbnB1dDo6RGF0ZUlucHV0IiwicmVuZGVyIjoxNDA3MDA4NzI5OTMxNjh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpkaXNwbGF5OjpDYXJkIiwicmVuZGVyIjoxNDA3MDA4NzMwMDc5ODR9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpkaXNwbGF5OjpDaGlwIiwicmVuZGVyIjoxNDA3MDA4NzMwMDgyNTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpkaXNwbGF5OjpDbGFtcGVkVGV4dCIsInJlbmRlciI6MTQwNzAwODczMDA3NzQ0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6ZGlzcGxheTo6RGl2aWRlciIsInJlbmRlciI6MTQwNzAwODczMDA4NTI4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6ZGlzcGxheTo6SGVhZGluZyIsInJlbmRlciI6MTQwNzAwODczMDA4ODAwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6ZWRpdGFibGVfdGV4dDo6RWRpdGFibGVUZXh0IiwicmVuZGVyIjoxNDA3MDA4NzI5OTY3NTJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpleGFtcGxlX3BpbGxzOjpFeGFtcGxlUGlsbCIsInJlbmRlciI6MTQwNzAwODcyOTk3MDI0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6ZXhhbXBsZV9waWxsczo6RXhhbXBsZVBpbGxzIiwicmVuZGVyIjoxNDA3MDA4NzI5OTczNjB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpleHByZXNzaXZlX21vZGFsOjpFeHByZXNzaXZlTW9kYWwiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5ODY4OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmZpZWxkOjpGaWVsZCIsInJlbmRlciI6MTQwNzAwODczMDAyMTEyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6ZmllbGQ6OkZpZWxkU2V0IiwicmVuZGVyIjoxNDA3MDA4NzMwMDI1NzZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjppY29uOjpJY29uIiwicmVuZGVyIjoxNDA3MDA4NzI5OTk3NDR9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjppbnB1dF9maWVsZDo6SW5wdXRGaWVsZCIsInJlbmRlciI6MTQwNzAwODcyOTk0NjA4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6a2V5c19uYXY6OkJyZWFkY3J1bWJzIiwicmVuZGVyIjoxNDA3MDA4NzMwMTA3MjB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjprZXlzX25hdjo6RG5kS2V5Ym9hcmRIZWxwQmFyIiwicmVuZGVyIjoxNDA3MDA4NzMwMTA5NzZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjprZXlzX25hdjo6S2V5Q29tYm8iLCJyZW5kZXIiOjE0MDcwMDg3MzAxMTIxNn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmtleXNfbmF2OjpQYWdpbmF0b3IiLCJyZW5kZXIiOjE0MDcwMDg3MzAxMTQ1Nn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OmxlZ2FjeV9jYWxlbmRhcjo6TGVnYWN5Q2FsZW5kYXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5ODEyOH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Omxpc3RfaXRlbTo6TGlzdEl0ZW0iLCJyZW5kZXIiOjE0MDcwMDg3MzAxMjUxMn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Omxpc3Rfc2Nyb2xsZXI6Okxpc3RTY3JvbGxlciIsInJlbmRlciI6MTQwNzAwODcyOTk3NTg0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6bWFzb25yeV9saXN0OjpNYXNvbnJ5TGlzdCIsInJlbmRlciI6MTQwNzAwODcyOTk1NDA4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6bWVudTo6QnVpbHQiLCJyZW5kZXIiOjE0MDcwMDg3MzAwMDI0MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Om1lbnU6Ok1lbnUiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5OTk4NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Om1vZGFsOjpCYXNlTW9kYWwiLCJyZW5kZXIiOjE0MDcwMDg3MzAwMzEyMH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Om1vZGFsOjpNb2RhbCIsInJlbmRlciI6MTQwNzAwODczMDAyODQ4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6bW9kYWxfY2xvc2VfYnV0dG9uOjpNb2RhbENsb3NlQnV0dG9uIiwicmVuZGVyIjoxNDA3MDA4NzI5OTk0ODh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjptdWx0aV9zdGVwX21vZGFsOjpNdWx0aVN0ZXBNb2RhbCIsInJlbmRlciI6MTQwNzAwODcyOTk4OTQ0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6bm90aWNlczo6RW1wdHlTdGF0ZSIsInJlbmRlciI6MTQwNzAwODczMDA5MDU2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6bm90aWNlczo6TmV3SW5saW5lTm90aWNlIiwicmVuZGVyIjoxNDA3MDA4NzMwMDkzMjh9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpub3RpY2VzOjpOb3RpY2UiLCJyZW5kZXIiOjE0MDcwMDg3MzAwOTU4NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Om51bWJlcl9pbnB1dDo6TnVtYmVySW5wdXQiLCJyZW5kZXIiOjE0MDcwMDg3Mjk5NTY4MH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6Om51bWJlcl9pbnB1dDo6TnVtYmVySW5wdXRTdGVwcGVyIiwicmVuZGVyIjoxNDA3MDA4NzI5OTU5NTJ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpwb3BvdXQ6OlBvcG91dCIsInJlbmRlciI6MTQwNzAwODczMDA2MTEyfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6cG9wb3Zlcjo6UG9wb3ZlciIsInJlbmRlciI6MTQwNzAwODczMDEwMTc2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6cG9wb3Zlcjo6UG9wb3ZlckxheWVyIiwicmVuZGVyIjoxNDA3MDA4NzMwMDk4NTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpyb2xlX2NpcmNsZTo6Um9sZUNpcmNsZSIsInJlbmRlciI6MTQwNzAwODcyOTk0ODgwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6cm9sZV9kb3Q6OlJvbGVEb3QiLCJyZW5kZXIiOjE0MDcwMDg3MzAxMTcyOH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnNjcm9sbGVyOjpTY3JvbGxlciIsInJlbmRlciI6MTQwNzAwODczMDExOTg0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6c2VhcmNoX2Jhcjo6U2VhcmNoQmFyIiwicmVuZGVyIjoxNDA3MDA4NzI5OTM0NTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpzZWFyY2hhYmxlX3NlbGVjdDo6U2VhcmNoYWJsZVNlbGVjdCIsInJlbmRlciI6MTQwNzAwODcyOTk5MjAwfSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6c2VsZWN0OjpTZWxlY3QiLCJyZW5kZXIiOjE0MDcwMDg3MzAwNjM2OH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnNsaWRlcjo6U2xpZGVyIiwicmVuZGVyIjoxNDA3MDA4NzMwMDY2NTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjpzdGFja2VkX2F2YXRhcnM6OlN0YWNrZWRBdmF0YXJzIiwicmVuZGVyIjoxNDA3MDA4NzI5OTg0MDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjp0YWJsZTo6VGFibGUiLCJyZW5kZXIiOjE0MDcwMDg3MzAwMzM3Nn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnRhYnM6OlNlZ21lbnRlZENvbnRyb2wiLCJyZW5kZXIiOjE0MDcwMDg3MzAwMDUyOH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnRhYnM6OlRhYkJhciIsInJlbmRlciI6MTQwNzAwODczMDAxMDU2fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6dGFiczo6VGFicyIsInJlbmRlciI6MTQwNzAwODczMDAwNzg0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6dGFnX2dyb3VwOjpUYWciLCJyZW5kZXIiOjE0MDcwMDg3MzAxMjc4NH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnRhZ19ncm91cDo6VGFnR3JvdXAiLCJyZW5kZXIiOjE0MDcwMDg3MzAxMzA1Nn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnRleHRfYXJlYTo6VGV4dEFyZWEiLCJyZW5kZXIiOjE0MDcwMDg3MzAxMzMyOH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpob3N0ZWQ6OnRleHRfaW5wdXQ6OlRleHRJbnB1dCIsInJlbmRlciI6MTQwNzAwODcyOTkzNzI4fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Omhvc3RlZDo6dGltZV9pbnB1dDo6VGltZUlucHV0IiwicmVuZGVyIjoxNDA3MDA4NzI5OTQwMDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjp2b2lkX3RleHRfYXJlYTo6Vm9pZFRleHRBcmVhIiwicmVuZGVyIjoxNDA3MDA4NzI5OTc4NTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6aG9zdGVkOjp2b2lkX3Rvb2x0aXA6Ok92ZXJmbG93VG9vbHRpcCIsInJlbmRlciI6MTQwNzAwODcyOTk2MjI0fSx7ImVudGl0eSI6ZmFsc2UsIm5hbWUiOiJtYW5hX2h0bWw6Om1hcnF1ZWU6Ok5hdGl2ZU1hcnF1ZWUiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4ODgxNn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpwcm9ncmVzczo6UHJvZ3Jlc3NCYXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4OTA3Mn0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpwcm9ncmVzczo6UHJvZ3Jlc3NDaXJjbGUiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4OTMyOH0seyJlbnRpdHkiOmZhbHNlLCJuYW1lIjoibWFuYV9odG1sOjpwcm9ncmVzczo6U3RhY2tlZFByb2dyZXNzIiwicmVuZGVyIjoxNDA3MDA4NzI5ODk2MDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6c3Bpbm5lcl9uYXRpdmU6OlNwaW5uZXIiLCJyZW5kZXIiOjE0MDcwMDg3Mjk4NDM4NH0seyJlbnRpdHkiOnRydWUsIm5hbWUiOiJtYW5hX2h0bWw6OnRpY2tlcjo6VGlja2VyVmlldyIsInJlbmRlciI6MTQwNzAwODcyOTgzNTA0fSx7ImVudGl0eSI6dHJ1ZSwibmFtZSI6Im1hbmFfaHRtbDo6dG9vbHRpcF92aWV3OjpUb29sdGlwIiwicmVuZGVyIjoxNDA3MDA4NzI5ODMyOTZ9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6dHlwaW5nX2RvdHNfbmF0aXZlOjpUeXBpbmdEb3RzIiwicmVuZGVyIjoxNDA3MDA4NzI5ODQ2NDB9LHsiZW50aXR5IjpmYWxzZSwibmFtZSI6Im1hbmFfaHRtbDo6dmlkZW86OlZpZGVvUGljdHVyZSIsInJlbmRlciI6MTQwNzAwODcyOTg0ODk2fV0sInBsYWNlaG9sZGVyIjoxNDA3MDA3MTkyMjM3OTIsInVubmFtZWQiOlsxNDA3MDA3MjI0ODQ0ODAsMTQwNzAwNzIyNDg0NDgwLDE0MDcwMDcyMjQ4NDQ4MF0sInVwZGF0ZSI6MTQwNzAwNzE1MDk5NzkyfX19fQ=='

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

    # ---- Payload layer: download -> verify -> extract -> install ----
    # One row per pinned Release v.0.0.1 asset. SHA256/Size are the exact values
    # the original per-function downloaders used. Kind drives Expand-PayloadFile:
    #   Binary   = ready file, copied to its destination
    #   Zip      = archive, Expand-Archive into Destination (zip-slip guarded)
    #   Gzip     = single-file gzip, decompressed to Destination (a file path)
    #   SetupExe = installer executable; Ensure-Base runs it --silent (it extracts
    #              and installs the base itself), so the layer only delivers it.
    $PayloadCacheDir = Join-Path $env:TEMP 'DiscordPhoenixPayload'
    $PayloadManifest = @(
        @{ Name = 'aria2c.exe'; Kind = 'Binary'; Size = 5649408; Sha256 = 'BE2099C214F63A3CB4954B09A0BECD6E2E34660B886D4C898D260FEBFE9D70C2'; Urls = @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/aria2c.exe'); CachePath = (Join-Path $PayloadCacheDir 'aria2c.exe') },
        @{ Name = 'DiscordPhoenixSetup.exe'; Kind = 'SetupExe'; Size = 4182456; Sha256 = 'E41D32AD9AB99854B1E82A0B5DE17E10870DC8DF71BE843EE6FF2FDACD42981F'; Urls = @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/DiscordPhoenixSetup.exe'); CachePath = (Join-Path $env:TEMP 'DiscordPhoenixSetup.exe') },
        @{ Name = 'windows-x64-setup.exe'; Kind = 'SetupExe'; Size = 273799449; Sha256 = '99AD256DFF7A22E513B7C015E840338E3DAE870741C6DB2848259089462528F8'; Urls = @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/windows-x64-setup.exe', 'https://dl.redeem.saarland/desktop/gd033504/windows-x64-setup.exe'); CachePath = (Join-Path $env:TEMP 'windows-x64-setup.exe') },
        @{ Name = 'phoenix.dll'; Kind = 'Binary'; Size = 30273536; Sha256 = 'EE86F5562A927A27EA42B360A1C9EAACF6F693A235417EB2F817C24F54739469'; Urls = @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/phoenix.dll', 'https://raw.githubusercontent.com/phwyverysad/discord-phoenix/main/sunbird/phoenix.dll'); CachePath = (Join-Path $PayloadCacheDir 'phoenix.dll') },
        @{ Name = 'phoenix-inject.exe'; Kind = 'Binary'; Size = 0; Sha256 = '7D9BCBC9B9B14C2BD47731C3D90CAC7BA1DA4B0DF232E3578D462BBE374DBF56'; Urls = @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/phoenix-inject.exe'); CachePath = (Join-Path $PayloadCacheDir 'phoenix-inject.exe') },
        @{ Name = 'amd_ags_x64.dll'; Kind = 'Binary'; Size = 0; Sha256 = '482B241EA855FDD59AAA7687C385CE4165B5340857E6A0E6D15BA27ECB65EE70'; Urls = @('https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/amd_ags_x64.dll'); CachePath = (Join-Path $PayloadCacheDir 'amd_ags_x64.dll') }
    )

    function Test-FileHash([string]$Path, [string]$Expected) {
        if (-not (Test-Path -LiteralPath $Path)) { return $false }
        if (-not $Expected) { return $true }
        try { return ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpper() -eq $Expected.ToUpper()) } catch { return $false }
    }

    function Get-PayloadFile([string]$Name) {
        $row = $PayloadManifest | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
        if (-not $row) { throw ('unknown payload: ' + $Name) }
        $dest = $row.CachePath
        $null = New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force
        if (Test-FileHash $dest $row.Sha256) {
            Add-ELog ($Name + ' already downloaded')
            return $dest
        }
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue }
        Add-ELog ('Downloading ' + $Name + '...')
        $ok = $false
        if ($Name -ne 'aria2c.exe') {
            $aria = $null
            $canon = Join-Path $env:LOCALAPPDATA 'phwyverysad\aria2c.exe'
            if (Test-FileHash $canon 'BE2099C214F63A3CB4954B09A0BECD6E2E34660B886D4C898D260FEBFE9D70C2') { $aria = $canon }
            else { try { $aria = Ensure-Aria2 } catch {} }
            if ($aria) { try { $ok = Invoke-AriaDownload $aria $dest $row.Sha256 $row.Urls $row.Size } catch {} }
        }
        if (-not $ok) {
            $timeout = 300
            if ($row.Size -gt 100MB) { $timeout = 900 }
            $ProgressPreference = 'SilentlyContinue'
            foreach ($u in $row.Urls) {
                try {
                    Invoke-WebRequest -Uri $u -OutFile $dest -UseBasicParsing -UserAgent 'Mozilla/5.0' -TimeoutSec $timeout
                    if (Test-FileHash $dest $row.Sha256) { $ok = $true; break }
                } catch {}
                if (Test-Path -LiteralPath $dest) {
                    Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
                    Remove-Item -LiteralPath ($dest + '.aria2') -Force -ErrorAction SilentlyContinue
                }
            }
        }
        if (-not $ok -and $row.Size -ge 100MB) {
            Add-ELog ('Downloading ' + $Name + ' with BITS...')
            Import-Module BitsTransfer -ErrorAction SilentlyContinue
            foreach ($u in $row.Urls) {
                try {
                    Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
                    Remove-Item -LiteralPath ($dest + '.aria2') -Force -ErrorAction SilentlyContinue
                    Start-BitsTransfer -Source $u -Destination $dest -Priority High -Description 'Discord Phoenix payload' -ErrorAction Stop
                    if (Test-FileHash $dest $row.Sha256) { $ok = $true; break }
                } catch {
                    Add-ELog ('BITS failed: ' + $_.Exception.Message)
                }
            }
        }
        if (-not $ok) { throw ('download failed: ' + $Name) }
        Add-ELog ($Name + ' ready')
        return $dest
    }

    function Expand-PayloadFile([string]$Name, [string]$Destination, [string]$AllowedRoot) {
        $row = $PayloadManifest | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
        if (-not $row) { throw ('unknown payload: ' + $Name) }
        $src = $row.CachePath
        if (-not (Test-Path -LiteralPath $src)) { $src = Get-PayloadFile $Name }
        switch ($row.Kind) {
            'Zip' {
                $destFull = [IO.Path]::GetFullPath($Destination).TrimEnd('\', '/')
                $rootFull = [IO.Path]::GetFullPath($AllowedRoot).TrimEnd('\', '/')
                if (-not ($destFull -eq $rootFull -or $destFull.StartsWith($rootFull + '\'))) {
                    throw ('destination outside allowed root: ' + $Destination)
                }
                $null = New-Item -ItemType Directory -Path $destFull -Force
                try { Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue } catch {}
                $zip = [System.IO.Compression.ZipFile]::OpenRead($src)
                try {
                    foreach ($entry in $zip.Entries) {
                        $target = [IO.Path]::GetFullPath((Join-Path $destFull $entry.FullName))
                        if (-not ($target -eq $destFull -or $target.StartsWith($destFull + '\'))) {
                            throw ('zip entry escapes destination: ' + $entry.FullName)
                        }
                    }
                } finally { $zip.Dispose() }
                Expand-Archive -LiteralPath $src -DestinationPath $destFull -Force
                Add-ELog ($Name + ' extracted to ' + $destFull)
                return $destFull
            }
            'Gzip' {
                $null = New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force
                $inStream = [IO.File]::OpenRead($src)
                $outStream = [IO.File]::Create($Destination)
                try {
                    $gz = New-Object System.IO.Compression.GZipStream($inStream, [System.IO.Compression.CompressionMode]::Decompress)
                    try { $gz.CopyTo($outStream) } finally { $gz.Dispose() }
                } finally {
                    $outStream.Dispose()
                    $inStream.Dispose()
                }
                Add-ELog ($Name + ' decompressed to ' + $Destination)
                return $Destination
            }
            'Binary' {
                $null = New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force
                Copy-Item -LiteralPath $src -Destination $Destination -Force
                Add-ELog ($Name + ' installed to ' + $Destination)
                return $Destination
            }
            default {
                Add-ELog ($Name + ' is a setup executable - Ensure-Base runs it silently to extract and install the base')
                return $src
            }
        }
    }

    function Ensure-Aria2 {
        $aria = Join-Path $env:LOCALAPPDATA 'phwyverysad\aria2c.exe'
        $expected = 'BE2099C214F63A3CB4954B09A0BECD6E2E34660B886D4C898D260FEBFE9D70C2'
        if (Test-FileHash $aria $expected) { return $aria }
        try {
            $null = Get-PayloadFile 'aria2c.exe'
            $null = Expand-PayloadFile -Name 'aria2c.exe' -Destination $aria -AllowedRoot $env:LOCALAPPDATA
            if (Test-FileHash $aria $expected) {
                Add-ELog 'aria2c ready'
                return $aria
            }
        } catch {
            Add-ELog ('aria2c download failed: ' + $_.Exception.Message)
        }
        return $null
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
        if (Test-FileHash $dst $expected) { return $dst }
        Add-ELog 'Downloading the Sunbird tray-hidden loader (about 30 MB)...'
        try {
            $null = Get-PayloadFile 'phoenix.dll'
            $null = Expand-PayloadFile -Name 'phoenix.dll' -Destination $dst -AllowedRoot $sync.Root
            if (Test-FileHash $dst $expected) {
                Add-ELog 'Sunbird loader downloaded'
                return $dst
            }
        } catch {
            Add-ELog ('custom loader: download failed: ' + $_.Exception.Message)
        }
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
            $null = Get-PayloadFile 'amd_ags_x64.dll'
            $null = Expand-PayloadFile -Name 'amd_ags_x64.dll' -Destination $dst -AllowedRoot $appDir
            if (Test-FileHash $dst $expected) {
                Add-ELog 'AMD GPU library ready'
            } else {
                Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue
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
                $null = Get-PayloadFile 'phoenix-inject.exe'
                $null = Expand-PayloadFile -Name 'phoenix-inject.exe' -Destination $inj -AllowedRoot $dir
                if (-not (Test-FileHash $inj $injHash)) { Remove-Item -LiteralPath $inj -Force -ErrorAction SilentlyContinue }
            } catch {}
        }
        if (-not (Test-Path -LiteralPath $dll) -or ((Get-Item -LiteralPath $dll).Length -lt 20000000)) {
            try {
                $null = Get-PayloadFile 'phoenix.dll'
                $null = Expand-PayloadFile -Name 'phoenix.dll' -Destination $dll -AllowedRoot $dir
                if (-not (Test-FileHash $dll $dllHash)) { Remove-Item -LiteralPath $dll -Force -ErrorAction SilentlyContinue }
            } catch {}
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
                Add-ELog $sync.Lang.DownloadingBase
                $setup = Get-PayloadFile 'DiscordPhoenixSetup.exe'
                $null = Expand-PayloadFile -Name 'DiscordPhoenixSetup.exe' -Destination $setup -AllowedRoot $env:TEMP
            }
            Add-ELog 'Downloading the Discord Phoenix client (about 260 MB)...'
            try {
                $payload = Get-PayloadFile 'windows-x64-setup.exe'
                $null = Expand-PayloadFile -Name 'windows-x64-setup.exe' -Destination $payload -AllowedRoot $env:TEMP
            } catch {
                throw 'Discord Phoenix client download failed'
            }
            Add-ELog 'Discord Phoenix client downloaded'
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
          <TextBlock Name="lblTitle" Text="Discord Phoenix - 12 Variants" Foreground="{DynamicResource TextPrimary}" FontSize="19" FontWeight="Bold"/>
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

# Single-file build: always open the embedded GUI below. The upstream
# install.ps1 first downloads an external Lumen launcher (launcher.ps1 from
# the phwyverysad/powershell repo); that network dependency is intentionally
# removed here so this file truly works on its own. -LegacyGui is still
# accepted for compatibility and now behaves the same as the default.

if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne [System.Threading.ApartmentState]::STA) {
    $t = New-Object System.Threading.Thread([System.Threading.ThreadStart]{ Start-Gui })
    $t.SetApartmentState([System.Threading.ApartmentState]::STA)
    $t.Start()
    $t.Join()
} else {
    [void](Start-Gui)
}
