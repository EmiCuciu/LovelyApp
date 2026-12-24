Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

function Get-ReleaseVersion([string]$Tag, [string]$PubspecPath) {
  if ($Tag -cnotmatch '^v(((\d{1,3})\.(\d{1,2})\.(\d{1,2}))(-rc\.([1-9]\d{0,2}))?)$') {
    throw "Tag '$Tag' is not vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH-rc.N."
  }
  $version = $Matches[1]
  $base = $Matches[2]
  $major = [int]$Matches[3]
  $minor = [int]$Matches[4]
  $patch = [int]$Matches[5]
  $candidate = if ($Matches.ContainsKey(7)) { [int]$Matches[7] } else { 999 }
  if ($major -gt 209 -or ($version -ne $base -and $candidate -gt 998)) {
    throw "Tag '$Tag' is out of range for an Android version code."
  }
  $declared = Select-String -LiteralPath $PubspecPath -Pattern '^version:\s*(\d+\.\d+\.\d+)'
  if (-not $declared -or $declared.Matches[0].Groups[1].Value -ne $base) {
    throw "Tag '$Tag' does not match the version in pubspec.yaml."
  }
  $versionCode = $major * 10000000 + $minor * 100000 + $patch * 1000 + $candidate
  [pscustomobject]@{ Version = $version; Base = $base; IsPrerelease = $version -ne $base; VersionCode = $versionCode }
}

function Assert-OnBranch([string]$Commit, [string]$Branch, [string]$Repository = '.') {
  git -C $Repository merge-base --is-ancestor $Commit $Branch
  if ($LASTEXITCODE -ne 0) { throw "The tagged commit is not on $Branch." }
}

function Assert-TagUnchanged([string]$Resolved, [string]$Built) {
  if (-not $Built -or $Resolved -cne $Built) { throw 'The tag no longer points to the commit that was built.' }
}

function Assert-RequiredReviewers([string]$EnvironmentJson) {
  $rules = @((ConvertFrom-Json $EnvironmentJson).protection_rules |
      Where-Object { $_.type -eq 'required_reviewers' -and @($_.reviewers).Count -gt 0 })
  if (-not $rules) { throw 'The production environment has no required reviewers (docs/OWNER_SETUP.md section 8.2).' }
}

function Test-AnonJwt([string]$Key) {
  $parts = $Key.Split('.')
  if ($parts.Count -ne 3) { return $false }
  try {
    $payload = $parts[1].Replace('-', '+').Replace('_', '/')
    $payload += '=' * ((4 - $payload.Length % 4) % 4)
    (ConvertFrom-Json ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)))).role -ceq 'anon'
  }
  catch { $false }
}

function Assert-ProductionConfig([string]$Url, [string]$Key) {
  $uri = $null
  if ($Url -match '[<>]' -or -not [uri]::TryCreate($Url.Trim(), [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -ne 'https' -or -not $uri.Host) {
    throw 'SUPABASE_PROD_URL is not an HTTPS URL.'
  }
  $trimmed = $Key.Trim()
  if ($trimmed -cnotmatch '^sb_publishable_[^<>\s]+$' -and -not (Test-AnonJwt $trimmed)) {
    throw 'SUPABASE_PROD_ANON_KEY is not a publishable key or an anon JWT.'
  }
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
