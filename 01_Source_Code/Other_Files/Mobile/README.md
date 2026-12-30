# SamadhanSetu Citizen Mobile App (`samadhan-mobile` — Flutter / Dart)

Standalone Flutter Citizen App kept cleanly outside the `samadhan-setu/` monorepo.

## Capabilities
- **Authentication & Public Tracking:** Login-first email/password and native Google sign-in (Google ID tokens verified by the backend), citizen registration, and approval-gated official registration. JWTs use `flutter_secure_storage`; public tracking is available at `/grievances/track/{code}`.
- **Multilingual Voice + Text Intake:** Marathi (`mr`), Hindi (`hi`), and English (`en`) UI + native AAC audio recording (`record`) uploaded to FastAPI `/grievances/intake-draft` (Groq Whisper + Llama 3.3 70B).
- **Citizen Confirmation Gate & Dispute Loop:** Editable category/taluka/locality confirmation card before idempotent submission (`uuid` `idempotency_key`), live ticket timeline, and Confirm Resolved / Dispute & Reopen actions.

## Quick Run
```powershell
Set-Location 'D:\My Project\Hackfusion 4\samadhan-mobile'
flutter pub get

# Android Emulator: 10.0.2.2 is the computer running the emulator.
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID

# Static analysis & widget tests
flutter analyze
flutter test
```

## Android emulator + local backend
Yes, the app can use a backend running on your computer at port `8000`.

1. Start the backend. If using this project's Docker stack, make sure `samadhan-setu/infrastructure/.env` exists and is configured, then run from the workspace root:
   ```powershell
   Set-Location 'D:\My Project\Hackfusion 4'
   docker compose --env-file .\samadhan-setu\infrastructure\.env -f .\samadhan-setu\infrastructure\docker-compose.yml up -d --build postgres backend
   ```
   Confirm this opens on your computer: `http://localhost:8000/api/v1/health`.
2. In the Android emulator, do **not** use `localhost` or `127.0.0.1` for the API. Those addresses point back to the emulator. Use `http://10.0.2.2:8000/api/v1`; this is already the app's default.
3. For a physical Android phone, use your computer's Wi-Fi IPv4 address instead, for example `http://192.168.1.20:8000/api/v1`. Run `ipconfig` on Windows to find that address, keep the phone and computer on the same Wi-Fi, and allow port `8000` through Windows Firewall.

## Google sign-in setup (Android)
Google sign-in needs **OAuth client IDs**, not a Google API key and not Firebase.

1. In Google Cloud Console, create/select a project and configure the OAuth consent screen. If the app is in Testing mode, add the Google account you'll use as a test user.
2. Create an OAuth client of type **Web application**. Copy its client ID (it ends with `.apps.googleusercontent.com`).
3. In `samadhan-setu/infrastructure/.env`, set `GOOGLE_CLIENT_ID` to that Web client ID. Restart/recreate the backend after editing the file. For this native mobile endpoint, `GOOGLE_CLIENT_SECRET` and `GOOGLE_REDIRECT_URI` are not used; the secret is only for the separate browser OAuth flow.
4. Get the Android debug signing SHA-1. In PowerShell:
   ```powershell
   Set-Location 'D:\My Project\Hackfusion 4\samadhan-mobile\android'
   .\gradlew.bat signingReport
   ```
   Copy the SHA-1 shown under the `debug` variant.
5. In Google Cloud Console, create another OAuth client of type **Android**. Use package name `in.samadhansetu.samadhan_mobile` and the debug SHA-1 from step 4.
6. Run the app from `samadhan-mobile` and set `GOOGLE_SERVER_CLIENT_ID` to the **same Web client ID from step 2**:
   ```powershell
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 --dart-define=GOOGLE_SERVER_CLIENT_ID=PASTE_WEB_CLIENT_ID_HERE
   ```
   `GOOGLE_SERVER_CLIENT_ID` is a Flutter build-time value. Changing it requires running `flutter run` again; hot reload alone won't update it.
7. In the app, tap **Continue with Google**. The app obtains a Google ID token and sends it to `POST /api/v1/auth/google/mobile`; your computer's backend verifies it. New Google users get Citizen accounts. Admin, pending, or inactive accounts are not allowed to use this sign-in flow.

The Web client ID must match in both places: backend `.env` (`GOOGLE_CLIENT_ID`) and the Flutter run command (`GOOGLE_SERVER_CLIENT_ID`). The client ID is not a password. Never put `GOOGLE_CLIENT_SECRET` in Flutter code or the `--dart-define` command.

## Common local issues
- **Network error:** emulator API URL should be `10.0.2.2`, not `localhost`; verify the health URL on the computer and that backend port `8000` is running.
- **Google says developer error / sign-in fails before reaching backend:** check the Android package name and debug SHA-1 registered in the Android OAuth client.
- **Backend says Google is not configured:** check `GOOGLE_CLIENT_ID` in `samadhan-setu/infrastructure/.env`, then restart the backend.
- **Backend rejects the Google token / audience mismatch:** the Web client ID in `GOOGLE_SERVER_CLIENT_ID` must exactly match backend `GOOGLE_CLIENT_ID`.
