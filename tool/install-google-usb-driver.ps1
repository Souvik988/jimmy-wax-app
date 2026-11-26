$ErrorActionPreference = 'Stop'
$driverInf = 'C:\Users\MSI\Downloads\google-usb-driver-20261010\usb_driver\android_winusb.inf'
if (-not (Test-Path -LiteralPath $driverInf)) {
  throw "Official Google Android USB driver INF was not found: $driverInf"
}

pnputil /add-driver $driverInf /install | Out-File -LiteralPath "$PSScriptRoot\..\docs\qa\google-usb-driver-install.log" -Encoding utf8
