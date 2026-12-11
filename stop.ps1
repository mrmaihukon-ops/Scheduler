# Stops the background backend started by start.ps1 (only this project's process).
$backend = (Join-Path $PSScriptRoot 'backend').ToLower()
$procs = Get-CimInstance Win32_Process -Filter "Name='python.exe' OR Name='pythonw.exe'" |
    Where-Object { $_.CommandLine -match 'run\.py' -and $_.ExecutablePath -and $_.ExecutablePath.ToLower().StartsWith($backend) }
if (-not $procs) { Write-Host "Not running."; return }
$procs | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; Write-Host "Stopped process $($_.ProcessId)" }
