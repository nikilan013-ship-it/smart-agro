# Run the Python engine/twin tests.
# The virtual environment lives OUTSIDE the WPS Cloud folder so it is not synced.
$ErrorActionPreference = 'Stop'
$env:UV_PROJECT_ENVIRONMENT = Join-Path $env:LOCALAPPDATA 'smart-agro\twin-venv'
Push-Location (Join-Path $PSScriptRoot '..\twin')
try {
    uv sync --python 3.12 --quiet
    uv run python tools/make_vectors.py --check
    uv run pytest @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
