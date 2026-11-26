# Native builds (Gradle/Xcode hooks) cannot run from a path containing '&'.
# This mirrors the project to a clean path (C:\jw_build), excluding build output and
# the 36 MB master originals, then runs flutter there.
# Usage: ./tool/build_mirror.ps1 build apk --debug --dart-define=ENABLE_PREVIEW_CATALOG=true
$ErrorActionPreference = 'Stop'
$src = Split-Path -Parent $PSScriptRoot
$dst = 'C:\jw_build'
# /MIR can remove stale mirror files; verify its fixed absolute target first.
if ([IO.Path]::GetFullPath($dst) -ne 'C:\jw_build' -or
    [IO.Path]::GetFullPath($src) -eq [IO.Path]::GetFullPath($dst)) {
    throw 'Unsafe build mirror target'
}
robocopy $src $dst /MIR /XD build .dart_tool .idea .gradle master docs master_ui_pack design web /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
Push-Location $dst
try { & flutter @args; exit $LASTEXITCODE } finally { Pop-Location }
