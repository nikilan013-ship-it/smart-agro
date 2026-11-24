# Test database.rules.json on the LOCAL Firebase emulators (pretend project, no real data, no login).
# Needs Java 21+ (firebase-tools refuses older) and Node. Uses the portable Temurin 21 JRE in
# %LOCALAPPDATA%\smart-agro\jre21 for THIS script only, so Flutter/Android keep Java 17.
# First run downloads the emulator files (~40 MB) to %USERPROFILE%\.cache\firebase.
$ErrorActionPreference = 'Stop'
$env:UV_PROJECT_ENVIRONMENT = Join-Path $env:LOCALAPPDATA 'smart-agro\twin-venv'
$jre = Join-Path $env:LOCALAPPDATA 'smart-agro\jre21'
if (-not (Test-Path (Join-Path $jre 'bin\java.exe'))) { throw "Java 21 not found at $jre (see docs/FIREBASE.md)" }
$env:JAVA_HOME = $jre
$env:PATH = (Join-Path $jre 'bin') + ';' + $env:PATH
Push-Location (Join-Path $PSScriptRoot '..')
try {
    npx --yes firebase-tools@15.37.0 emulators:exec --only auth,database --project demo-smart-agro `
        "uv run --directory twin pytest -m emulator -q -p no:cacheprovider"
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
