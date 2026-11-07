# Runs Flutter from a path with no '&'. The real folder name breaks native
# Windows command parsing in Flutter/Gradle, especially for `flutter build`.
# Usage: ./tool/flutter.ps1 test --no-pub
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$junction = Join-Path $env:USERPROFILE 'jw_app'
if (-not (Test-Path $junction)) {
  New-Item -ItemType Junction -Path $junction -Target $root | Out-Null
}
$isNativeBuild = $args -contains 'build'
$buildDrive = if ($env:JIMMY_WAX_BUILD_DRIVE) { $env:JIMMY_WAX_BUILD_DRIVE.TrimEnd('\\') } else { 'J:' }
if ($buildDrive -notmatch '^[A-Za-z]:$') { throw 'JIMMY_WAX_BUILD_DRIVE must be a drive letter such as J:.' }
$createdBuildDrive = $false
$activeRoot = $junction
if ($isNativeBuild) {
  $mapping = (& "$env:SystemRoot\System32\subst.exe" | Where-Object { $_ -match "^$([regex]::Escape($buildDrive))\\: => " } | Select-Object -First 1)
  if ($mapping) {
    $mappedTarget = ([regex]::Match($mapping, '=>\s*(.+)$')).Groups[1].Value.Trim()
    if ($mappedTarget -ne $root) {
      throw "$buildDrive is already mapped to another location. Set JIMMY_WAX_BUILD_DRIVE to an unused drive letter, then rerun."
    }
  } else {
    & "$env:SystemRoot\System32\subst.exe" $buildDrive $root
    if ($LASTEXITCODE -ne 0) { throw "Could not create the temporary $buildDrive build path." }
    $createdBuildDrive = $true
  }
  $activeRoot = "$buildDrive\"
}
Push-Location $activeRoot
$previousBuildDir = $env:JIMMY_WAX_BUILD_DIR
try {
  $buildEntry = Get-Item -LiteralPath (Join-Path $root 'build') -ErrorAction SilentlyContinue
  if (-not $env:JIMMY_WAX_BUILD_DIR -and $buildEntry -and ($buildEntry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    $env:JIMMY_WAX_BUILD_DIR = @($buildEntry.Target)[0]
  }
  $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
  $flutterSdk = if ($env:FLUTTER_HOME) { Join-Path $env:FLUTTER_HOME 'bin\flutter.bat' } else { 'C:\Tools\flutter\bin\flutter.bat' }
  if ($flutterCommand) { & $flutterCommand @args }
  elseif (Test-Path -LiteralPath $flutterSdk) { & $flutterSdk @args }
  else { throw 'Flutter SDK not found. Set FLUTTER_HOME to your SDK directory or add flutter to PATH.' }
  exit $LASTEXITCODE
} finally {
  $env:JIMMY_WAX_BUILD_DIR = $previousBuildDir
  Pop-Location
  if ($createdBuildDrive) { & "$env:SystemRoot\System32\subst.exe" $buildDrive /D }
}
