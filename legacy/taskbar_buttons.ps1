Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$root = [System.Windows.Automation.AutomationElement]::RootElement
$cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ClassNameProperty, 'Shell_TrayWnd')
$tb = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
if (-not $tb) { Write-Output 'taskbar not found'; exit }
$all = $tb.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
$rows = @()
foreach ($e in $all) {
  $c = $e.Current
  if ($c.ControlType.ProgrammaticName -eq 'ControlType.Button' -and $c.Name) {
    $rows += [pscustomobject]@{ Name = $c.Name; AutoId = $c.AutomationId; X = [int]$c.BoundingRectangle.X; W = [int]$c.BoundingRectangle.Width }
  }
}
$rows | Sort-Object X | Format-Table -AutoSize | Out-String -Width 200
