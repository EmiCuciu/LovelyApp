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
    Assert-Equal @('1.2.3', '1.2.3', $false) @($release.Version, $release.Base, $release.IsPrerelease)
  }

  Test-Case 'marks a suffixed tag as a prerelease' {
    $release = Get-ReleaseVersion 'v1.2.3-rc.1' $pubspec
    Assert-Equal @('1.2.3-rc.1', '1.2.3', $true) @($release.Version, $release.Base, $release.IsPrerelease)
  }

  Test-Case 'refuses malformed tags' {
    foreach ($tag in '1.2.3', 'v1.2', 'v1.2.3-', 'v1.2.3+4', 'v1.2.3 x', 'V1.2.3') {
      Assert-Throws { Get-ReleaseVersion $tag $pubspec } '*is not vMAJOR*'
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
