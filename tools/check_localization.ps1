Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Resolve-Path (Join-Path $scriptDir '..')
Set-Location $projectRoot

$localizationDir = Join-Path $projectRoot 'lib/core/localization'
$arbDir = Join-Path $localizationDir 'l10n'
$generatedDir = Join-Path $localizationDir 'generated'
$requiredFiles = @(
    (Join-Path $projectRoot 'l10n.yaml'),
    (Join-Path $arbDir 'app_en.arb'),
    (Join-Path $arbDir 'app_ar.arb')
)
$generatedFiles = @(
    (Join-Path $generatedDir 'app_localizations.g.dart'),
    (Join-Path $generatedDir 'app_localizations_en.g.dart'),
    (Join-Path $generatedDir 'app_localizations_ar.g.dart')
)

foreach ($path in $requiredFiles) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required localization input is missing: $path"
    }
}

if (-not (Test-Path -LiteralPath $generatedDir)) {
    New-Item -ItemType Directory -Path $generatedDir | Out-Null
}

$isWindows = $env:OS -eq 'Windows_NT'
if ($isWindows) {
    foreach ($path in @($localizationDir, $arbDir, $generatedDir)) {
        if (Test-Path -LiteralPath $path) {
            & attrib -R $path /S /D
        }
    }
}

$before = @{}
foreach ($path in $generatedFiles) {
    if (Test-Path -LiteralPath $path) {
        $before[$path] = (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash
    }
}

& flutter gen-l10n
if ($LASTEXITCODE -ne 0) {
    throw "flutter gen-l10n failed with exit code $LASTEXITCODE"
}

foreach ($path in $generatedFiles) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Generated localization file is missing after flutter gen-l10n: $path"
    }

    if ((Get-Item -LiteralPath $path).Length -le 0) {
        throw "Generated localization file is empty: $path"
    }
}

& flutter analyze
if ($LASTEXITCODE -ne 0) {
    throw "flutter analyze failed after localization generation with exit code $LASTEXITCODE"
}

$changed = @()
foreach ($path in $generatedFiles) {
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash
    if (-not $before.ContainsKey($path) -or $before[$path] -ne $hash) {
        $changed += $path
    }
}

if ($changed.Count -gt 0) {
    Write-Host 'Localization generated files were updated:'
    foreach ($path in $changed) {
        Write-Host " - $path"
    }
} else {
    Write-Host 'Localization generated files are already current.'
}

Write-Host 'Localization generation check passed.'
