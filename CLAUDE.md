# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

**Hangout** is a Flutter mobile app (iOS + Android): mark yourself available to hang out, see which of your friends are available too, add friends by phone number, and get notified when a friend flips available. It talks to a separate backend — see `~/Github/hangout-server` (Bun + Hono + Postgres/Prisma), deployed at **https://hangout.msouthwick.com**. That backend repo has its own `CLAUDE.md`; read it too when a change touches both sides (most features do — this app has almost no logic that doesn't round-trip to the server).

This repo started from a generic Flutter boilerplate template (hence the folder name and some leftover platform scaffolding) but is now a real, single-purpose app.

## Commands

- Install deps: `flutter pub get`
- Static analysis: `flutter analyze` — keep this clean, it catches most mistakes before a build
- Tests: `flutter test test/widget_test.dart`
- Run on the iOS simulator: `./start-iphone.sh` (boots the specific simulator UDID it hardcodes, then `flutter run`). List other simulators/devices with `flutter devices`.
- Build a release Android APK: `flutter build apk --release` (see **Android build environment** below — this machine needs some one-time setup for this to work at all)
- Regenerate app icons after changing branding assets: `dart run flutter_launcher_icons` (config lives in `pubspec.yaml` under `flutter_launcher_icons:`)

### Android build environment (this machine's setup)

There's no Android Studio installed — just the command-line SDK tools, which is enough for `flutter build apk` / `flutter run` on a connected device.

- `ANDROID_HOME=/opt/homebrew/share/android-commandlinetools`, with `platform-tools` and `cmdline-tools/latest/bin` on `PATH` — already exported in `~/.zshrc`, so a normal interactive terminal has it. Export it manually in non-interactive contexts.
- The system JDK (25) is too new for this project's Gradle/AGP version. A separate JDK 17 lives at `~/Library/Java/JavaVirtualMachines/temurin-17-portable` (extracted from Adoptium directly, not installed via `brew --cask` since that needs `sudo`), and `android/gradle.properties` pins Gradle to it via `org.gradle.java.home` — this is already wired up, don't need to export `JAVA_HOME` for Flutter/Gradle builds.
- If a build fails with a cryptic Gradle file-deletion/"new files were found" error, it's almost always a stale Gradle daemon holding file handles open (often from a previous build that raced with this one). Fix: `cd android && ./gradlew --stop`, then `rm -rf build` (the top-level one, not `android/build`) before retrying.
- To get a debug SHA-1 (for registering an Android OAuth client — see below): `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`.

## Architecture

**State**: a single `ChangeNotifier` (`lib/state/app_state.dart`), provided app-wide via `provider`. It owns `AuthStatus` (`unknown` → `signedOut` → `needsPhoneNumber` → `signedIn`), the current user, friends list, and friend requests. `lib/main.dart`'s `_RootRouter` switches on `AuthStatus` to pick the visible screen — there's no named-route navigation for the top-level flow, just that switch.

`AppState` polls `GET /friends` every 20s **while the app is in the foreground** (`WidgetsBindingObserver` starts/stops the timer on lifecycle changes) to keep the friends list fresh. This polling does **not** drive notifications anymore — see Notifications below for why that distinction matters.

**Services** (`lib/services/`):
- `api_client.dart` — all HTTP calls to the backend. Base URL defaults to `https://hangout.msouthwick.com`; override with `--dart-define=API_BASE_URL=http://...` for local backend dev (`http://10.0.2.2` on the Android emulator, `http://localhost` on the iOS simulator — the backend listens on port 80).
- `auth_service.dart` — Google Sign-In. Uses one Google Cloud **web** OAuth client id (`kGoogleServerClientId`) as `serverClientId` on every platform, so the ID token it produces is always verifiable by the backend regardless of which platform-specific client handled the native sign-in sheet.
- `notification_service.dart` — wraps both `flutter_local_notifications` (for displaying) and `firebase_messaging` (for receiving pushes). See Notifications below.

**Screens** (`lib/screens/`): `sign_in_screen` → `phone_entry_screen` → `home_shell` (bottom nav: `hangout_tab` for your own availability + who's free now, `friends_tab` for friend management + `add_friend_sheet`) with `settings_screen` reachable via the gear icon in the top bar.

## Notifications

Two distinct mechanisms exist here, don't conflate them:

1. **Foreground polling** (`AppState`, always on while signed in) just keeps the visible friends list current. It used to *also* fire a local notification when it detected a friend transition to available — that was removed because it only worked while the app was open, and was genuinely broken (looked "fixed" in early testing purely because the app happened to stay foregrounded during that test).
2. **Real push** (Firebase Cloud Messaging) is now the only notification trigger. The backend (`hangout-server/tools/fcm.ts` + the `/me/availability` handler in `api.ts`) sends a push via FCM's HTTP v1 API whenever a user flips available, to every accepted friend with notifications on for them — using their custom `availabilityMessage` if they've set one in Settings, else a default line. This is what actually needs to work for the feature to be useful, since people mostly aren't staring at the app.

`NotificationService.init()` is deliberately **not** awaited before `runApp()` in `main.dart` — awaiting it there once caused the app to hang forever on Android's native icon splash screen if the notification-permission prompt was ever slow to resolve. It's fire-and-forget after `runApp()` instead. Anything that depends on Firebase being ready (`getToken()`, `onTokenRefresh`) guards on an internal `_firebaseReady` flag rather than assuming `init()` already ran — `AppState._registerPushTokenFromDevice()` explicitly re-`await`s `init()` (idempotent) before touching either, since main()'s call is fire-and-forget and might not have finished yet.

iOS push isn't set up (no `GoogleService-Info.plist`, no APNs key — needs a paid Apple Developer account, which doesn't exist yet). `Firebase.initializeApp()` is wrapped in try/catch specifically so this fails quietly on iOS instead of crashing; local notifications and everything else still work fine there, there's just no remote push yet.

