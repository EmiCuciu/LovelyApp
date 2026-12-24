param(
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'backup.config.json')
)

. (Join-Path $PSScriptRoot 'lib.ps1')

$config = Read-BackupConfig $ConfigPath
$null = New-Item -ItemType Directory -Path $config.outputDirectory -Force
$log = Join-Path $config.outputDirectory 'backup.log'

try {
  $file = New-Backup $config
  Add-Content -LiteralPath $log -Encoding UTF8 -Value "$([datetime]::UtcNow.ToString('o')) OK $file"
  Write-Host "Backup written: $file"
}
catch {
  Add-Content -LiteralPath $log -Encoding UTF8 -Value "$([datetime]::UtcNow.ToString('o')) FAILED $($_.Exception.Message)"
  throw
}
