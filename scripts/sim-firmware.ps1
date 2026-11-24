# Builds and runs the firmware "fake board" simulator on the PC.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sim-firmware.ps1 [scenario]
# Needs gcc/g++ (WinLibs, installed in P2). Output exe goes outside the synced folder.
param([string]$Scenario = "")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$fw = Join-Path $root "firmware"
$outDir = Join-Path $env:LOCALAPPDATA "smart-agro\sim"
New-Item -ItemType Directory -Force $outDir | Out-Null
$exe = Join-Path $outDir "fw_sim.exe"

if (-not (Get-Command g++ -ErrorAction SilentlyContinue)) {
  Write-Error "g++ not found. Install WinLibs (winget install BrechtSanders.WinLibs.POSIX.UCRT) and restart the terminal."
}

& g++ -std=gnu++17 -Wall -Wextra -O1 `
  -I "$fw\lib\pump_logic" -I "$fw\lib\sensor_logic" `
  "$fw\sim\fw_sim.cpp" "$fw\lib\pump_logic\pump_logic.cpp" "$fw\lib\sensor_logic\sensor_logic.cpp" `
  -o $exe
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($Scenario) { & $exe $Scenario } else { & $exe }
exit $LASTEXITCODE
