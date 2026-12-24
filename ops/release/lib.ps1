Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

function Get-ReleaseVersion([string]$Tag, [string]$PubspecPath) {
  if ($Tag -cnotmatch '^v((\d+\.\d+\.\d+)(-[0-9A-Za-z]+(\.[0-9A-Za-z]+)*)?)$') {
    throw "Tag '$Tag' is not vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH-suffix."
  }
  $version = $Matches[1]
  $base = $Matches[2]
  $declared = Select-String -LiteralPath $PubspecPath -Pattern '^version:\s*(\d+\.\d+\.\d+)'
  if (-not $declared -or $declared.Matches[0].Groups[1].Value -ne $base) {
    throw "Tag '$Tag' does not match the version in pubspec.yaml."
  }
  [pscustomobject]@{ Version = $version; Base = $base; IsPrerelease = $version -ne $base }
}

function Get-ReleaseNotes([string]$Version, [string]$ChangelogPath) {
  $inside = $false
  $notes = foreach ($line in Get-Content -LiteralPath $ChangelogPath -Encoding UTF8) {
    if ($line -match '^## ') { $inside = $line.Substring(3).Trim() -eq $Version }
    elseif ($inside) { $line }
  }
  $text = (@($notes) -join "`n").Trim()
  if (-not $text) { throw "CHANGELOG.md has no notes under '## $Version'." }
  $text
}

function Assert-ApkSigner([string[]]$CertificateOutput, [string]$ExpectedSha256) {
  $expected = ($ExpectedSha256 -replace '[:\s]').ToLowerInvariant()
  if ($expected -notmatch '^[0-9a-f]{64}$') { throw 'The expected signer is not a SHA-256 fingerprint.' }
  $actual = @($CertificateOutput | Select-String 'certificate SHA-256 digest: ([0-9a-f]{64})' | ForEach-Object { $_.Matches[0].Groups[1].Value })
  if ($actual.Count -ne 1 -or $actual[0] -ne $expected) {
    throw 'The APK signer does not match the ANDROID_SIGNER_SHA256 repository variable.'
  }
}

function New-ReleaseAssets([string]$ApkPath, [string]$InstallerPath, [string]$ApkName, [string]$Destination) {
  $null = New-Item -ItemType Directory -Path $Destination -Force
  Copy-Item -LiteralPath $ApkPath -Destination (Join-Path $Destination $ApkName)
  Copy-Item -LiteralPath $InstallerPath -Destination $Destination
  $lines = foreach ($name in $ApkName, (Split-Path $InstallerPath -Leaf)) {
    "$((Get-FileHash -LiteralPath (Join-Path $Destination $name) -Algorithm SHA256).Hash.ToLowerInvariant())  $name"
  }
  [IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $Destination).Path 'SHA256SUMS.txt'), (($lines -join "`n") + "`n"))
}
