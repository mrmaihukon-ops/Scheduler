# One-click start: builds the UI if needed, starts the backend in the background (no window)
# and opens the app. Safe to run twice: if it's already running it just opens the browser.
#   powershell -ExecutionPolicy Bypass -File .\start.ps1            # start + open browser
#   powershell -ExecutionPolicy Bypass -File .\start.ps1 -NoBrowser # used by Windows autostart
#   powershell -ExecutionPolicy Bypass -File .\start.ps1 -Console   # show the server log window
param([switch]$NoBrowser, [switch]$Console)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$url = 'http://127.0.0.1:8000'

function Test-Up {
    try { (Invoke-RestMethod "$url/api/health" -TimeoutSec 2).status -eq 'ok' } catch { $false }
}

if (-not (Test-Path "$root\backend\.venv\Scripts\python.exe")) {
    throw "Not set up yet. Run setup.ps1 first."
}

if (-not (Test-Up)) {
    # Rebuild the UI when it's missing or the sources are newer than the last build
    $dist = "$root\frontend\dist\index.html"
    $newest = Get-ChildItem "$root\frontend\src", "$root\frontend\index.html" -Recurse -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not (Test-Path $dist) -or $newest.LastWriteTime -gt (Get-Item $dist).LastWriteTime) {
        Write-Host "Building the UI..." -ForegroundColor Cyan
        Push-Location "$root\frontend"; npm run build | Out-Null; Pop-Location
    }

    $exe = if ($Console) { "$root\backend\.venv\Scripts\python.exe" } else { "$root\backend\.venv\Scripts\pythonw.exe" }
    $style = if ($Console) { 'Normal' } else { 'Hidden' }
    Start-Process -FilePath $exe -ArgumentList 'run.py' -WorkingDirectory "$root\backend" -WindowStyle $style

    for ($i = 0; $i -lt 40 -and -not (Test-Up); $i++) { Start-Sleep -Milliseconds 500 }
    if (-not (Test-Up)) { throw "Backend didn't start. See backend\data\logs\backend.log" }
    Write-Host "YouTube Scheduler is running at $url" -ForegroundColor Green
} else {
    Write-Host "Already running at $url" -ForegroundColor Green
}

if (-not $NoBrowser) { Start-Process $url }
