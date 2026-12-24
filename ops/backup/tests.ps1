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

function Assert-Throws([scriptblock]$Body) {
  try { & $Body } catch { return }
  throw 'expected an error'
}

function New-Name([datetime]$Taken) { "lovely-backup-$($Taken.ToString('yyyyMMdd-HHmmss'))Z.zip.age" }

function New-Config {
  $source = 'a' * 20
  $test = 'b' * 20
  [pscustomobject]@{
    source = [pscustomobject]@{
      projectRef = $source
      apiUrl     = "https://$source.supabase.co"
      dbUrl      = "postgresql://postgres.${source}:secret@aws-0-eu-west-1.pooler.supabase.com:5432/postgres"
    }
    test   = [pscustomobject]@{
      projectRef = $test
      apiUrl     = "https://$test.supabase.co"
      dbUrl      = "postgresql://postgres:secret@db.$test.supabase.co:5432/postgres"
    }
  }
}

function Assert-Refused([scriptblock]$Change) {
  $config = New-Config
  & $Change $config
  Assert-Throws { Assert-RestoreTarget $config }
}

Test-Case 'keeps 8 weekly and 12 monthly backups over two years' {
  $start = [datetime]'2025-01-05 03:00:00'
  $names = 0..103 | ForEach-Object { New-Name $start.AddDays(7 * $_) }
  $expired = @(Get-ExpiredBackups $names 8 12)
  $kept = @($names | Where-Object { $expired -notcontains $_ })
  Assert-Equal ($names[96..103]) ($kept | Select-Object -Last 8)
  Assert-Equal 12 @($kept | ForEach-Object { $_.Substring(14, 6) } | Sort-Object -Unique).Count
  Assert-Equal 18 $kept.Count
}

Test-Case 'keeps only the newest backup of a week' {
  $monday = New-Name ([datetime]'2026-12-07 01:00:00')
  $sunday = New-Name ([datetime]'2026-12-13 23:00:00')
  Assert-Equal $monday (Get-ExpiredBackups @($sunday, $monday) 8 0)
}

Test-Case 'treats a week spanning new year as one week' {
  $old = New-Name ([datetime]'2026-12-29 01:00:00')
  $new = New-Name ([datetime]'2027-01-02 01:00:00')
  Assert-Equal $old (Get-ExpiredBackups @($old, $new) 8 0)
}

Test-Case 'keeps everything while under the limits' {
  $names = 0..3 | ForEach-Object { New-Name ([datetime]'2026-11-01').AddDays(7 * $_) }
  Assert-Equal @() @(Get-ExpiredBackups $names 8 12)
}

Test-Case 'never expires files it did not create' {
  $foreign = 'holiday.jpg', 'lovely-backup-20200101-000000Z.zip.age.partial', 'backup.log'
  Assert-Equal @() @(Get-ExpiredBackups ($foreign + (New-Name (Get-Date))) 1 0)
}

Test-Case 'rejects retention that would delete everything' {
  Assert-Throws { Get-ExpiredBackups @() 0 12 }
  Assert-Throws { Get-ExpiredBackups @() 8 -1 }
}

Test-Case 'accepts the configured TEST project' { Assert-RestoreTarget (New-Config) }

Test-Case 'refuses the source database as target' { Assert-Refused { param($c) $c.test.dbUrl = $c.source.dbUrl } }
Test-Case 'refuses the source API as target' { Assert-Refused { param($c) $c.test.apiUrl = $c.source.apiUrl } }
Test-Case 'refuses TEST configured as the source project' { Assert-Refused { param($c) $c.test = $c.source } }
Test-Case 'refuses a source block that does not match its ref' { Assert-Refused { param($c) $c.source.projectRef = 'c' * 20 } }
Test-Case 'refuses a missing project ref' { Assert-Refused { param($c) $c.test.projectRef = '' } }
Test-Case 'refuses a lookalike API host' { Assert-Refused { param($c) $c.test.apiUrl = "https://$($c.test.projectRef).supabase.co.evil.example" } }
Test-Case 'refuses a plain http API' { Assert-Refused { param($c) $c.test.apiUrl = "http://$($c.test.projectRef).supabase.co" } }
Test-Case 'refuses a lookalike database host' { Assert-Refused { param($c) $c.test.dbUrl = "postgresql://postgres:x@db.$($c.test.projectRef).supabase.co.evil.example/postgres" } }
Test-Case 'refuses libpq host overrides in the URL' { Assert-Refused { param($c) $c.test.dbUrl += "?host=db.$($c.source.projectRef).supabase.co" } }
Test-Case 'refuses another database name' { Assert-Refused { param($c) $c.test.dbUrl += '2' } }
Test-Case 'refuses a local database' { Assert-Refused { param($c) $c.test.dbUrl = 'postgresql://postgres:postgres@127.0.0.1:54322/postgres' } }

Test-Case 'decodes an escaped password' {
  Assert-Equal 'p@ss#1' (Get-DbTarget 'postgresql://postgres:p%40ss%231@h.example:6543/postgres').Password
}

Test-Case 'ignores inherited libpq variables and restores them' {
  $env:PGHOSTADDR = '10.0.0.1'
  try {
    $inside = Invoke-WithDatabase 'postgresql://u:p@h.example/postgres' { "$env:PGHOST|$env:PGHOSTADDR" }
    Assert-Equal 'h.example|' $inside
    Assert-Equal '10.0.0.1' $env:PGHOSTADDR
  }
  finally { Remove-Item Env:PGHOSTADDR }
}

Test-Case 'removes the plaintext workspace when a step fails' {
  $seen = @{}
  Assert-Throws { Invoke-WithWorkspace { param($w) $seen.Path = $w; Set-Content (Join-Path $w 'dump.sql') 'x'; throw 'boom' } }
  Assert-Equal $false (Test-Path $seen.Path)
}

Test-Case 'refuses to encrypt with a private key' {
  Assert-Throws { New-Backup ([pscustomobject]@{ ageRecipient = 'AGE-SECRET-KEY-1ABC' }) }
}

if ($script:failures) { Write-Host "$script:failures test(s) failed"; exit 1 }
Write-Host 'All tests passed'
