param(
  [Parameter(Mandatory)][string]$BackupFile,
  [Parameter(Mandatory)][string]$IdentityFile,
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'backup.config.json'),
  [switch]$RecoverProduction
)

. (Join-Path $PSScriptRoot 'lib.ps1')

$config = Read-BackupConfig $ConfigPath
$target = Assert-RestoreTarget $config -RecoverProduction:$RecoverProduction
$typed = Read-Host "This REPLACES all data in project $($target.projectRef). Type the project ref to continue"
if ($typed -cne $target.projectRef) { throw 'The typed project ref does not match. Nothing was changed.' }
Restore-Backup $config $target (Resolve-Path -LiteralPath $BackupFile).Path (Resolve-Path -LiteralPath $IdentityFile).Path
