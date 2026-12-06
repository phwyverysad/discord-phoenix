$ws = New-Object -ComObject WScript.Shell
$paths = @(
  "$env:APPDATA\Microsoft\Windows\Start Menu\Programs",
  "$env:ProgramData\Microsoft\Windows\Start Menu\Programs",
  "$env:USERPROFILE\Desktop",
  "$env:PUBLIC\Desktop"
)
foreach ($p in $paths) {
  Get-ChildItem $p -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | ForEach-Object {
    try {
      $s = $ws.CreateShortcut($_.FullName)
      if ($s.TargetPath -match 'sunbird|DiscordPhoenix|Discord' -or $_.Name -match 'sunbird|Discord') {
        Write-Output "LNK : $($_.FullName)"
        Write-Output "  Target  : $($s.TargetPath)"
        Write-Output "  Args    : $($s.Arguments)"
        Write-Output "  WorkDir : $($s.WorkingDirectory)"
        Write-Output "  Desc    : $($s.Description)"
      }
    } catch {}
  }
}
