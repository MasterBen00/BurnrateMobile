# Burnrate Mobile App

Flutter mobile client for the Burnrate Next.js app. The mobile app uses the same Next.js backend, auth session, database, and mobile API routes as the web app, so web and mobile data stay synced.

On the sign-in screen, expand **Server settings** to edit a custom backend or restore the bundled default. The address is locked while a sign-in code is active.

## Transaction history

History searches transaction notes and filters by account, category and date range using the device’s cached transactions. Dates use UTC and both ends of the range are inclusive. When signed in, choose **Search all online history** and **Load more** to find older matches that were outside the initial download. The connected backend needs `GET /api/mobile/transactions` for online history.

## Flutter web release

The Flutter web client uses the production Burnrate backend. Cloudflare builds and publishes every push to `main` with `scripts/build-web.sh`. To do it by hand, use Flutter and Wrangler.

```sh
flutter build web --dart-define=BURNRATE_BACKEND_URL=https://burnrate.baniamin.com
npx wrangler deploy
```

## Project Layout

- Next.js app/backend: `../Burnrate`
- Flutter app: `./`
- Android release APK output: `build/app/outputs/flutter-apk/app-release.apk`

## 1. Start the Next.js Backend Locally

Open a terminal in the Next.js project:

```powershell
cd "C:\Users\maste\Desktop\Projects\Burnrate App\Burnrate"
```

Create or update `.env.local`:

```env
TURSO_DATABASE_URL=file:./dev.db
TURSO_AUTH_TOKEN=
BETTER_AUTH_SECRET=replace-with-a-32-character-dev-secret
BETTER_AUTH_URL=http://localhost:3000
NEXT_PUBLIC_APP_NAME=Burnrate
NEXT_PUBLIC_BUILD_VERSION=dev
RESEND_API_KEY=
RESEND_FROM_EMAIL=
```

Notes:

- `TURSO_DATABASE_URL=file:./dev.db` is fine for local testing.
- `BETTER_AUTH_SECRET` must be non-empty and stable while testing.
- Email-code login needs `RESEND_API_KEY` and `RESEND_FROM_EMAIL`.
- If you do not configure Resend, web auth may still work depending on your local session, but mobile email-code delivery will not send real emails.

Install dependencies if needed:

```powershell
npm install
```

Run migrations:

```powershell
npm run db:migrate
```

Start the backend/web app:

```powershell
npm run dev
```

The local backend should be running at:

```text
http://localhost:3000
```

Quick API checks:

```powershell
curl http://localhost:3000/api/health
curl http://localhost:3000/api/mobile/bootstrap
```

Expected:

- `/api/health` should return a healthy JSON response.
- `/api/mobile/bootstrap` should return `401` until you sign in, because it requires a mobile session.

## 2. Backend URL to Use in Flutter

Use different URLs depending on where Flutter is running:

| Flutter target | Backend URL |
| --- | --- |
| Android emulator | `http://10.0.2.2:3000` |
| Flutter web on same PC | `http://127.0.0.1:3000` |
| Real Android phone on same Wi-Fi | `http://YOUR_PC_LAN_IP:3000` |
| Production/Vercel | your deployed Burnrate URL |

For Android emulator, do not use `localhost:3000`. Inside the emulator, `localhost` means the emulator itself. Use:

```text
http://10.0.2.2:3000
```

## 3. Run the Flutter App

Open a terminal in the Flutter project:

```powershell
cd "C:\Users\maste\Desktop\Projects\Burnrate App\burnrate_mobile_app"
```

Install dependencies:

```powershell
flutter pub get
```

Run on Android emulator:

```powershell
flutter run
```

Optional: pass a default backend URL at build/run time:

```powershell
flutter run --dart-define=BURNRATE_BACKEND_URL=http://10.0.2.2:3000
```

Run Flutter web for quick UI checks:

