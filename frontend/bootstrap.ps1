$ErrorActionPreference = 'Stop'
$apps = @('user_app', 'tailor_app')
foreach ($app in $apps) {
  Push-Location "apps/$app"
  flutter create --project-name $app --platforms=android,ios .
  flutter pub get
  Pop-Location
}

