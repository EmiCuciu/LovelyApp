param(
  [string]$VcpkgTag = '2025.04.09',
  [string]$OutputDirectory = (Join-Path $PSScriptRoot 'out')
)

$ErrorActionPreference = 'Stop'

$work = Join-Path $env:RUNNER_TEMP 'vcpkg-sqlcipher'
git clone --depth 1 --branch $VcpkgTag https://github.com/microsoft/vcpkg.git $work
& (Join-Path $work 'bootstrap-vcpkg.bat') -disableMetrics
& (Join-Path $work 'vcpkg.exe') install 'sqlcipher:x64-windows' --clean-after-build

$bin = Join-Path $work 'installed\x64-windows\bin'
New-Item -ItemType Directory -Force $OutputDirectory | Out-Null
Get-ChildItem $bin -Filter *.dll | Copy-Item -Destination $OutputDirectory

$report = Join-Path $OutputDirectory 'BUILD-INFO.txt'
& (Join-Path $work 'vcpkg.exe') list | Out-File $report -Encoding utf8
"vcpkg tag: $VcpkgTag" | Out-File $report -Append -Encoding utf8
Get-FileHash (Join-Path $OutputDirectory '*.dll') -Algorithm SHA256 |
  ForEach-Object { "$($_.Hash)  $(Split-Path $_.Path -Leaf)" } |
  Out-File $report -Append -Encoding utf8
Get-Content $report
