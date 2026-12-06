$files = Get-ChildItem 'C:\Users\woran\Downloads\*\windows-x64-setup.exe','C:\Users\woran\Downloads\*\sunbird-windows-x86_64.exe' -ErrorAction SilentlyContinue
foreach ($f in $files) {
  Write-Output "=== $($f.FullName) ==="
  $f.VersionInfo | Format-List FileDescription,ProductName,CompanyName,FileVersion,ProductVersion,OriginalFilename | Out-String
}
