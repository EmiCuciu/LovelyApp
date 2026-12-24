param(
  [Parameter(Mandatory)][string]$BackupFile,
  [Parameter(Mandatory)][string]$IdentityFile,
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'backup.config.json')
)

. (Join-Path $PSScriptRoot 'lib.ps1')

$config = Read-BackupConfig $ConfigPath
Assert-RestoreTarget $config
Restore-Backup $config $config.test (Resolve-Path -LiteralPath $BackupFile).Path (Resolve-Path -LiteralPath $IdentityFile).Path
