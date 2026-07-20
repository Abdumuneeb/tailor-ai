# Flutter clients

Two Flutter entry points share all models, API/cache/auth logic, and design components through local packages.

## Bootstrap and run

Install Flutter 3.24+ and run `./bootstrap.ps1` on Windows (or perform the equivalent `flutter create` commands), then add Firebase Android/iOS configuration files. Copy `apps/*/.env.example` to `.env` and run:

```sh
cd apps/user_app
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Use `tailor_app` for the tailor flavor. Firebase Auth is wrapped behind `AuthGateway`; local development can use the development token returned by the demo configuration. API failures are converted to `AppException` with safe UI text.

## Real phone and AI test

1. Install the Android SDK/Platform Tools and accept the Android licenses.
2. Enable USB debugging, connect the phone, and confirm it appears under `flutter devices`.
3. Start `ai-service/run_local.ps1` and `backend/run_local.ps1` from the repository root.
4. Run `frontend/run_user_on_phone.ps1`. It selects the computer's LAN IP and passes it to Flutter as `API_BASE_URL`.

The phone and computer must use the same network and Windows Firewall must allow TCP port 8000. The Android manifest intentionally permits cleartext HTTP for local development; production must use HTTPS and remove `usesCleartextTraffic`.
