$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$flutter = 'C:\Users\hp\.codex\tools\flutter\bin\flutter.bat'
$apiIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.PrefixOrigin -ne 'WellKnown' } | Sort-Object InterfaceMetric | Select-Object -First 1 -ExpandProperty IPAddress)
if (-not $apiIp) { throw 'No local Wi-Fi/Ethernet IPv4 address was found.' }
Write-Host "Phone API: http://${apiIp}:8000/api/v1"
Write-Host 'The phone and computer must be on the same network. Windows Firewall must allow TCP port 8000.'
Push-Location (Join-Path $PSScriptRoot 'apps\user_app')
try {
  & $flutter devices
  & $flutter run --dart-define="API_BASE_URL=http://${apiIp}:8000/api/v1"
} finally {
  Pop-Location
}
