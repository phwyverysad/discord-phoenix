@echo off
set FW=C:\Windows\Microsoft.NET\Framework64\v4.0.30319
"%FW%\csc.exe" /nologo /target:winexe /out:dist\DiscordPhoenixSetup.exe /win32icon:setup\app.ico /r:"%FW%\System.Windows.Forms.dll" /r:"%FW%\System.Drawing.dll" /r:"%FW%\System.Web.Extensions.dll" setup\DiscordPhoenixSetup.cs
