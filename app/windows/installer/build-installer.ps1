param(
  [int]$BuildNumber = 0
)

$ErrorActionPreference = 'Stop'

$app = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$source = Join-Path $app 'build\windows\x64\runner\Release'
$output = Join-Path $app 'build\installer'

$compiler = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
if (-not (Test-Path $compiler)) { throw "Inno Setup 6 is required: $compiler was not found." }

$version = (Select-String -Path (Join-Path $app 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+)').Matches[0].Groups[1].Value

New-Item -ItemType Directory -Force $output | Out-Null
$romanian = Join-Path $output 'Romanian.isl'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/jrsoftware/issrc/is-6_7_1/Files/Languages/Unofficial/Romanian.isl' -OutFile $romanian
if ((Get-FileHash $romanian -Algorithm SHA256).Hash -ne '0da808af7190f59a72b1ef41e071e43ee33029492ae9a3629f7d99e2d48f6073') {
  throw 'The downloaded Romanian installer messages do not match the pinned hash.'
}

& $compiler "/DAppVersion=$version.$BuildNumber" "/DSourceDir=$source" "/DOutputDir=$output" "/DRomanianMessages=$romanian" (Join-Path $PSScriptRoot 'lovely.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }

$installer = Get-Item (Join-Path $output "VarvaraEmi-Setup-$version.$BuildNumber.exe")
$hash = (Get-FileHash $installer -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -Path "$($installer.FullName).sha256" -Value "$hash  $($installer.Name)" -Encoding ascii
