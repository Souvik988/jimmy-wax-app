$ErrorActionPreference = 'Continue'
$logPath = 'C:\Users\MSI\OneDrive\Desktop\jimmy&wax_app\docs\qa\usb-hub-reset.log'
"USB hub reset started: $(Get-Date -Format o)" | Set-Content -LiteralPath $logPath -Encoding UTF8
$hubIds = @(
  'USB\ROOT_HUB30\5&1ADD54F3&0&0',
  'USB\ROOT_HUB30\5&2442D49&0&0'
)
foreach ($hubId in $hubIds) {
  "Restarting $hubId" | Add-Content -LiteralPath $logPath
  pnputil /restart-device $hubId 2>&1 | Add-Content -LiteralPath $logPath
}
Start-Sleep -Seconds 3
pnputil /scan-devices 2>&1 | Add-Content -LiteralPath $logPath
Get-PnpDevice -PresentOnly | Where-Object {
  $_.Class -in @('WPD', 'AndroidUsbDeviceClass') -or
  $_.FriendlyName -match 'vivo|iQOO|Android|ADB|MTP' -or
  $_.Status -ne 'OK'
} | Select-Object Status, Class, FriendlyName, InstanceId | Format-List | Add-Content -LiteralPath $logPath
"USB hub reset completed: $(Get-Date -Format o)" | Add-Content -LiteralPath $logPath
