$log = 'C:\Users\woran\AppData\Local\Claude-3p\scratch-workspaces\d3e02fdd-af7b-46c2-8e3c-3854a8b248aa\00000000-0000-4000-8000-000000000001\scratch-2026-12-06-7acb97\excl_result.txt'
$lines = @()
$paths = @(
  "$env:LOCALAPPDATA\Sunbird",
  "$env:LOCALAPPDATA\DiscordPhoenix",
  "C:\Users\woran\Downloads\71F7~1"
)
foreach ($p in $paths) {
  try {
    Add-MpPreference -ExclusionPath $p -ErrorAction Stop
    $lines += "OK path: $p"
  } catch {
    $lines += "FAIL path: $p :: $($_.Exception.Message)"
  }
}
try {
  Add-MpPreference -ExclusionProcess 'sunbird.exe' -ErrorAction Stop
  $lines += "OK process: sunbird.exe"
} catch {
  $lines += "FAIL process: $($_.Exception.Message)"
}
try {
  $lines += "--- current paths ---"
  $lines += (Get-MpPreference).ExclusionPath
  $lines += "--- current processes ---"
  $lines += (Get-MpPreference).ExclusionProcess
} catch {
  $lines += "READ FAIL: $($_.Exception.Message)"
}
$lines | Set-Content -Path $log -Encoding UTF8
