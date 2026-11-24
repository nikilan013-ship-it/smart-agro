# One-time live Firebase setup + smoke test. Owner runs first, ONCE, in their own terminal:
#   npx firebase-tools@15.37.0 login
# Then:  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/firebase-setup.ps1
# It: makes a test owner user (password into .env), sets members, deploys database.rules.json,
# then runs the live checks. Safe to run again (skips what already exists).
$ErrorActionPreference = 'Stop'
$env:UV_PROJECT_ENVIRONMENT = Join-Path $env:LOCALAPPDATA 'smart-agro\twin-venv'
$root = Resolve-Path (Join-Path $PSScriptRoot '..')
Push-Location $root
try {
    $envFile = Get-Content .env | Where-Object { $_ -match '^(FIREBASE_PROJECT_ID|DEVICE_ID)=' }
    $project = (($envFile | Where-Object { $_ -like 'FIREBASE_PROJECT_ID=*' }) -split '=', 2)[1].Trim()
    $device = (($envFile | Where-Object { $_ -like 'DEVICE_ID=*' }) -split '=', 2)[1].Trim()
    $members = Join-Path $env:TEMP 'smart-agro-members.json'

    Write-Host '== 1. users'
    uv run --directory twin python tools/firebase_live.py setup $members
    if ($LASTEXITCODE -ne 0) { exit 1 }

    Write-Host '== 2. members (admin write via your Firebase login)'
    npx --yes firebase-tools@15.37.0 database:update "/devices/$device/members" $members --project $project --force
    if ($LASTEXITCODE -ne 0) { exit 1 }
    Remove-Item $members

    Write-Host '== 3. deploy security rules'
    # Node 26 on Windows can crash while EXITING ("Assertion failed ... async.c") after a
    # successful deploy, so trust the "Deploy complete!" line rather than the exit code.
    $ErrorActionPreference = 'Continue'   # node's exit-crash text on stderr must not stop us
    $out = npx --yes firebase-tools@15.37.0 deploy --only database --project $project 2>&1 | ForEach-Object { "$_" }
    $ErrorActionPreference = 'Stop'
    $out | Where-Object { $_ -notmatch 'npm warn|EBADENGINE' } | Write-Host
    if (-not ($out -match 'Deploy complete!')) { exit 1 }

    Write-Host '== 4. live checks'
    uv run --directory twin python tools/firebase_live.py check
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
