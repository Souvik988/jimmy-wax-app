# Emulator helper. Usage: ./tool/shot.ps1 name            (screenshot -> docs/qa/<name>.png)
#                        ./tool/shot.ps1 tap X Y          (device pixels, 1080x2400)
#                        ./tool/shot.ps1 swipe X1 Y1 X2 Y2
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$qa = Join-Path (Split-Path -Parent $PSScriptRoot) 'docs\qa'
switch ($args[0]) {
  'tap'   { & $adb shell input tap $args[1] $args[2] }
  'swipe' { & $adb shell input swipe $args[1] $args[2] $args[3] $args[4] 350 }
  'back'  { & $adb shell input keyevent 4 }
  default {
    & $adb shell screencap -p /sdcard/jw_shot.png
    & $adb pull /sdcard/jw_shot.png (Join-Path $qa "$($args[0]).png") 2>&1 | Out-Null
  }
}
