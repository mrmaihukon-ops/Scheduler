# One-time setup: creates the Python venv, installs backend + frontend dependencies.
# Run from the project root:  powershell -ExecutionPolicy Bypass -File .\setup.ps1
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

Write-Host "==> Checking prerequisites" -ForegroundColor Cyan
foreach ($cmd in 'python', 'node', 'npm') {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "$cmd not found on PATH. See README.md > Prerequisites." }
}
if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
    Write-Warning "ffprobe not found. Video durations won't be read until FFmpeg is installed (winget install Gyan.FFmpeg) or YTS_FFPROBE_PATH is set."
}

Write-Host "==> Backend: creating virtual environment" -ForegroundColor Cyan
Push-Location "$root\backend"
if (-not (Test-Path .venv)) { python -m venv .venv }
.\.venv\Scripts\python.exe -m pip install --disable-pip-version-check -q -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env; Write-Host "    created backend\.env" }
New-Item -ItemType Directory -Force secrets | Out-Null
Pop-Location

Write-Host "==> Frontend: installing packages" -ForegroundColor Cyan
Push-Location "$root\frontend"
npm install --no-audit --no-fund
Pop-Location

Write-Host "`nSetup complete. Start the app with:  .\start-dev.ps1" -ForegroundColor Green