```powershell
flutter run -d chrome --dart-define=BURNRATE_BACKEND_URL=http://127.0.0.1:3000
```

## 4. Sign In Locally

On the mobile login screen:

1. Set backend URL:
   - Android emulator: `http://10.0.2.2:3000`
   - Flutter web: `http://127.0.0.1:3000`
2. Enter your email.
3. Tap `Email me a code`.
4. Enter the 6-digit code from email.
5. Tap `Verify and sync`.

After login, the mobile app stores the session token in secure storage and caches data locally in SQLite.

## 5. Local Smoke Test Checklist

Use this checklist after starting Next.js and logging in on mobile.

### Sync Basics

1. Open Dashboard.
2. Confirm `Synced with web app` appears.
3. Add a transaction from mobile.
4. Open the web app at `http://localhost:3000`.
5. Confirm the transaction appears on web.
6. Add or edit a transaction on web.
7. Tap sync in mobile.
8. Confirm mobile shows the web change.

### Offline Queue

1. Stop the Next.js dev server.
2. Add a transaction on mobile.
3. Edit an account/category/budget/tag on mobile.
4. Open `More > Outbox and conflicts`.
5. Confirm queued changes appear.
6. Restart Next.js with `npm run dev`.
7. Tap sync/retry in mobile.
8. Confirm queued count returns to zero.
9. Confirm the changes appear on web.

### Conflict Flow

1. Edit a transaction on web.
2. Before syncing mobile, edit the same transaction on mobile while offline or before refresh.
3. Reconnect/sync mobile.
4. Open `More > Outbox and conflicts`.
5. Test:
   - `Keep mobile`
   - `Keep web`
   - `Duplicate`
   - `Discard`

### Tags

1. Open `More > Tags`.
2. Create a tag.
3. Edit a transaction and assign the tag.
4. Sync.
5. Confirm tag appears on web transaction views/exports.

### Planning Screens

Test add/edit/delete for:

- Accounts
- Categories
- Budgets
- Recurring rules
- Goals and goal progress
- Subscriptions

### Exports

1. Open `More > Preview export`.
2. Test `MD`, `JSON`, and `CSV`.
3. Tap the cloud download button to request the backend export.

## 6. Validation Commands

Flutter:

```powershell
dart format lib test
dart analyze lib test/widget_test.dart
```

Next.js:

```powershell
cd "C:\Users\maste\Desktop\Projects\Burnrate App\Burnrate"
npm run typecheck
npm run test
```

From the Flutter project directory, build the Android APK against the live backend:

```powershell
flutter build apk --release --dart-define=BURNRATE_BACKEND_URL=https://burnrate.baniamin.com
```

For an APK you share, set `BURNRATE_ANDROID_KEYSTORE` to the local release keystore path and provide its password through `BURNRATE_ANDROID_KEYSTORE_PASSWORD`. The keystore uses the `burnrate` alias. Keep the same private key for future updates. Builds without the signing variables use the development signing key.

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

## 7. Common Local Issues

### Android emulator cannot reach backend

Use:

```text
http://10.0.2.2:3000
```

Do not use `localhost` inside Android emulator.

### Email code does not arrive

Check `.env.local` in the Next.js app:

```env
RESEND_API_KEY=...
RESEND_FROM_EMAIL=...
```

Then restart `npm run dev`.

### Release build fails with Java/class-file errors

This project pins Gradle to Android Studio JBR in `android/gradle.properties`:

```properties
org.gradle.java.home=C:\\Program Files\\Android\\Android Studio\\jbr
```

Keep that pointing to JDK 21. JDK 26 caused release-build failures locally.

### Flutter tool hangs

Stop stale Dart/Java/Gradle processes, then retry:

```powershell
Get-Process | Where-Object { $_.ProcessName -match 'dart|dartvm|java|gradle' } | Stop-Process -Force
```

This may stop active Flutter run/build sessions.

## Licence

The code is open source under the [MIT licence](LICENSE).
