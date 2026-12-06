$s = Get-ChildItem 'C:\Users\woran\AppData\Local\DiscordPhoenix\app' -Recurse -Force | Measure-Object Length -Sum
Write-Output ("app files={0} MB={1}" -f $s.Count, [math]::Round($s.Sum/1MB))
$d = Get-PSDrive C
Write-Output ("C: used={0}GB free={1}GB" -f [math]::Round($d.Used/1GB), [math]::Round($d.Free/1GB))
Write-Output "=== Roaming\DiscordPhoenix ==="
Get-ChildItem 'C:\Users\woran\AppData\Roaming\DiscordPhoenix' -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum | ForEach-Object { Write-Output ("files={0} MB={1}" -f $_.Count, [math]::Round($_.Sum/1MB)) }
Get-ChildItem 'C:\Users\woran\AppData\Roaming\DiscordPhoenix' -Force -ErrorAction SilentlyContinue | Select-Object Name,Length | Format-Table -AutoSize | Out-String
Write-Output "=== data dir sizes ==="
foreach ($p in @('accounts','store','cache','modules','sunbird','logs','clips','voice-data')) {
  $m = Get-ChildItem "C:\Users\woran\AppData\Local\DiscordPhoenix\$p" -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum
  Write-Output ("{0}: files={1} MB={2}" -f $p, $m.Count, [math]::Round($m.Sum/1MB))
}
