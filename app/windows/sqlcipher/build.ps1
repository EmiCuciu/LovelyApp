param(
  [string]$OutputDirectory = (Join-Path $PSScriptRoot 'out')
)

$ErrorActionPreference = 'Stop'

$work = $env:VCPKG_INSTALLATION_ROOT
$vcpkg = Join-Path $work 'vcpkg.exe'
& $vcpkg install 'sqlcipher:x64-windows' --clean-after-build
if ($LASTEXITCODE -ne 0) { throw "vcpkg install failed with exit code $LASTEXITCODE" }

$bin = Join-Path $work 'installed\x64-windows\bin'
New-Item -ItemType Directory -Force $OutputDirectory | Out-Null
Get-ChildItem $bin -Filter *.dll | Copy-Item -Destination $OutputDirectory

$report = Join-Path $OutputDirectory 'BUILD-INFO.txt'
& $vcpkg list | Out-File $report -Encoding utf8
"vcpkg commit: $(git -C $work rev-parse HEAD)" | Out-File $report -Append -Encoding utf8
Get-FileHash (Join-Path $OutputDirectory '*.dll') -Algorithm SHA256 |
  ForEach-Object { "$($_.Hash)  $(Split-Path $_.Path -Leaf)" } |
  Out-File $report -Append -Encoding utf8
Get-Content $report
