# Analyze and test the Dart disease engine (packages/agro_engine).
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..\packages\agro_engine')
try {
    dart pub get --no-precompile | Out-Null
    dart analyze --fatal-infos
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    dart test --reporter expanded @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
