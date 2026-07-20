$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$python = Join-Path $projectRoot '.venv\Scripts\python.exe'
$env:PYTHONPATH = $PSScriptRoot
$env:DATABASE_URL = 'sqlite:///./fitting.db'
$env:AI_SERVICE_URL = 'http://127.0.0.1:8001'
$env:UPLOAD_DIR = './uploads'
$env:PUBLIC_BASE_URL = 'http://127.0.0.1:8000'
Push-Location $PSScriptRoot
try {
  & $python -m app.db.seed
  & $python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
} finally {
  Pop-Location
}
