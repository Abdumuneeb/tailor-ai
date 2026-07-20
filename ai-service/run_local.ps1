$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$python = Join-Path $projectRoot '.venv\Scripts\python.exe'
$env:PYTHONPATH = $PSScriptRoot
Push-Location $PSScriptRoot
try {
  & $python -m uvicorn app.main:app --host 0.0.0.0 --port 8001
} finally {
  Pop-Location
}