Availability pushes carry the sender's profile picture (`notification.image` in the FCM payload, an absolute URL built from the backend's `PUBLIC_BASE_URL`). Backgrounded/killed, Android renders that itself as a big picture. Foregrounded, the notification is built in `_showForegroundMessage`, which downloads the image and attaches it as a `largeIcon` instead — so the same push looks slightly different depending on app state, by design.

## Profile pictures

Stored server-side (see the hangout-server `CLAUDE.md`), referenced everywhere in the API as a **server-relative** path like `/avatars/<uuid>.jpg`. `ApiClient.absoluteUrl()` resolves it against whichever backend the build points at, so a local backend serves its own uploads instead of falling back to production. `FriendAvatar` is the only widget that renders one — it does the resolving itself and falls back to the person's initial when there's no picture or the fetch fails, so callers just pass `avatarUrl` straight through.

Uploading (`settings_screen.dart`) goes `image_picker` → `image_cropper` (square, circular overlay to match how it's rendered) → `PUT /me/avatar`, capped at 512px and JPEG-compressed **on the device** — the backend does no image processing, it only validates. `image_cropper` needs the `com.yalantis.ucrop.UCropActivity` entry in `AndroidManifest.xml`; the crop step crashes at runtime without it.

## Branding assets

`assets/branding/`:
- `app_icon.png` — the master for `flutter_launcher_icons`: just the gradient "h" glyph on a transparent square, no card/background baked in (platforms apply their own icon masking, and a busy background looks wrong once masked — this bit us once, ask before redoing it differently). iOS icons can't have an alpha channel (App Store rejects them), so `pubspec.yaml`'s `flutter_launcher_icons:` config sets `remove_alpha_ios: true` + `background_color_ios: "#07092a"` to flatten it onto the brand navy for iOS specifically; Android keeps the transparent version.
- `logo.png` — the full lockup (icon + "hangout" wordmark + tagline, dark navy card, kept intact) used in-app (sign-in screen) and is also copied as-is to `hangout-server/public/logo.png` for the download page. Only this file is declared in `pubspec.yaml`'s `assets:` — other files in this folder (SVG source, larger composite) are intentionally *not* bundled into the app.

After replacing either source image: re-run `dart run flutter_launcher_icons`, and if `logo.png` changed, re-copy it (and regenerate a favicon from the 1024×1024 iOS icon output) into `hangout-server/public/`.

## Signing & platform config

Bundle id / applicationId: **`com.msouthwick.hangout`** on both platforms (renamed early on from the Flutter template's default `com.example.*` — deliberately mismatched camelCase-vs-underscore between iOS/Android is now fixed too).

- **Android release signing**: `android/key.properties` (gitignored) + `android/upload-keystore.jks` (gitignored) — a real upload key, separate from the Flutter debug keystore. **Debug and release builds have different signing certificates and therefore different SHA-1s.** Google Sign-In on Android checks package name + SHA-1 against a registered Android OAuth client in Google Cloud Console — the debug SHA-1 and the release SHA-1 are registered as *two separate* Android clients there. If Google Sign-In ever starts failing on a release build specifically (but works in debug), a mismatched/missing SHA-1 registration for the *release* key is the first thing to check (`apksigner verify --print-certs <apk>` to get the actual signing cert's SHA-1).
- **Google Sign-In on iOS**: `ios/Runner/Info.plist` has `GIDClientID` (an iOS-type OAuth client) and `GIDServerClientID` (the same web client id as `kGoogleServerClientId` in Dart) plus a matching `CFBundleURLSchemes` reversed-client-id entry. Android needs no equivalent Dart-side client id — only the Google Cloud Console registration (package name + SHA-1) matters there.
- **Firebase/FCM**: `android/app/google-services.json` (gitignored — re-download from Firebase console if missing; project is `my-project-1549944484567`) plus the `com.google.gms.google-services` Gradle plugin (`android/settings.gradle.kts` + `android/app/build.gradle.kts`). The matching server-side secret (`secrets/firebase-adminsdk.json`) lives in the **hangout-server** repo, not here.

## Distribution

No App Store / Play Store listing yet. Current install path is a direct APK download from https://hangout.msouthwick.com/ (built via `flutter build apk --release`, then `scp`'d to `hangout-server`'s bind-mounted `public/` folder — see that repo's `CLAUDE.md` for the deploy mechanics). iOS has only ever been tested on the simulator; there's no real-device iOS build or TestFlight distribution set up.

Before shipping a new APK: `unzip -t <apk>` (zip integrity) and `apksigner verify --print-certs <apk>` (confirms release signing) — both caught real problems once (a race with a concurrent build, and confirming which key actually signed a build) and take a few seconds.
