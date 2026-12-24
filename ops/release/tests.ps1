. (Join-Path $PSScriptRoot 'lib.ps1')

$script:failures = 0

function Test-Case([string]$Name, [scriptblock]$Body) {
  try { & $Body; Write-Host "PASS $Name" }
  catch { $script:failures++; Write-Host "FAIL $Name : $($_.Exception.Message)" }
}

function Assert-Equal($Expected, $Actual) {
  $e = @($Expected) -join ','
  $a = @($Actual) -join ','
  if ($e -cne $a) { throw "expected [$e] but got [$a]" }
}

function Assert-Throws([scriptblock]$Body, [string]$Like = '*') {
  try { & $Body }
  catch {
    if ($_.Exception.Message -notlike $Like) { throw "expected an error like '$Like' but got: $($_.Exception.Message)" }
    return
  }
  throw 'expected an error'
}

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$work = Join-Path ([IO.Path]::GetTempPath()) "lovely-release-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $work
$pubspec = Join-Path $work 'pubspec.yaml'
$changelog = Join-Path $work 'CHANGELOG.md'
Set-Content -LiteralPath $pubspec -Value 'name: app', 'version: 1.2.3+4'
Set-Content -LiteralPath $changelog -Encoding UTF8 -Value '# Changelog', '', '## 1.2.3', '', '- New.', '', '## 1.2.2', '', '- Old.', '## 1.0.0'
$digest = 'ab' * 32

