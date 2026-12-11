# Starts the backend (127.0.0.1:8000) and the Vite dev server (localhost:5173) in two windows.
$root = $PSScriptRoot
Start-Process powershell -ArgumentList '-NoExit', '-Command', "Set-Location '$root\backend'; .\.venv\Scripts\python.exe run.py --reload" -WindowStyle Normal
Start-Process powershell -ArgumentList '-NoExit', '-Command', "Set-Location '$root\frontend'; npm run dev" -WindowStyle Normal
Start-Sleep -Seconds 4
Start-Process 'http://localhost:5173'
