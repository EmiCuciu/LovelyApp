Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$BackupNamePattern = '^lovely-backup-(\d{8}-\d{6})Z\.zip\.age$'
$BackupStampFormat = 'yyyyMMdd-HHmmss'
$BaselineName = 'last-backup.json'
$WorkspacePattern = '^lovely-backup-(\d+)-[0-9a-f]{32}$'

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Read-BackupConfig([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { throw "Config file not found: $Path" }
  try { Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json }
  catch { throw "Config file is not valid JSON: $Path" }
}

function Get-DbTarget([string]$Url) {
  $uri = $null
  if (-not [uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -notin 'postgres', 'postgresql') {
    throw 'dbUrl must be a postgresql:// connection URL (percent-encode special characters in the password).'
  }
  if ($uri.Query -or $uri.Fragment) { throw 'dbUrl must not carry query parameters or a fragment.' }
  if ($uri.AbsolutePath -cne '/postgres') { throw 'dbUrl must point at the /postgres database.' }
  $user, $password = $uri.UserInfo -split ':', 2
  if (-not $user -or -not $password) { throw 'dbUrl must include a user and a password.' }
  [pscustomobject]@{
    Host     = $uri.Host
    Port     = $(if ($uri.Port -gt 0) { $uri.Port } else { 5432 })
    User     = [uri]::UnescapeDataString($user)
    Password = [uri]::UnescapeDataString($password)
    Database = 'postgres'
  }
}

function Assert-ProjectMatches($Project) {
  $ref = [string]$Project.projectRef
  if ($ref -cnotmatch '^[a-z0-9]{20}$') { throw 'projectRef must be the 20 character Supabase project reference.' }

  $api = $null
  if (-not [uri]::TryCreate([string]$Project.apiUrl, [UriKind]::Absolute, [ref]$api) -or
    $api.Scheme -ne 'https' -or $api.UserInfo -or -not $api.IsDefaultPort -or $api.Host -cne "$ref.supabase.co") {
    throw "apiUrl does not belong to project '$ref'."
  }

  $db = Get-DbTarget $Project.dbUrl
  $direct = $db.Host -ceq "db.$ref.supabase.co" -and $db.User -ceq 'postgres'
  $pooled = $db.Host.EndsWith('.pooler.supabase.com') -and $db.User -ceq "postgres.$ref"
  if (-not ($direct -or $pooled)) { throw "dbUrl does not belong to project '$ref'." }
}

function Assert-RestoreTarget($Config, [switch]$RecoverProduction) {
  $section = $(if ($RecoverProduction) { 'recovery' } else { 'test' })
  if (-not $Config.PSObject.Properties[$section]) { throw "The config has no '$section' block." }
  $target = $Config.$section
  Assert-ProjectMatches $Config.source
  Assert-ProjectMatches $target
  if ($target.projectRef -ceq $Config.source.projectRef) {
    throw "Refusing to restore: the '$section' project is the same as the backup source."
  }
  $target
}

function Get-ExpiredBackups([string[]]$Names, [int]$Weekly, [int]$Monthly) {
  if ($Weekly -lt 1 -or $Monthly -lt 0) { throw 'retention.weekly must be at least 1 and retention.monthly at least 0.' }

  $backups = @($Names | Where-Object { $_ -cmatch $BackupNamePattern } | ForEach-Object {
      $null = $_ -cmatch $BackupNamePattern
      $taken = [datetime]::ParseExact($Matches[1], $BackupStampFormat, [cultureinfo]::InvariantCulture)
      [pscustomobject]@{
        Name  = $_
        Week  = $taken.Date.AddDays( - (([int]$taken.DayOfWeek + 6) % 7)).ToString('yyyy-MM-dd')
        Month = $taken.ToString('yyyy-MM')
      }
    } | Sort-Object Name -Descending)

  $kept = @{}
  foreach ($rule in @(@{ Period = 'Week'; Count = $Weekly }, @{ Period = 'Month'; Count = $Monthly })) {
    $seen = @{}
    foreach ($backup in $backups) {
      $key = $backup.($rule.Period)
      if ($seen.Count -lt $rule.Count -and -not $seen.ContainsKey($key)) {
        $seen[$key] = $true
        $kept[$backup.Name] = $true
      }
    }
  }
  $backups | Where-Object { -not $kept.ContainsKey($_.Name) } | ForEach-Object { $_.Name }
}

function Remove-ExpiredBackups([string]$Directory, $Retention) {
  $names = @(Get-ChildItem -LiteralPath $Directory -File | ForEach-Object { $_.Name })
  foreach ($name in @(Get-ExpiredBackups $names $Retention.weekly $Retention.monthly)) {
    Remove-Item -LiteralPath (Join-Path $Directory $name)
  }
}

function Invoke-Tool([string]$Tool, [string[]]$Arguments) {
  $global:LASTEXITCODE = 0
  & $Tool @Arguments | Out-Host
  if ($LASTEXITCODE -ne 0) { throw "$(Split-Path $Tool -Leaf) failed with exit code $LASTEXITCODE" }
}

function Invoke-WithDatabase([string]$DbUrl, [string]$CaCertificate, [scriptblock]$Action) {
  $db = Get-DbTarget $DbUrl
  $remote = $db.Host -notin '127.0.0.1', 'localhost'
  if ($remote -and -not ($CaCertificate -and (Test-Path -LiteralPath $CaCertificate -PathType Leaf))) {
    throw "caCertificate does not point at the database CA certificate file: $CaCertificate"
  }
  $previous = @(Get-ChildItem Env: | Where-Object { $_.Name -like 'PG*' })
  try {
    $previous | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    $env:PGHOST = $db.Host
    $env:PGPORT = $db.Port
    $env:PGUSER = $db.User
    $env:PGPASSWORD = $db.Password
    $env:PGDATABASE = $db.Database
    $env:PGCLIENTENCODING = 'UTF8'
    if ($remote) {
      $env:PGSSLMODE = 'verify-full'
      $env:PGSSLROOTCERT = $CaCertificate
    }
    & $Action
  }
  finally {
    Get-ChildItem Env: | Where-Object { $_.Name -like 'PG*' } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    $previous | ForEach-Object { Set-Item "Env:$($_.Name)" $_.Value }
  }
}

function Remove-StaleWorkspaces {
  Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Directory -Filter 'lovely-backup-*' |
    Where-Object { $_.Name -cmatch $WorkspacePattern -and -not (Get-Process -Id $Matches[1] -ErrorAction SilentlyContinue) } |
    ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
}

function Invoke-WithWorkspace([scriptblock]$Action) {
  Remove-StaleWorkspaces
  $workspace = Join-Path ([IO.Path]::GetTempPath()) "lovely-backup-$PID-$([guid]::NewGuid().ToString('N'))"
  $null = New-Item -ItemType Directory -Path $workspace
  try { & $Action $workspace }
  finally { Remove-Item -LiteralPath $workspace -Recurse -Force }
}

function Get-StorageRequest($Project, [string]$Bucket, [string]$ObjectName) {
  $path = (@($Bucket) + ($ObjectName -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
  @{
    Uri             = "$($Project.apiUrl.TrimEnd('/'))/storage/v1/object/$path"
    Headers         = @{ apikey = $Project.serviceKey; Authorization = "Bearer $($Project.serviceKey)" }
    UseBasicParsing = $true
  }
}

function ConvertTo-SqlLiteral([string]$Value) {
  "'" + $Value.Replace("'", "''") + "'"
}

function Get-Baseline([string]$Directory) {
  $path = Join-Path $Directory $BaselineName
  if (Test-Path -LiteralPath $path) { Get-Content -LiteralPath $path -Raw | ConvertFrom-Json }
}

function Assert-Inventory($Inventory, $Baseline, [string]$Bucket, [int]$MaxDropPercent) {
  if (-not $Inventory.bucketExists) { throw "Bucket '$Bucket' does not exist in the source project." }
  $missing = @($Inventory.missing)
  if ($missing.Count) { throw "$($missing.Count) media file(s) referenced by the database are not in bucket '$Bucket'." }
  if (-not $Baseline) { return }
  foreach ($count in @(
      @{ Label = 'user'; Before = $Baseline.users; Now = $Inventory.users },
      @{ Label = 'file'; Before = $Baseline.files; Now = @($Inventory.objects).Count })) {
    if ($count.Now * 100 -lt $count.Before * (100 - $MaxDropPercent)) {
      throw "The $($count.Label) count fell from $($count.Before) to $($count.Now). If this is intended, delete $BaselineName in the output folder and run again."
    }
  }
}

function Copy-Verified([string]$Source, [string]$Directory) {
  $target = Join-Path $Directory (Split-Path $Source -Leaf)
  Copy-Item -LiteralPath $Source -Destination "$target.partial" -Force
  if ((Get-FileHash -LiteralPath "$target.partial").Hash -ne (Get-FileHash -LiteralPath $Source).Hash) {
    throw "The copy in $Directory does not match $Source."
  }
  Move-Item -LiteralPath "$target.partial" -Destination $target
}

function New-Backup($Config) {
  if ($Config.ageRecipient -cnotmatch '^age1[0-9a-z]+$') { throw 'ageRecipient must be an age PUBLIC key (age1...).' }
  if ($Config.maxCountDropPercent -notin 0..99) {
    throw 'maxCountDropPercent must be a whole number from 0 to 99.'
  }
  $null = Get-ExpiredBackups @() $Config.retention.weekly $Config.retention.monthly
  $null = New-Item -ItemType Directory -Path $Config.outputDirectory -Force
  $baseline = Get-Baseline $Config.outputDirectory
  $name = "lovely-backup-$([datetime]::UtcNow.ToString($BackupStampFormat))Z.zip.age"
  $target = Join-Path $Config.outputDirectory $name

  $counts = Invoke-WithWorkspace {
    param($workspace)
    $content = Join-Path $workspace 'content'
    $files = Join-Path $content 'files'
    $null = New-Item -ItemType Directory -Path $files
    $inventoryPath = Join-Path $content 'objects.json'
    $querySql = Join-Path $workspace 'inventory.sql'
    $bucket = ConvertTo-SqlLiteral $Config.bucket
    Set-Content -LiteralPath $querySql -Encoding Ascii -Value @"
select json_build_object(
  'bucketExists', exists (select 1 from storage.buckets where id = $bucket),
  'users', (select count(*) from auth.users),
  'objects', (select coalesce(json_agg(json_build_object('name', name, 'ownerId', owner_id, 'contentType', metadata->>'mimetype', 'size', metadata->'size') order by name), '[]') from storage.objects where bucket_id = $bucket),
  'missing', (select coalesce(json_agg(path), '[]') from public.media_attachments m cross join lateral (values (m.storage_path), (m.thumb_path)) as referenced(path)
    where m.deleted_at is null and path is not null and not exists (select 1 from storage.objects o where o.bucket_id = $bucket and o.name = path)));
"@

    Invoke-WithDatabase $Config.source.dbUrl $Config.caCertificate {
      Invoke-Tool $Config.tools.pgDump @('--schema-only', '--schema=public', '--schema=auth', '--schema=storage', '--file', (Join-Path $content 'schema.sql'))
      Invoke-Tool $Config.tools.pgDump @('--data-only', '--schema=public', '--schema=auth', '--exclude-table=auth.schema_migrations', '--file', (Join-Path $content 'data.sql'))
      Invoke-Tool $Config.tools.psql @('-X', '-q', '-A', '-t', '-v', 'ON_ERROR_STOP=1', '-f', $querySql, '-o', $inventoryPath)
    }

    $inventory = Get-Content -LiteralPath $inventoryPath -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert-Inventory $inventory $baseline $Config.bucket $Config.maxCountDropPercent

    $index = 0
    foreach ($object in @($inventory.objects)) {
      $request = Get-StorageRequest $Config.source $Config.bucket $object.name
      $file = Join-Path $files $index
      Invoke-WebRequest @request -OutFile $file
      if ($null -eq $object.size -or (Get-Item -LiteralPath $file).Length -ne $object.size) {
        throw "Downloaded size does not match for $($object.name)."
      }
      $index++
    }

    $zip = Join-Path $workspace 'backup.zip'
    [IO.Compression.ZipFile]::CreateFromDirectory($content, $zip)
    Invoke-Tool $Config.tools.age @('-r', $Config.ageRecipient, '-o', "$target.partial", $zip)
    @{ users = $inventory.users; files = $index }
  }

  Move-Item -LiteralPath "$target.partial" -Destination $target

  if ($Config.copyDirectory) {
    if (-not (Test-Path -LiteralPath $Config.copyDirectory -PathType Container)) {
      throw "Backup saved to $target, but copyDirectory is not available: $($Config.copyDirectory)"
    }
    Copy-Verified $target $Config.copyDirectory
  }

  if ($baseline) {
    Remove-ExpiredBackups $Config.outputDirectory $Config.retention
    if ($Config.copyDirectory) { Remove-ExpiredBackups $Config.copyDirectory $Config.retention }
  }
  $counts | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Config.outputDirectory $BaselineName) -Encoding Ascii
  $target
}

function Restore-Backup($Config, $Project, [string]$BackupFile, [string]$IdentityFile) {
  Invoke-WithWorkspace {
    param($workspace)
    $zip = Join-Path $workspace 'backup.zip'
    Invoke-Tool $Config.tools.age @('-d', '-i', $IdentityFile, '-o', $zip, $BackupFile)
    $content = Join-Path $workspace 'content'
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $content)
    $inventory = Get-Content -LiteralPath (Join-Path $content 'objects.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $objects = @($inventory.objects)

    $prepareSql = Join-Path $workspace 'prepare.sql'
    Set-Content -LiteralPath $prepareSql -Encoding Ascii -Value @'
set session_replication_role = replica;
do $$
declare
  targets text;
begin
  select string_agg(format('%I.%I', schemaname, tablename), ', ') into targets
  from pg_tables
  where schemaname in ('public', 'auth')
    and not (schemaname = 'auth' and tablename = 'schema_migrations')
    and has_table_privilege(format('%I.%I', schemaname, tablename), 'TRUNCATE');
  execute 'truncate table ' || targets || ' cascade';
end
$$;
'@

    Invoke-WithDatabase $Project.dbUrl $Config.caCertificate {
      Invoke-Tool $Config.tools.psql @('-X', '-q', '-v', 'ON_ERROR_STOP=1', '--single-transaction', '-f', $prepareSql, '-f', (Join-Path $content 'data.sql'), '-o', (Join-Path $workspace 'restore.out'))
    }

    $owners = @()
    $index = 0
    foreach ($object in $objects) {
      $request = Get-StorageRequest $Project $Config.bucket $object.name
      $request.Headers['x-upsert'] = 'true'
      $null = Invoke-WebRequest @request -Method Post -ContentType $object.contentType -InFile (Join-Path (Join-Path $content 'files') $index)
      if ($object.ownerId) {
        $owners += "update storage.objects set owner_id = $(ConvertTo-SqlLiteral $object.ownerId) where bucket_id = $(ConvertTo-SqlLiteral $Config.bucket) and name = $(ConvertTo-SqlLiteral $object.name);"
      }
      $index++
    }

    if ($owners.Count) {
      $ownersSql = Join-Path $workspace 'owners.sql'
      [IO.File]::WriteAllLines($ownersSql, [string[]]$owners)
      Invoke-WithDatabase $Project.dbUrl $Config.caCertificate {
        Invoke-Tool $Config.tools.psql @('-X', '-q', '-v', 'ON_ERROR_STOP=1', '--single-transaction', '-f', $ownersSql)
      }
    }
    "Restored the database and $($objects.Count) file(s) from $(Split-Path $BackupFile -Leaf)."
  }
}
