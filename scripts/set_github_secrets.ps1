# Copies the 7 values the daily price job needs from .env into the GitHub repo's
# encrypted Actions secrets. Run it yourself, once:  powershell -File scripts/set_github_secrets.ps1
# Prints only the names, never the values.
$names = @('DATA_GOV_IN_API_KEY','FIREBASE_PROJECT_ID','FIREBASE_WEB_API_KEY','FIREBASE_DB_URL','OWNER_TEST_EMAIL','OWNER_TEST_PASSWORD','DEVICE_ID')
$envFile = Join-Path $PSScriptRoot '..\.env'
$vals = @{}
foreach ($line in Get-Content $envFile) {
  if ($line -match '^\s*([A-Z0-9_]+)\s*=\s*(.*)$') { $vals[$Matches[1]] = $Matches[2].Trim().Trim('"').Trim("'") }
}
foreach ($n in $names) {
  if (-not $vals[$n]) { Write-Host "missing in .env: $n"; continue }
  $vals[$n] | gh secret set $n
  if ($?) { Write-Host "set $n" }
}
