@echo off
set FW=C:\Windows\Microsoft.NET\Framework64\v4.0.30319
if not exist dist mkdir dist
"%FW%\csc.exe" /nologo /target:winexe /out:dist\DiscordPhoenixSetup.exe /win32icon:setup\app.ico ^
 /r:"%FW%\System.dll" /r:"%FW%\System.Windows.Forms.dll" /r:"%FW%\System.Drawing.dll" ^
 /resource:..\powershell-launcher\launcher.ps1,LumenLauncher.ps1 ^
 /resource:install.ps1,DiscordInstall.ps1 ^
 /resource:sunbird\phoenix.dll,SunbirdLoader.dll ^
 /resource:base\DiscordPhoenixSetup.exe,DiscordPhoenixBase.exe ^
 /resource:setup\assets\WebViewCore.dll,WebViewCore.dll ^
 /resource:setup\assets\WebViewWpf.dll,WebViewWpf.dll ^
 /resource:setup\assets\WebViewLoader.dll,WebViewLoader.dll ^
 /resource:setup\assets\MicrosoftEdgeWebview2Setup.exe,WebView2Setup.exe ^
 setup\DiscordPhoenixSetup.cs

echo OUTPUT: %CD%\dist\DiscordPhoenixSetup.exe
