Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

function Get-MaintenanceIssue([datetime]$Date) {
  $sections = @('monthly')
  if ($Date.Month % 3 -eq 1) { $sections += 'quarterly' }
  if ($Date.Month % 6 -eq 1) { $sections += 'half-yearly' }
  if ($Date.Month -eq 1) { $sections += 'yearly' }
  $body = foreach ($section in $sections) {
    Get-Content -LiteralPath (Join-Path $PSScriptRoot "$section.md") -Raw -Encoding UTF8
  }
  [pscustomobject]@{
    Title = 'Maintenance ' + $Date.ToString('yyyy-MM', [cultureinfo]::InvariantCulture)
    Body = $body -join "`n"
  }
}

function Publish-MaintenanceIssue([datetime]$Date, [string]$Assignee) {
  $issue = Get-MaintenanceIssue $Date
  $titles = @(gh issue list --state all --label area:ops --limit 1000 --json title --jq '.[].title')
  if ($LASTEXITCODE -ne 0) { throw 'Could not list the issues.' }
  if ($titles -ccontains $issue.Title) {
    Write-Host "'$($issue.Title)' already exists."
    return
  }
  $issue.Body | gh issue create --title $issue.Title --label area:ops --label type:owner --assignee $Assignee --body-file -
  if ($LASTEXITCODE -ne 0) { throw 'Could not create the issue.' }
}
