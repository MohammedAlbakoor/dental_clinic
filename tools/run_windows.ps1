Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Resolve-Path (Join-Path $scriptDir '..')
Set-Location $projectRoot

& (Join-Path $scriptDir 'check_localization.ps1')
if ($LASTEXITCODE -ne 0) {
    throw "Localization preflight failed with exit code $LASTEXITCODE"
}

& flutter run -d windows @args
