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

function gh {
  $command = $args[1]
  $script:calls += , @($args)
  $script:bodies += @($input)
  $global:LASTEXITCODE = if ($command -eq $script:failing) { 1 } else { 0 }
  if ($command -eq 'list') { $script:existing }
}

function Reset-Gh([string[]]$Existing = @(), [string]$Failing = '') {
  $script:existing = $Existing
  $script:failing = $Failing
  $script:calls = @()
  $script:bodies = @()
}

function Get-Sections([int]$Month) {
  $body = (Get-MaintenanceIssue ([datetime]::new(2027, $Month, 1))).Body
  [regex]::Matches($body, '(?m)^## (.+?)\r?$') | ForEach-Object { $_.Groups[1].Value }
}

Test-Case 'adds the longer checklists in their months' {
  foreach ($month in 1..12) {
    $expected = switch ($month) {
      1 { 'Monthly', 'Quarterly', 'Every 6 months', 'Yearly' }
      7 { 'Monthly', 'Quarterly', 'Every 6 months' }
      { $_ -in 4, 10 } { 'Monthly', 'Quarterly' }
      default { 'Monthly' }
    }
    Assert-Equal $expected (Get-Sections $month)
  }
}

Test-Case 'opens the issue of the month' {
  Reset-Gh -Existing 'Maintenance 2027-01'
  Publish-MaintenanceIssue ([datetime]'2027-02-01') 'someone'
  Assert-Equal 2 $script:calls.Count
  Assert-Equal @('issue', 'list', '--state', 'all', '--label', 'area:ops') $script:calls[0][0..5]
  Assert-Equal @('issue', 'create', '--title', 'Maintenance 2027-02', '--label', 'area:ops', '--label', 'type:owner', '--assignee', 'someone', '--body-file', '-') $script:calls[1]
  Assert-Equal (Get-MaintenanceIssue ([datetime]'2027-02-01')).Body $script:bodies
}

Test-Case 'does not open the same month twice' {
  Reset-Gh -Existing 'Maintenance 2027-01', 'Maintenance 2027-02'
  Publish-MaintenanceIssue ([datetime]'2027-02-15') 'someone'
  Assert-Equal 1 $script:calls.Count
}

Test-Case 'fails when GitHub cannot list or create' {
  Reset-Gh -Failing 'list'
  Assert-Throws { Publish-MaintenanceIssue ([datetime]'2027-02-01') 'someone' } '*list*'
  Assert-Equal 1 $script:calls.Count
  Reset-Gh -Failing 'create'
  Assert-Throws { Publish-MaintenanceIssue ([datetime]'2027-02-01') 'someone' } '*create*'
}

if ($script:failures) { Write-Host "$script:failures test(s) failed"; exit 1 }
Write-Host 'All tests passed'
exit 0
