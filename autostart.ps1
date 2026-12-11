# Start the scheduler automatically when you sign in to Windows (so uploads and folder
# autopilot keep working without opening anything).
#   powershell -ExecutionPolicy Bypass -File .\autostart.ps1          # turn on
#   powershell -ExecutionPolicy Bypass -File .\autostart.ps1 -Remove  # turn off
param([switch]$Remove)
$link = Join-Path ([Environment]::GetFolderPath('Startup')) 'YouTube Scheduler.lnk'

if ($Remove) {
    if (Test-Path $link) { Remove-Item $link; Write-Host "Autostart removed." } else { Write-Host "Autostart was not on." }
    return
}

$shell = New-Object -ComObject WScript.Shell
$s = $shell.CreateShortcut($link)
$s.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$s.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSScriptRoot\start.ps1`" -NoBrowser"
$s.WorkingDirectory = $PSScriptRoot
$s.Description = 'Starts the YouTube Scheduler backend in the background'
$s.Save()
Write-Host "Autostart on: the scheduler starts in the background when you sign in." -ForegroundColor Green
Write-Host "Shortcut: $link"
