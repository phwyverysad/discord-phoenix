$dir = 'C:\Users\woran\Downloads\โฟลเดอร์ใหม่'
Get-ChildItem $dir -File | ForEach-Object {
  Write-Output "=== $($_.FullName) ==="
  $_.VersionInfo | Format-List FileDescription,ProductName,CompanyName,FileVersion,ProductVersion,OriginalFilename | Out-String
}
