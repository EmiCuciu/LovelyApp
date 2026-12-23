param(
  [string]$Triplet = 'x64-windows-static-md'
)

$ErrorActionPreference = 'Stop'

$vcpkg = Join-Path $env:VCPKG_INSTALLATION_ROOT 'vcpkg.exe'
& $vcpkg install "openssl:$Triplet"
if ($LASTEXITCODE -ne 0) { throw "vcpkg install failed with exit code $LASTEXITCODE" }
& $vcpkg list openssl

$root = Join-Path $env:VCPKG_INSTALLATION_ROOT "installed\$Triplet"
if ($env:GITHUB_ENV) {
  "OPENSSL_ROOT_DIR=$root" | Out-File -FilePath $env:GITHUB_ENV -Append -Encoding utf8NoBOM
} else {
  Write-Host "Not running in GitHub Actions. Set OPENSSL_ROOT_DIR yourself before building:"
  Write-Host "  `$env:OPENSSL_ROOT_DIR = '$root'"
}