try {
  Test-Case 'reads a final version from the tag' {
    $release = Get-ReleaseVersion 'v1.2.3' $pubspec
    Assert-Equal @('1.2.3', '1.2.3', $false, 10203999) @($release.Version, $release.Base, $release.IsPrerelease, $release.VersionCode)
  }

  Test-Case 'marks a suffixed tag as a prerelease' {
    $release = Get-ReleaseVersion 'v1.2.3-rc.1' $pubspec
    Assert-Equal @('1.2.3-rc.1', '1.2.3', $true, 10203001) @($release.Version, $release.Base, $release.IsPrerelease, $release.VersionCode)
  }

  Test-Case 'refuses malformed tags' {
    foreach ($tag in '1.2.3', 'v1.2', 'v1.2.3-', 'v1.2.3+4', 'v1.2.3 x', 'V1.2.3', 'v1.2.3-beta', 'v1.2.3-rc.0', 'v1.2.3-rc.01', 'v1.100.0') {
      Assert-Throws { Get-ReleaseVersion $tag $pubspec } '*is not vMAJOR*'
    }
  }

  Test-Case 'orders version codes like the versions' {
    $codes = foreach ($tag in 'v1.2.3-rc.1', 'v1.2.3-rc.998', 'v1.2.3', 'v1.2.4', 'v1.3.0', 'v2.0.0') {
      $file = Join-Path $work 'ordered.yaml'
      Set-Content -LiteralPath $file -Value "version: $($tag.Substring(1) -replace '-.*')+1"
      (Get-ReleaseVersion $tag $file).VersionCode
    }
    Assert-Equal @($codes | Sort-Object -Unique) @($codes)
  }

  Test-Case 'refuses version codes out of range' {
    $file = Join-Path $work 'large.yaml'
    Set-Content -LiteralPath $file -Value 'version: 210.0.0+1'
    Assert-Throws { Get-ReleaseVersion 'v210.0.0' $file } '*out of range*'
    Assert-Throws { Get-ReleaseVersion 'v1.2.3-rc.999' $pubspec } '*out of range*'
  }

  Test-Case 'accepts only commits on the branch' {
    $repository = Join-Path $work 'repository'
    git init --quiet --initial-branch=main $repository
    $commit = 'git', '-C', $repository, '-c', 'user.name=test', '-c', 'user.email=test@example.invalid', '-c', 'commit.gpgsign=false'
    & $commit[0] $commit[1..8] commit --quiet --allow-empty -m first
    git -C $repository checkout --quiet -b side
    & $commit[0] $commit[1..8] commit --quiet --allow-empty -m second
    Assert-OnBranch 'main' 'main' $repository
    Assert-Throws { Assert-OnBranch 'side' 'main' $repository } '*not on main*'
  }

  Test-Case 'refuses a tag that moved or disappeared' {
    Assert-TagUnchanged 'abc' 'abc'
    Assert-Throws { Assert-TagUnchanged 'abd' 'abc' } '*no longer points*'
    Assert-Throws { Assert-TagUnchanged '' 'abc' } '*no longer points*'
    Assert-Throws { Assert-TagUnchanged '' '' } '*no longer points*'
  }

  Test-Case 'requires a reviewer on the production environment' {
    Assert-RequiredReviewers '{"protection_rules":[{"type":"branch_policy"},{"type":"required_reviewers","reviewers":[{"type":"User"}]}]}'
    foreach ($json in '{"protection_rules":[]}', '{"protection_rules":[{"type":"wait_timer"}]}', '{"protection_rules":[{"type":"required_reviewers","reviewers":[]}]}') {
      Assert-Throws { Assert-RequiredReviewers $json } '*no required reviewers*'
    }
  }

  function New-Jwt([string]$Role) {
    $payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("{`"role`":`"$Role`"}")).TrimEnd('=')
    "header.$payload.signature"
  }

  Test-Case 'accepts a publishable key or an anon JWT over HTTPS' {
    Assert-ProductionConfig 'https://ref.supabase.co' 'sb_publishable_abc'
    Assert-ProductionConfig 'https://ref.supabase.co' (New-Jwt 'anon')
  }

  Test-Case 'refuses other urls and keys without echoing them' {
    foreach ($url in '', 'http://ref.supabase.co', 'ref.supabase.co', 'https://<ref>.supabase.co') {
      Assert-Throws { Assert-ProductionConfig $url 'sb_publishable_abc' } 'SUPABASE_PROD_URL is not an HTTPS URL.'
    }
    foreach ($key in '', 'anon', 'sb_secret_abc', 'sb_publishable_', 'a.b.c', (New-Jwt 'service_role'), (New-Jwt 'authenticated')) {
      Assert-Throws { Assert-ProductionConfig 'https://ref.supabase.co' $key } 'SUPABASE_PROD_ANON_KEY is not a publishable key or an anon JWT.'
    }
  }

  Test-Case 'refuses a tag that differs from pubspec' {
    Assert-Throws { Get-ReleaseVersion 'v1.2.4' $pubspec } '*does not match*'
  }

  Test-Case 'takes only the section of the version' {
    Assert-Equal '- New.' (Get-ReleaseNotes '1.2.3' $changelog)
  }

  Test-Case 'refuses a missing or empty section' {
    Assert-Throws { Get-ReleaseNotes '9.9.9' $changelog } '*no notes*'
    Assert-Throws { Get-ReleaseNotes '1.0.0' $changelog } '*no notes*'
  }

  Test-Case 'the repository changelog covers the pubspec version' {
    $app = Join-Path $root 'app\pubspec.yaml'
    $base = (Select-String -LiteralPath $app -Pattern '^version:\s*(\d+\.\d+\.\d+)').Matches[0].Groups[1].Value
    $null = Get-ReleaseNotes (Get-ReleaseVersion "v$base" $app).Base (Join-Path $root 'CHANGELOG.md')
  }

  Test-Case 'accepts the expected signer in any notation' {
    $colons = ($digest.ToUpperInvariant() -split '(..)' -ne '') -join ':'
    Assert-ApkSigner @("Signer #1 certificate SHA-256 digest: $digest") $colons
  }

  Test-Case 'refuses unsigned, foreign or multiple signers' {
    $line = "Signer #1 certificate SHA-256 digest: $digest"
    Assert-Throws { Assert-ApkSigner @() $digest } '*does not match*'
    Assert-Throws { Assert-ApkSigner @($line) ('cd' * 32) } '*does not match*'
    Assert-Throws { Assert-ApkSigner @($line, $line) $digest } '*does not match*'
    Assert-Throws { Assert-ApkSigner @($line) '' } '*not a SHA-256*'
  }

  Test-Case 'writes the assets with their checksums' {
    $apk = Join-Path $work 'app-release.apk'
    $installer = Join-Path $work 'Setup.exe'
    Set-Content -LiteralPath $apk -Value 'apk'
    Set-Content -LiteralPath $installer -Value 'exe'
    $out = Join-Path $work 'out'
    New-ReleaseAssets $apk $installer 'App-1.2.3.apk' $out
    Assert-Equal @('App-1.2.3.apk', 'Setup.exe', 'SHA256SUMS.txt') @((Get-ChildItem $out).Name | Sort-Object)
    $expected = foreach ($pair in @(@($apk, 'App-1.2.3.apk'), @($installer, 'Setup.exe'))) {
      "$((Get-FileHash $pair[0] -Algorithm SHA256).Hash.ToLowerInvariant())  $($pair[1])"
    }
    Assert-Equal (($expected -join "`n") + "`n") ([IO.File]::ReadAllText((Join-Path $out 'SHA256SUMS.txt')))
  }
}
finally { Remove-Item -LiteralPath $work -Recurse -Force }

if ($script:failures) { Write-Host "$script:failures test(s) failed"; exit 1 }
Write-Host 'All tests passed'
exit 0
