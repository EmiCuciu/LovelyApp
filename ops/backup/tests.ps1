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

function New-Name([datetime]$Taken) { "lovely-backup-$($Taken.ToString('yyyyMMdd-HHmmss'))Z.zip.age" }

function New-Config {
  $source = 'a' * 20
  $test = 'b' * 20
  [pscustomobject]@{
    source = [pscustomobject]@{
      projectRef = $source
      serviceKey = 'key'
      apiUrl     = "https://$source.supabase.co"
      dbUrl      = "postgresql://postgres.${source}:secret@aws-0-eu-west-1.pooler.supabase.com:5432/postgres"
    }
    test   = [pscustomobject]@{
      projectRef = $test
      serviceKey = 'key'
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

Test-Case 'accepts the configured TEST project' { Assert-Equal ('b' * 20) (Assert-RestoreTarget (New-Config)).projectRef }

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
    $inside = Invoke-WithDatabase 'postgresql://u:p@127.0.0.1/postgres' '' { "$env:PGHOST|$env:PGHOSTADDR" }
    Assert-Equal '127.0.0.1|' $inside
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

function Get-ArgumentAfter($List, [string]$Flag) { $List[[array]::IndexOf($List, $Flag) + 1] }

function Fake-PgDump {
  Set-Content -LiteralPath (Get-ArgumentAfter $args '--file') -Value 'dump'
  $global:LASTEXITCODE = $global:dumpExit
}

function Fake-Psql {
  $global:psqlCalls++
  $global:sslMode = "$env:PGSSLMODE|$env:PGSSLROOTCERT"
  if ($args -contains '-t') { $global:inventory | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Get-ArgumentAfter $args '-o') -Encoding UTF8 }
}

function Fake-Age {
  Copy-Item -LiteralPath $args[-1] -Destination (Get-ArgumentAfter $args '-o')
}

function Invoke-WebRequest {
  param($Uri, $Headers, $Method, $ContentType, $InFile, $OutFile, [switch]$UseBasicParsing)
  if ($OutFile) { [IO.File]::WriteAllBytes($OutFile, [byte[]](1, 2, 3)) }
  else { $global:uploads += $Uri }
}

function Read-Host { $global:typed }

function New-Inventory([int]$Users = 2, [int]$Files = 2) {
  @{
    bucketExists = $true
    users        = $Users
    objects      = @(1..$Files | Where-Object { $Files } | ForEach-Object { @{ name = "c/e/$_.png"; ownerId = 'u'; contentType = 'image/png'; size = 3 } })
    missing      = @()
  }
}

function Use-Sandbox([scriptblock]$Body) {
  $root = Join-Path ([IO.Path]::GetTempPath()) "lovely-test-$([guid]::NewGuid().ToString('N'))"
  $out = Join-Path $root 'out'
  $copy = Join-Path $root 'copy'
  $null = New-Item -ItemType Directory -Path $out, $copy
  $certificate = Join-Path $root 'ca.crt'
  Set-Content -LiteralPath $certificate -Value 'ca'
  $config = New-Config
  $extra = @{
    outputDirectory = $out; copyDirectory = $copy; ageRecipient = 'age1test'; bucket = 'memories'
    maxCountDropPercent = 20; caCertificate = $certificate
    retention = [pscustomobject]@{ weekly = 1; monthly = 0 }
    tools = [pscustomobject]@{ pgDump = 'Fake-PgDump'; psql = 'Fake-Psql'; age = 'Fake-Age' }
  }
  $extra.GetEnumerator() | ForEach-Object { $config | Add-Member -NotePropertyName $_.Key -NotePropertyValue $_.Value }
  $global:inventory = New-Inventory
  $global:dumpExit = 0
  $global:psqlCalls = 0
  $global:uploads = @()
  try { & $Body $config $root }
  finally { Remove-Item -LiteralPath $root -Recurse -Force }
}

$oldName = New-Name ([datetime]'2020-01-01')

function Add-History($Config) {
  foreach ($directory in $Config.outputDirectory, $Config.copyDirectory) { Set-Content (Join-Path $directory $oldName) 'old' }
  Set-Content (Join-Path $Config.outputDirectory 'last-backup.json') '{"users":2,"files":10}'
  $global:inventory = New-Inventory -Files 10
}

function Test-History($Config) {
  (Test-Path (Join-Path $Config.outputDirectory $oldName)), (Test-Path (Join-Path $Config.copyDirectory $oldName))
}

Test-Case 'a good backup is copied, verified and then applies retention' {
  Use-Sandbox {
    param($c)
    Add-History $c
    $file = New-Backup $c
    Assert-Equal $true (Test-Path (Join-Path $c.copyDirectory (Split-Path $file -Leaf)))
    Assert-Equal @($false, $false) (Test-History $c)
    Assert-Equal @() @(Get-ChildItem $c.outputDirectory, $c.copyDirectory -Filter '*.partial')
    Assert-Equal "verify-full|$($c.caCertificate)" $global:sslMode
  }
}

Test-Case 'without a baseline nothing is expired' {
  Use-Sandbox {
    param($c)
    Set-Content (Join-Path $c.outputDirectory $oldName) 'old'
    $null = New-Backup $c
    Assert-Equal $true (Test-Path (Join-Path $c.outputDirectory $oldName))
    Assert-Equal 2 (Get-Baseline $c.outputDirectory).files
  }
}

$breakages = @{
  'a missing bucket'       = @{ Error = '*does not exist*'; Apply = { $global:inventory.bucketExists = $false } }
  'a missing media object' = @{ Error = '*are not in bucket*'; Apply = { $global:inventory.missing = @('c/e/gone.png') } }
  'a size mismatch'        = @{ Error = '*size does not match*'; Apply = { $global:inventory.objects[0].size = 99 } }
  'a collapsed file count' = @{ Error = '*file count fell*'; Apply = { $global:inventory = New-Inventory -Files 7 } }
  'an emptied bucket'      = @{ Error = '*file count fell*'; Apply = { $global:inventory = New-Inventory -Files 0 } }
  'a collapsed user count' = @{ Error = '*user count fell*'; Apply = { $global:inventory = New-Inventory -Users 1 -Files 10 } }
  'a failing pg_dump'      = @{ Error = '*failed with exit code 1'; Apply = { $global:dumpExit = 1 } }
}
foreach ($case in $breakages.GetEnumerator()) {
  Test-Case "fails and deletes nothing on $($case.Key)" {
    Use-Sandbox {
      param($c)
      Add-History $c
      & $case.Value.Apply
      Assert-Throws { New-Backup $c } $case.Value.Error
      Assert-Equal @($true, $true) (Test-History $c)
      Assert-Equal 10 (Get-Baseline $c.outputDirectory).files
      Assert-Equal 1 @(Get-ChildItem $c.outputDirectory -Filter '*.age').Count
    }
  }
}

Test-Case 'fails and deletes nothing when copyDirectory is unavailable' {
  Use-Sandbox {
    param($c)
    Add-History $c
    Remove-Item -LiteralPath $c.copyDirectory -Recurse
    Assert-Throws { New-Backup $c } '*copyDirectory is not available*'
    Assert-Equal $true (Test-Path (Join-Path $c.outputDirectory $oldName))
  }
}

Test-Case 'Remove-ExpiredBackups deletes only expired backups' {
  Use-Sandbox {
    param($c)
    $new = New-Name ([datetime]'2026-01-01')
    foreach ($name in $oldName, $new, 'notes.txt') { Set-Content (Join-Path $c.outputDirectory $name) 'x' }
    Remove-ExpiredBackups $c.outputDirectory $c.retention
    Assert-Equal @($new, 'notes.txt') @(Get-ChildItem $c.outputDirectory | ForEach-Object Name | Sort-Object)
  }
}

Test-Case 'Restore-Backup loads the database and uploads every file' {
  Use-Sandbox {
    param($c, $root)
    $file = New-Backup $c
    $global:psqlCalls = 0
    $null = Restore-Backup $c $c.test $file (Join-Path $root 'ca.crt')
    Assert-Equal 2 $global:psqlCalls
    Assert-Equal 2 $global:uploads.Count
    Assert-Equal $true $global:uploads[0].StartsWith($c.test.apiUrl)
  }
}

function Invoke-RestoreScript($Config, $Root, [string]$File, [string]$Typed, [switch]$RecoverProduction) {
  $configPath = Join-Path $Root 'config.json'
  $Config | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $configPath
  $global:psqlCalls = 0
  $global:typed = $Typed
  & (Join-Path $PSScriptRoot 'restore.ps1') -BackupFile $File -IdentityFile $configPath -ConfigPath $configPath -RecoverProduction:$RecoverProduction
}

function Assert-ScriptRefuses($Config, $Root, [string]$File, [string]$Typed, [string]$Like, [switch]$RecoverProduction) {
  Assert-Throws { Invoke-RestoreScript $Config $Root $File $Typed -RecoverProduction:$RecoverProduction } $Like
  Assert-Equal 0 $global:psqlCalls
  Assert-Equal 0 $global:uploads.Count
}

Test-Case 'restore.ps1 runs once the TEST ref is typed' {
  Use-Sandbox {
    param($c, $root)
    $null = Invoke-RestoreScript $c $root (New-Backup $c) $c.test.projectRef
    Assert-Equal 2 $global:uploads.Count
  }
}

Test-Case 'restore.ps1 refuses a wrong typed ref' {
  Use-Sandbox {
    param($c, $root)
    Assert-ScriptRefuses $c $root (New-Backup $c) $c.source.projectRef '*typed project ref does not match*'
  }
}

Test-Case 'restore.ps1 refuses a bad target' {
  Use-Sandbox {
    param($c, $root)
    $file = New-Backup $c
    $c.test.apiUrl = $c.source.apiUrl
    Assert-ScriptRefuses $c $root $file $c.test.projectRef '*apiUrl does not belong*'
  }
}

Test-Case 'recovery needs its own switch and block' {
  Use-Sandbox {
    param($c, $root)
    $file = New-Backup $c
    Assert-ScriptRefuses $c $root $file $c.test.projectRef "*no 'recovery' block*" -RecoverProduction
    $ref = 'd' * 20
    $c | Add-Member -NotePropertyName recovery -NotePropertyValue ([pscustomobject]@{
        projectRef = $ref; serviceKey = 'key'; apiUrl = "https://$ref.supabase.co"; dbUrl = "postgresql://postgres:x@db.$ref.supabase.co/postgres" })
    Assert-Equal ('b' * 20) (Assert-RestoreTarget $c).projectRef
    $null = Invoke-RestoreScript $c $root $file $ref -RecoverProduction
    Assert-Equal $true $global:uploads[0].StartsWith("https://$ref.")
  }
}

Test-Case 'config parse errors do not echo the content' {
  Use-Sandbox {
    param($c, $root)
    $path = Join-Path $root 'broken.json'
    Set-Content -LiteralPath $path -Value '{"serviceKey": "TOPSECRET",'
    try { Read-BackupConfig $path; $message = 'no error' } catch { $message = $_.Exception.Message }
    Assert-Equal "Config file is not valid JSON: $path" $message
  }
}

Test-Case 'refuses a remote database without the CA certificate' {
  Assert-Throws { Invoke-WithDatabase 'postgresql://u:p@h.example/postgres' 'missing.crt' { } }
}

Test-Case 'removes workspaces of dead processes only' {
  $dead = Join-Path ([IO.Path]::GetTempPath()) "lovely-backup-999999999-$('0' * 32)"
  $live = Join-Path ([IO.Path]::GetTempPath()) "lovely-backup-$PID-$('0' * 32)"
  $null = New-Item -ItemType Directory -Path $dead, $live -Force
  try {
    Remove-StaleWorkspaces
    Assert-Equal @($false, $true) @((Test-Path $dead), (Test-Path $live))
  }
  finally { Remove-Item -LiteralPath $live -Recurse -Force }
}

if ($script:failures) { Write-Host "$script:failures test(s) failed"; exit 1 }
Write-Host 'All tests passed'
