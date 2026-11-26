$ErrorActionPreference = 'Stop'
$instanceId = 'USB\VID_0000&PID_0002\6&8094F7E&0&1'
pnputil /remove-device $instanceId | Out-File -LiteralPath "$PSScriptRoot\..\docs\qa\failed-usb-device-reset.log" -Encoding utf8
pnputil /scan-devices | Add-Content -LiteralPath "$PSScriptRoot\..\docs\qa\failed-usb-device-reset.log" -Encoding utf8
