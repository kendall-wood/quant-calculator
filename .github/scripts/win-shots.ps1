$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, UIAutomationClient, UIAutomationTypes
New-Item -ItemType Directory -Force shots | Out-Null
$i = 0
function Shot($name) {
  $script:i++
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $bmp.Save("shots/{0:d2}-$name.png" -f $script:i)
  Write-Host "shot $name"
}
function Click($label) {
  $root = [System.Windows.Automation.AutomationElement]::RootElement
  $cond = New-Object System.Windows.Automation.PropertyCondition ([System.Windows.Automation.AutomationElement]::NameProperty), $label
  $el = $null
  foreach ($w in $root.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition)) {
    if ($w.Current.Name -match 'Explorer|Program Manager|Taskbar') { continue }
    $el = $w.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
    if ($el) { break }
  }
  if ($el) {
    try { $el.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke(); Write-Host "clicked $label"; return $true }
    catch { try { $el.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern).Select(); return $true } catch {} }
  }
  Write-Host "no $label"; return $false
}
$dl = "$env:USERPROFILE\Downloads\Quant-Calculator-Windows.exe"
New-Item -ItemType Directory -Force (Split-Path $dl) | Out-Null
Invoke-WebRequest https://github.com/kendall-wood/quant-calculator/releases/latest/download/Quant-Calculator-Windows.exe -OutFile $dl
# mark as downloaded from the internet, like a browser does
Set-Content -Path $dl -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3`r`nHostUrl=https://github.com/"
# show it in Explorer
Start-Process explorer.exe "/select,`"$dl`""
Start-Sleep 4; Shot 'explorer'
# open it the way a person would (ShellExecute)
# open it the way a double-click does, without waiting on it
Start-Process cmd.exe -ArgumentList '/c','start','""',"`"$dl`"" -WindowStyle Hidden
Start-Sleep 6; Shot 'after-open'
Get-Process | Where-Object { $_.MainWindowTitle } | ForEach-Object { Write-Host "window: $($_.ProcessName) - $($_.MainWindowTitle)" }
if (Click 'More info') { Start-Sleep 2; Shot 'smartscreen-more'; Click 'Run anyway' | Out-Null; Start-Sleep 5; Shot 'after-run-anyway' }
foreach ($label in 'Next >','Install','Next >','Install') { if (Click $label) { Start-Sleep 6; Shot ("installer-" + $label.Replace(' >','').Replace(' ','')) } }
Start-Sleep 4; Shot 'finish'
Click 'Finish' | Out-Null
Start-Sleep 6; Shot 'app-running'
