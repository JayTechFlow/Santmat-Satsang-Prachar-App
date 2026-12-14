# Project and dependency audit

Snapshot of main at 9a844418, 2026-11-25. This is project memory for future contributors. Recheck the manifests, locks, workflow and Git refs when the revision changes.

## How the system works

- Visitors enter the public React website in `apps/website` for the organisation, services, mobile app, contact and legal pages. The two web apps share identity and URL settings in `shared/siteConfig.ts`.
- Staff enter the React CMS in `apps/web` at `/admin/`. Firebase Auth identifies staff. The CMS manages audio, books, banners, categories, playlists, stuti, notifications and users. Its publishing service validates uploads, stores media, saves Firestore metadata and tracks draft and published states.
- The Flutter client in `apps/mobile` reads published catalogue pages and uses media references for playback. Features include authentication, library, books, satsang, events, donations, search and preferences. Playback reporting feeds backend analytics for the admin dashboard.
- Firebase Functions exposes authentication, provisioning, IAM, profile, search, media, notifications, donations, analytics and reconciliation services. Storage, Firestore and queue triggers process backend events. Database indexes and access rules live alongside Storage rules in `firebase/`.
- The Hosting build assembles the public bundle in `dist/` and admin in `dist/admin/`. Firebase Hosting routes both from one site. The default Firebase domains redirect root traffic to the admin entry. Hosting and Functions each have a predeploy build. The default Firebase project is `santmat-satsang-prachar`.

## What to install

Reading the repository requires only Git. At audit time none of the four node_modules directories or the Flutter package configuration existed. Node, npm, Flutter, Dart, Java, adb and the Firebase CLI were unavailable on this shell's PATH. These observations describe this checkout, not the deployed service.

Run only the commands for the component you intend to work on, from the repository root. npm uses four independent lockfiles. A root install alone does not populate the apps. Use npm ci on a fresh checkout for exact locked versions. A hosting build needs both web installs including build-time dependencies.

| Work | Local prerequisites | Dependency restore |
|---|---|---|
| Public website | Node and npm | `npm --prefix apps/website ci` |
| Admin CMS | Node and npm. Use Node 24 for local web tooling to accommodate the admin lockfile's Node 22.19+ dependencies. | `npm --prefix apps/web ci` |
| Functions | Node 20 and npm to reproduce the declared runtime and CI build | `npm --prefix firebase/functions ci` |
| Firebase CLI and rules tests | Node and npm, plus Java for emulator tests | `npm ci` at root. npm scripts resolve the local CLI. |
| Android | Flutter stable satisfying Flutter >=3.35 and Dart >=3.9.2 <4, Android SDK, JDK 17 as used in CI | `Push-Location apps/mobile`, then `flutter pub get`, then `Pop-Location` |
| iOS build | Flutter on macOS with Xcode | Restore the same mobile pubspec and lockfile |

## Direct library inventory

Ranges below are manifest declarations. Exact resolved package versions and transitive dependencies live in each component's lockfile. Build tools appear under the dependency group chosen by each manifest.

### santmat-satsang-prachar

- devDependencies — @firebase/rules-unit-testing ^5.0.2, firebase-tools ^13.35.1

### @santmat/website

- dependencies — @tailwindcss/vite ^4.1.14, @vitejs/plugin-react ^5.0.4, lucide-react ^0.546.0, react ^19.0.1, react-dom ^19.0.1, react-router-dom ^6.30.4
- devDependencies — @types/node ^22.14.0, @types/react ^19.2.18, @types/react-dom ^19.2.4, tailwindcss ^4.1.14, typescript ~5.8.2, vite ^6.2.3, vitest ^4.1.10

### @santmat/web-admin

- dependencies — @tailwindcss/vite ^4.1.14, @vitejs/plugin-react ^5.0.4, firebase ^12.16.0, lucide-react ^0.546.0, react ^19.0.1, react-dom ^19.0.1, react-router-dom ^6.30.4
- devDependencies — @testing-library/jest-dom ^7.0.1, @testing-library/react ^16.3.3, @types/node ^22.14.0, @types/react ^19.2.18, @types/react-dom ^19.2.4, autoprefixer ^10.4.21, jsdom ^30.1.3, tailwindcss ^4.1.14, typescript ~5.8.2, vite ^6.2.3, vitest ^4.1.10

### santmat-functions

- dependencies — firebase-admin ^11.8.0, firebase-functions ^4.3.1
- devDependencies — typescript ^5.0.0, @types/node ^20.0.0, firebase-functions-test ^3.1.0

### Flutter mobile

    dependencies:
      flutter:
        sdk: flutter
      google_fonts: ^6.2.1
      go_router: ^17.2.3
      flutter_riverpod: ^3.3.2
      firebase_core: ^4.12.1
      logger: ^2.7.0
      hive: ^2.2.3
      hive_flutter: ^1.1.0
      shared_preferences: ^2.5.5
      flutter_secure_storage: ^10.3.1
      connectivity_plus: ^7.3.1
      intl: 0.20.2
      flutter_localizations:
        sdk: flutter
      firebase_auth: ^6.5.6
      google_sign_in: ^7.2.0
      cloud_firestore: ^6.7.1
      firebase_storage: ^13.4.5
      firebase_messaging: ^16.4.3
      firebase_analytics: ^12.4.5
      firebase_crashlytics: ^5.2.6
      firebase_remote_config: ^6.5.5
      cloud_functions: ^6.3.5
      firebase_app_check: ^0.4.5+2
      path_provider: ^2.1.5
      crypto: ^3.0.7
      cached_network_image: ^3.4.1
      just_audio: ^0.10.6
      just_audio_background: ^0.0.1-beta.17
      share_plus: ^12.0.2
      permission_handler: ^11.3.1
      image_picker: ^1.2.2
      image: ^4.3.0
    dev_dependencies:
      flutter_test:
        sdk: flutter
      integration_test:
        sdk: flutter
      flutter_lints: ^5.0.0

## Git and production findings

- Local main and the cached origin/main both pointed to 9a844418. The checkout had 43 reachable commits and no other cached branch tips. Remote state and deployed revision require independent verification.
- Recent history moved from repository cleanup (706d713b) and canonical docs (e4c59860) to the admin redesign (2b48c2e5), mobile catalogue ordering and pagination (4eb37b18), then public pages and hosting (9a844418). Earlier commits added analytics reporting and removed Daily Suvichar. Review that sequence before restoring old features.
- The production workflow runs on pushes to main and release/* and pull requests into main. Flutter formatting, analysis and tests precede Android APK/AAB, unsigned iOS and Functions builds. The workflow contains no deploy step. It also omits web type checks, web tests, the unified Hosting build, Functions tests and Firebase rules tests.
- The Functions test script invokes Node's experimental TypeScript stripping flag. Its declared Node 20 runtime cannot run that command. A successful CI TypeScript build therefore leaves Functions test execution unresolved.
- Android Gradle falls back to debug signing when key.properties is absent. CI does not configure a release keystore. Verify the signing certificate separately before treating an APK or bundle as store-ready.
- Local verification entry points after dependency restore are npm run lint, npm test, npm run build:hosting, npm run build:functions and npm run test:security at root, plus flutter analyze and flutter test inside apps/mobile. Review environment selection before running mobile integration tests named real_backend or real_firebase.
- This was a static repository audit. Build, test, dependency advisories, live Firebase configuration, release signing and store publication were not verified. No package changes or production operations were performed.

## December 7, 2026 handover update

Use this project context in later sessions. The owner prefers updates that lead with the current task, evidence and decisions. Skip repeated project introductions. Preserve local work, verify the remote and branch before Git operations, and commit or push only with explicit authorization.

- GitHub main and local HEAD both resolved to f194a3bc4eb315fa210b714080735ccde306d6b1. The working tree included additional mobile and Hosting changes. This inventory itself was untracked.
- Firebase confirmed both configured sites exist and have live releases from November 30. The custom domain santmatsatsangparchar.in still had active hosting and ownership on santmat-satsang-prachar. The separate santmat-satsang-prachar-public site listed zero custom domains. Recheck this association before migration.
- The custom domain and public default site served the public entry over HTTPS. The existing site's root also served public HTML, and its /admin/ path served the Admin entry. Protect both original Firebase domains and the Admin deployment. A public release uses only hosting:public.
- Local Flutter 3.35.7 and Dart 3.9.2 are installed with JDK 17 and Android API 36. The working pubspec declares 1.0.0+2. Wrapper files and local signing configuration exist. An existing AAB passed jarsigner verification with warnings. Its SHA-256 is 5C5FE00FD5C815E4FFD9716FEDC31A348A44EF5C4AFB591FB2DA6179C8969201. Verify its provenance, signer against Play Console, bundle structure and device behavior before release.
- Flutter analysis passed, as did 805 Flutter tests, 280 Admin tests, 23 website tests and both web TypeScript checks. Functions tests stopped at compilation because the Functions dependency directory and local compiler were missing. Rules emulator and device integration results remain open.
- The shared package ID still differs from the Gradle application ID and appears on public pages. Preserve the four canonical bhajan labels, the all-items sentinel, the legacy spelling alias and access to unclassified tracks. Production catalogue totals require a fresh count.

## December 7, 2026 Google Play mobile review

- The owner requested a mobile-only policy and physical-device pass. At inspection, `apps/mobile/assets/icon/ssb_launcher.png` did not exist and `adb devices -l` listed no devices. The owner replied that the logo would be placed after the other steps. Launcher icon generation, installation, live taps and logcat verification therefore remain pending. The existing mipmap icon was visually confirmed to be the default Flutter mark.
- The Android launcher label now reads `Santmat Bhajan`. Google Sign-In initialization explicitly uses the Web OAuth client from `google-services.json` (client type 3). The two Android OAuth SHA-1 entries in that file are `13934784293bd8dbd54e9b0adb95eb1fb671d807` and `99ca5b4d46c398fcd14c8638628db37026d70593`. Match Play App Signing fingerprints in Firebase Console before a new bundle. The current file alone cannot establish that either SHA-1 belongs to Play.
- Login maps Google failures, including cancellation, to user-facing retry text without exposing exception internals. The button guards overlapping attempts and resumes after failure. The secondary control routes to registration; current source has no guest or “Complete later” route. Focused tests cover loading and retry, redaction, and secondary navigation.
- Profile Privacy Policy and Terms entries now launch their HTTPS pages. Account Settings retains the in-app deletion action, offers an account-deletion information link, and reports deletion failures without falsely logging out. The Auth deletion trigger in Functions contains user-data cleanup logic, but its deployed status was not verified. Privacy, Terms and account-deletion URLs each returned HTTP 200.
- A source scan found two empty book-detail app bar actions, which were removed. Camera permission is used by profile image capture; wake lock and media foreground permissions support background audio. Existing Firebase and Google Play Services R8 keep rules are present, and an AndroidX Credential Manager keep rule was added. Broad live-screen acceptance remains pending a connected phone.
- `flutter analyze --no-pub` completed with exit 0 and zero issues. `flutter test --no-pub --reporter expanded` completed with exit 0 and 807 passing tests. The focused login file completed with four passing tests. No release artifact was built. The working app version remains `1.0.0+2`; increase its version code for the next Play upload after the logo and Play signing configuration are verified.

## December 8, 2026 mobile bundle verification

- The owner explicitly deferred the missing SSB image and requested steps 2 through 6. Android launcher resources therefore still contain the default Flutter icon. This AAB is a verification artifact and does not resolve the icon-related Play rejection.
- `google-services.json` has a type-3 Web OAuth client matching `serverClientId` in the mobile data source. Its Android SHA-1 entries are `13934784293bd8dbd54e9b0adb95eb1fb671d807` and `99ca5b4d46c398fcd14c8638628db37026d70593`. Play App Signing fingerprint ownership remains to be checked in Firebase Console.
- Mobile version was raised to `1.0.0+3`. `flutter analyze` exited 0 with zero issues. `flutter test --no-pub --reporter expanded` exited 0 with 807 tests passed.
- `flutter clean` exited 0. The subsequent `flutter build appbundle --release` exited 0 and created `apps/mobile/build/app/outputs/bundle/release/app-release.aab`, 55,630,991 bytes. AAB SHA-256 is `7761F03D0F3245B297BDD2E33E204B9EF3E215F43B77174EC389BED95A146125`. `jarsigner -verify` reported `jar verified`. Signer certificate SHA-256 is `AD:56:BB:AB:2D:9B:BC:16:EA:E2:DB:B2:A5:BC:CA:CC:0F:45:5A:14:AA:FA:A0:6A:95:64:67:D9:28:DF:0C:0A`.
- `adb devices -l` listed no device or emulator, so installation, launcher inspection, login flow and logcat checks were not performed. The build printed a Kotlin metadata compatibility diagnostic, but Gradle finished successfully. The remaining release gates are the official icon, Play App Signing fingerprint check, and physical-device acceptance.

## Portrait launcher and listing icon verification

- The owner selected the portrait image as the Android launcher and Play listing artwork. The supplied 1254×1254 PNG was copied to `apps/mobile/assets/icon/ssb_launcher.png`. `flutter_launcher_icons` generated all five legacy density icons, five adaptive foreground density images, adaptive icon XML and background color resources. The listing upload file `apps/mobile/assets/icon/play_store_icon_512.png` is a proportional 512×512 PNG of the same source, 701,982 bytes.
- The intermittent `service_locator_registrations_test.dart` failure came from constructing `NetworkMonitorService`, whose asynchronous connectivity check reached a native method channel after the test completed. That test now overrides `ConnectivityService` with an in-memory implementation and disposes its container. The isolated test passed, then the full suite passed with 807 tests.
- `flutter analyze --no-pub` exited 0 with zero issues. `flutter test --no-pub --reporter expanded` exited 0 with 807 passing tests. `flutter clean` exited 0. `flutter build appbundle --release` exited 0 for version `1.0.0+3` and produced `apps/mobile/build/app/outputs/bundle/release/app-release.aab`, 56,430,940 bytes. AAB SHA-256 is `04B28569E350682CF0C8498492169B9BF098D6C4C845A43B46E970C53C01675C`. `jarsigner -verify` reported `jar verified`. Signer SHA-256 is `AD:56:BB:AB:2D:9B:BC:16:EA:E2:DB:B2:A5:BC:CA:CC:0F:45:5A:14:AA:FA:A0:6A:95:64:67:D9:28:DF:0C:0A`.
- No Play upload or device acceptance was performed in this pass. Play App Signing fingerprints and the final store listing artwork still require confirmation in Play Console. Gradle printed a Kotlin/Firebase metadata compatibility diagnostic but the release build exited successfully.

## December 9, 2026 release APK for manual device testing

- `flutter build apk --release --no-pub` exited 0 and created `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`, 68,060,583 bytes. APK SHA-256 is `B970BEC666C030851E09C48657413299A6F21ECAB4AB7703DBF90D5078556643`. Android `apksigner verify` exited 0. Signer certificate SHA-256 matches the release AAB at `AD:56:BB:AB:2D:9B:BC:16:EA:E2:DB:B2:A5:BC:CA:CC:0F:45:5A:14:AA:FA:A0:6A:95:64:67:D9:28:DF:0C:0A`.
- Android `aapt dump badging` reported package `com.santmat.santmat_satsang_prachar`, versionCode 3, versionName 1.0.0, and application label `Santmat Bhajan`. `adb devices -l` listed no connected device, so on-device icon, login and playback acceptance remain pending.
- The local repository was switched from `main` to new branch `release/play-resubmission-v1.0.0-3`. No commit or push was made. Existing uncommitted mobile and Hosting changes remain in the working tree. GitHub `main` still resolved to `f194a3bc4eb315fa210b714080735ccde306d6b1` when checked.

## First-time Google sign-in investigation

- The owner reported the user-facing message “Google sign-in was canceled. Please try again” after directly installing `apps/mobile/build/app/outputs/apk/release/app-release.apk`. The earlier Play review captured a plugin exception with code `canceled` and detail `[16] Account reauth failed`. The installed release APK's signer SHA-1 `5cc0ca545136deda44e3d13d996a275b94c9d6dc` was absent from the Firebase Android app at inspection.
- Registered that APK signer SHA-1 and signer SHA-256 `ad56bbab2d9bbc16eae2dbb2a5bccacc0f455a14aafaa06a956467d928df0c0a` on the existing Firebase Android app. Firebase listed both afterward. Refreshed `apps/mobile/android/app/google-services.json` from Firebase CLI and verified its Web OAuth client still matches the explicit mobile `serverClientId`. The Play App Signing distribution certificate remains unverified.
- The login UI now treats a plugin `canceled` code with a nonempty platform failure description as a sign-in failure. A user-canceled prompt with no description keeps the cancellation message. The focused test passed with five tests, `flutter analyze --no-pub` exited 0 with no issues, and the full Flutter suite passed 808 tests.

## December 9, 2026 Mobile ↔ Admin sync fixes & release artifacts

- Verified `firebase/firestore.rules` on `users/{userId}`: `create` and `update` by the owner allow `photoUrl`, `photoURL`, and `lastLogin`, while `lastActiveAt` remains restricted from client updates (updated server-side by the `analytics-touchActiveUser` Cloud Function).
- Updated `apps/mobile/lib/features/authentication/data/repositories/auth_repository_impl.dart`: `registerUserProfile` writes both `photoUrl` and `photoURL` along with `lastLogin: FieldValue.serverTimestamp()`; `registerWithPhone` writes `lastLogin: FieldValue.serverTimestamp()`; `signInWithPhone` and `signInWithGoogle` call best-effort `_syncLoginMetadata` to update `lastLogin` on existing `users/{uid}` documents (and sync `photoUrl`/`photoURL` on Google sign-in when `customPhotoUrl` is empty) without blocking login if the document does not yet exist or the write fails.
- Updated `apps/mobile/lib/core/analytics/analytics_heartbeat.dart`: triggers an immediate initial `_ping()` in `initState` (with `try/catch` error handling) in addition to the periodic timer and `AppLifecycleState.resumed` ping.
- Verified `apps/mobile/assets/icon/play_store_icon_512.png` is present as a 512×512 PNG (701,982 bytes, under 1 MB).
- Added/updated unit tests in `apps/mobile/test/analytics/analytics_heartbeat_test.dart` and `apps/mobile/test/features/authentication/data/repositories/auth_repository_impl_test.dart`. `flutter analyze --no-pub` exited 0 with no issues, and `flutter test --no-pub` passed all 816 tests.
- Built release artifacts for version `1.0.0+3`:
  - `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`: 68,060,583 bytes, SHA-256 `284BB8114910B39C85E1E6ECA57079A48895FDE5FDB89918D985C233712821A4`, `apksigner verify` exited 0.
  - `apps/mobile/build/app/outputs/bundle/release/app-release.aab`: 56,429,508 bytes, SHA-256 `018872F6DB7418A38485FE58B447E7201320846AC58D1B7FA45F9C4D2EE61F3A`, `jarsigner -verify` reported `jar verified`.
  - Both artifacts are signed by `CN=Santmat Satsang Prachar, OU=JayTechFlow, O=JayTechFlow, C=IN` (SHA-256 `ad56bbab2d9bbc16eae2dbb2a5bccacc0f455a14aafaa06a956467d928df0c0a`, SHA-1 `5cc0ca545136deda44e3d13d996a275b94c9d6dc`). No commit or push was made.

## December 9, 2026 Public Website package ID fix & `hosting:public` deploy

- Updated `shared/siteConfig.ts`, `apps/website/public/privacy-policy.html`, and `apps/website/src/test/publicSite.test.tsx` to replace `in.santmatsatsangparchar.app` with `com.santmat.santmat_satsang_prachar`.
- Verified `npm --prefix apps/website run lint` (`tsc --noEmit`) exited 0 and `npm --prefix apps/website test` (`vitest run`) passed 2 test files (23 tests).
- Verified `.firebaserc` maps `hosting:public` strictly to `santmat-satsang-prachar-public` and `firebase.json` serves `apps/website/dist`. Built `apps/website/dist` (`index.html`, `assets/index-BgJ4S1z9.css`, `assets/index-C4Cn3PGI.js`).
- Deployed only `hosting:public` via `firebase deploy --only hosting:public --project santmat-satsang-prachar` (7 files deployed to `santmat-satsang-prachar-public`; `hosting:admin` and `apps/web` untouched).
- Playwright verification on `https://santmat-satsang-prachar-public.web.app`: verified `/`, `/about`, `/services`, `/mobile-app`, `/contact`, `/privacy-policy`, `/terms`, `/delete-account`, and `/non-existent-route-404` with 0 console errors, 200 responses on JS/CSS assets, and `com.santmat.santmat_satsang_prachar` rendered on `/mobile-app` and `/privacy-policy`. Read-only checks of `https://santmat-satsang-prachar.web.app/admin/` and `https://santmat-satsang-prachar.firebaseapp.com/admin/` confirmed both resolve to `/admin/login` (`एडमिन पोर्टल — संतमत सत्संग प्रचार (Admin Dashboard)`). No commit or push was made.

## December 9, 2026 Admin & Public Hosting Decoupling

- Decoupled `hosting:admin` (`santmat-satsang-prachar`) and `hosting:public` (`santmat-satsang-prachar-public`) in `firebase.json`, root `package.json` (removed `build:hosting` and `deploy:hosting`, keeping single-target `deploy:admin` and `deploy:public`), and `scripts/build-hosting.mjs` (removed combined `dist/` assembly; verifies independent `apps/website/dist` and `apps/web/dist` builds).
- Updated `apps/web/vite.config.ts` (`base: '/'`), `apps/web/src/app/App.tsx`, `apps/web/src/app/guards/ProtectedRoute.tsx`, `apps/web/src/config/navConfig.ts`, `apps/web/src/app/providers/PermissionContext.tsx`, and internal admin route references so the Admin Dashboard runs natively at `/` (`/login`, `/dashboard`, `/users`, etc.) with legacy `/admin` and `/admin/*` redirecting cleanly to root equivalents.
- Verified `npm run lint` (`tsc --noEmit` on both `apps/website` and `apps/web`) exited 0, `npm run test` passed all 23 website tests (2 files) and all 280 admin tests (25 files), and `node scripts/build-hosting.mjs` verified both independent `dist` directories with zero cross-contamination.
- Deployed `hosting:admin` (`firebase deploy --only hosting:admin --project santmat-satsang-prachar`, 62 files from `apps/web/dist`) and `hosting:public` (`firebase deploy --only hosting:public --project santmat-satsang-prachar`, 7 files from `apps/website/dist`) independently.
- Playwright live verification (0 console errors across all checks):
  - `https://santmat-satsang-prachar.web.app/` and `https://santmat-satsang-prachar.firebaseapp.com/` both load `/login` (`एडमिन पोर्टल — संतमत सत्संग प्रचार (Admin Dashboard)`) directly at root with HTTP 200 on `/assets/index-BfgAqqzq.js` and `/assets/index-NixqJr0L.css` and zero public website content; `/admin` on `santmat-satsang-prachar.web.app` redirects cleanly to `/login`.
  - `https://santmat-satsang-prachar-public.web.app/` and `https://santmat-satsang-prachar-public.firebaseapp.com/` serve only the Public Website, and `https://santmat-satsang-prachar-public.web.app/admin` renders the public 404 fallback (`Page not found`). No commit or push was made.

## December 9, 2026 Google Play Pre-Submission QA Audit (`apps/mobile`)

- **Manifest, Gradle, ProGuard, Icons & App Check:**
  - `AndroidManifest.xml`: `android:label="Santmat Bhajan"`, `android:networkSecurityConfig="@xml/network_security_config"` (`cleartextTrafficPermitted="false"`), `android:exported="true"` properly declared on `.MainActivity`, `AudioService`, and `MediaButtonReceiver`; permissions scoped to `INTERNET`, `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `CAMERA`.
  - `build.gradle.kts` & `proguard-rules.pro`: `applicationId = "com.santmat.santmat_satsang_prachar"`, `minSdk = 24`, `targetSdk = 36`, `compileSdk = 36`, `isMinifyEnabled = true`, `isShrinkResources = true`, release signing enforced via `key.properties`, R8 keep rules for Flutter, Firebase, App Check, GMS, and `androidx.credentials`.
  - Launcher icons: generated `mipmap-*/ic_launcher.png` and `drawable-*/ic_launcher_foreground.png` (`mipmap-anydpi-v26/ic_launcher.xml`) from `ssb_launcher.png`, plus 512×512 PNG `apps/mobile/assets/icon/play_store_icon_512.png` (701,982 bytes).
  - `google-services.json` & App Check: `client_type: 3` Web OAuth client matches `serverClientId`, all 3 Android SHA-1 entries present; `FirebaseAppCheck` activates `AndroidProvider.playIntegrity` in release builds.
- **Error Sanitization & Policy Fixes:**
  - Added `apps/mobile/lib/core/error/user_facing_error.dart` (`formatUserFacingError`) and updated `edit_profile_page.dart`, `account_settings_page.dart`, `profile_image_cropper_dialog.dart`, `profile_image_picker_sheet.dart`, and `profile_image_service.dart` so raw `Exception`/`StateError`/Firebase strings never leak into SnackBars or error states.
  - Verified `https://santmatsatsangparchar.in/privacy-policy`, `/terms`, `/delete-account`, and in-app account deletion in `account_settings_page.dart` and `profile_page.dart`. Zero empty `onPressed`/`onTap` callbacks found.
- **Verification:**
  - `flutter analyze --no-pub`: exited `0` (0 issues).
  - `flutter test --no-pub`: exited `0` (all **821** tests passing, including new White-Box & Black-Box tests in `apps/mobile/test/qa/play_store_pre_submission_qa_test.dart` covering error redaction, 4 canonical bhajan categories + legacy `शाही भजनवाली` alias, and 320×568 @ 1.5x `textScaler` overflow checks).
  - Android `.\gradlew.bat :app:lintVitalRelease`: exited `0` (`BUILD SUCCESSFUL`). (`.\gradlew.bat lintRelease` at root hit an upstream AGP `generateReleaseUnitTestLintModel` failure in `.pub-cache`'s `flutter_plugin_android_lifecycle` subproject, while `:app:lintVitalRelease` passed cleanly.)
  - `adb devices -l` listed no attached device/emulator; physical-device smoke testing remains `MANUAL-ONLY` until a device is connected. No APK/AAB was built in this pass and no commit or push was made.

## December 9, 2026 Final `1.0.0+3` Release App Bundle

- Ran `flutter clean && flutter build appbundle --release` in `apps/mobile` for version `1.0.0+3` (exited 0).
- Verified `apps/mobile/build/app/outputs/bundle/release/app-release.aab`: `56,432,934` bytes (`53.8 MB`), SHA-256 `803C494DB4DB5885ED9592F39EE2F6FC993ACB605E58F199CBB68E5ABEE0EAD3`.
- `jarsigner -verify -verbose -certs` reported `jar verified.`; `keytool -printcert -jarfile` confirmed signer `CN=Santmat Satsang Prachar, OU=JayTechFlow, O=JayTechFlow, C=IN` with SHA-256 `AD:56:BB:AB:2D:9B:BC:16:EA:E2:DB:B2:A5:BC:CA:CC:0F:45:5A:14:AA:FA:A0:6A:95:64:67:D9:28:DF:0C:0A` (SHA-1 `5C:C0:CA:54:51:36:DE:DA:44:E3:D1:3D:99:6A:27:5B:94:C9:D6:DC`). No commit or push was made.
- Rebuilt the release APK after the configuration and UI changes. Both `apps/mobile/build/app/outputs/apk/release/app-release.apk` and the Flutter output copy had SHA-256 `C2E30AE18D3E8756B2879D7A6A323627D1ED372492AC5A24F2A3BE983986C87B`, 68,060,583 bytes. `apksigner verify` exited 0 with the registered signer fingerprints. ADB listed `emulator-5554` as `offline`, so direct sign-in success was not reproduced in this session. Do not claim the login issue resolved until the owner retries the new APK on the phone.

## Phase 1: Mobile Performance & Audio Engine Upgrade (`apps/mobile`)

- **Isolated Playback Position Rebuilds:**
  - Replaced broad `ref.watch(playbackStateProvider)` calls in `MiniPlayer`, `NowPlayingPage`, `AudioHomePage`, `BhajanListPage`, `LatestBhajansSection`, and `StutiVinatiHomePage` with narrow `.select(...)` subscriptions (`currentAudio`, `status`, `isShuffleEnabled`, `isRepeatEnabled`) so 200ms `positionStream` / `bufferedPositionStream` ticks no longer rebuild pages, artwork, or list items.
  - Extracted leaf progress widgets (`_MiniPlayerProgressBar`, `_NowPlayingProgressSection`, `_StutiBottomProgressRow`) and added optional `positionReader` support to `SSPHoldToSeekButton` / `SSPMiniPlayer` so hold-to-seek reads the latest position without rebuilding parent widgets.
- **Smooth Scrubbing & Audio Focus (`audio_session`):**
  - `_NowPlayingProgressSection` and `_StutiBottomProgressRow` maintain local drag state during scrubbing and commit a single `seekTo()` on release.
  - Added `audio_session: ^0.2.4` to `apps/mobile/pubspec.yaml` and wired `AudioSession.instance` (`AudioSessionConfiguration.music()`) in `PlaybackNotifier` to handle phone call / transient interruptions (pause/duck/resume) and `becomingNoisyEventStream` (pause on headphone unplug).
- **Bounded Audio Stream Caching & Next-Track Pre-warming:**
  - Added `apps/mobile/lib/core/player/audio_stream_cache_service.dart` (`AudioStreamCacheService`) using `just_audio`'s `LockCachingAudioSource` with deterministic cache keys and bounded LRU eviction (max 30 files / 150 MB), falling back cleanly to `AudioSource.uri` for local `file://` URIs and web/test environments.
  - Added best-effort `_prewarmNextTrack()` in `PlaybackNotifier` to pre-resolve the next queued track's download and thumbnail URLs.
- **Image Decode & Scroll Optimization:**
  - Added `maxWidthDiskCache` / `maxHeightDiskCache` and fast fade durations in `SSPImage`, passed explicit `300x300` dimensions for `NowPlayingPage` artwork, replaced raw `Image.network` in `HomeBannerCard` with `SSPImage` (`640x360` + static placeholder), and added `RepaintBoundary` to `HomeBannerCard`, `AudioCard`, `BookCard`, and `SSPAudioTile`.
- **Resume Last Played (Local-Only):**
  - Added `apps/mobile/lib/core/player/last_played_store.dart` (`LastPlayedStore`) backed by `SharedPreferences` to persist the last played eligible track and position locally (throttled every 5s during playback, immediate on play/pause/seek, cleared on explicit `stop()`/`clear()`). On cold start, `PlaybackNotifier` restores the track into `PlaybackStatus.paused` so the Mini-Player is ready to resume, and `resume()` lazy-loads and seeks to the saved position.
- **Verification (`apps/mobile`):**
  - Added unit/widget tests in `test/core/player/audio_stream_cache_service_test.dart`, `test/core/player/last_played_store_test.dart`, and `test/features/audio/presentation/widgets/position_rebuild_isolation_test.dart`.
  - `dart format --output=none --set-exit-if-changed .`: exited `0` (525 files, 0 changed).
  - `flutter analyze --no-pub`: exited `0` (0 issues).
  - `flutter test --no-pub`: exited `0` (**831** tests passed). No commit, push, or APK/AAB build was performed.

## Time-to-First-Audio Diagnosis & Fast-Start Fixes (`apps/mobile`)

- **Diagnosed Root Causes:**
  - **Code-side:** `PlaybackNotifier._playInternal` awaited `urlResolver.resolveThumbnailUrl` (which could trigger 1–2 sequential Firebase Storage `getDownloadURL` round-trips for non-HTTP paths) and `await _audioSession?.setActive(true)` before/alongside `setAudioSource` + `play()`, `AudioPlayer()` used ExoPlayer's default 2500ms `bufferForPlaybackDuration` / 5000ms `bufferForPlaybackAfterRebufferDuration`, and `AudioStreamCacheService` called `getTemporaryDirectory()` on every track tap.
  - **Firebase Storage & Media Findings (read-only inspection of `santmat-satsang-prachar.firebasestorage.app`):**
    - Firestore `audio` docs already store direct `https://firebasestorage.googleapis.com/...` URLs for both `audioUrl` and `imageUrl`.
    - Sampled 5 published tracks via `HEAD`: 4 MP3s (`7.57 MB`–`15.1 MB`, `audio/mpeg`, ~128 kbps, `TTFB` `1121ms`–`1681ms`) and 1 uncompressed WAV (`1791099647304_1_GURU_HARI_CHARAN_-__-_Output_-_Stereo_Out.wav`, `65.24 MB` / `68,410,554` bytes for 387s, `audio/wav`, ~1,414 kbps, `TTFB` `659ms`).
    - All 5 objects returned `Cache-Control: private, max-age=0`, preventing edge CDN caching and increasing origin latency on first stream.
- **Implemented Fixes:**
  - Fast-pathed direct `http`/`https` `audioUrl` and `thumbnailUrl` without awaiting `getDownloadURL()`; non-HTTP thumbnail paths warm in the background (`unawaited`) so artwork never blocks playback.
  - Configured `AudioPlayer` with `createFastStartAudioLoadConfiguration()` (`AndroidLoadControl`: `bufferForPlaybackDuration: 600ms`, `bufferForPlaybackAfterRebufferDuration: 1200ms`, `minBufferDuration: 15s`, `maxBufferDuration: 50s`; `DarwinLoadControl`: `preferredForwardBufferDuration: 15s`).
  - Passed `initialPosition` directly to `setAudioSource(...)`, made `_audioSession?.setActive(true)` non-blocking (`unawaited`), memoized the cache directory in `AudioStreamCacheService`, and raised the bounded LRU stream cache cap to **200 MB** (`40` files).
  - Added `kDebugMode`-only `[AudioPerf]` `Stopwatch` logs (`prepared`, `setAudioSource`, `playDispatched`, `timeToFirstAudio`).
- **Verification (`apps/mobile`):**
  - Added `test/core/player/fast_start_playback_test.dart` (3 tests covering fast-start buffer thresholds, 200 MB cache cap, and non-blocking URL resolution).
  - `dart format --output=none --set-exit-if-changed .`: exited `0` (526 files, 0 changed).
  - `flutter analyze --no-pub`: exited `0` (0 issues).
  - `flutter test --no-pub`: exited `0` (**834** tests passed). No commit, push, or APK/AAB build was performed.

## Storage CDN (`Cache-Control`), `.wav` Audit & Phase 2 Player UX

- **Firebase Storage CDN & `.wav` Status:**
  - Updated `apps/web/src/services/storage/storageService.ts` (`uploadBytesResumable`) so all future Admin uploads set `{ cacheControl: 'public, max-age=31536000', contentType: file.type }`.
  - Verified `npm --prefix apps/web run lint` (`tsc --noEmit`) exited `0` and `npm --prefix apps/web test` (`vitest run`) passed all **25 test files (280 tests)**.
  - Existing Storage object metadata migration (`50/50` audio + `50/50` thumbnails currently `max-age=0, private`) was **blocked** in this environment because `gcloud`, `gsutil`, `GOOGLE_APPLICATION_CREDENTIALS`/ADC, and `firebase-admin` in `node_modules` are absent, and `firebase` CLI (`15.37.0`) has no Storage metadata update command.
  - Heavy `.wav` transcoding (`3` files: `81.4 MB`, `81.01 MB`, `65.24 MB`) was **skipped** cleanly because `ffmpeg` is not installed on this machine; all original `.wav` files remain untouched.
- **Phase 2 Player UX (`apps/mobile`):**
  - Added `apps/mobile/lib/features/audio/presentation/providers/sleep_timer_provider.dart` (`SleepTimerNotifier`: `Off`, `15/30/45/60 min`, `End of track` wired into `PlaybackNotifier._handleTrackCompleted()`).
  - Added `playbackSpeedProvider`, `queueRevisionProvider`, `PlaybackNotifier.setSpeed(...)` (`0.75x`, `1.0x`, `1.25x`, `1.5x`, `2.0x`), and `PlaybackNotifier.removeFromQueue(...)` in `audio_providers.dart`.
  - Updated `NowPlayingPage` with a subtle devotional gradient backdrop, isolated `_PlayerUtilityRow` (Sleep Timer, Speed, and Up Next Queue pills + modal bottom sheets), and `320x568` @ `1.5x` `textScaler` overflow fixes (`FittedBox` on primary controls row, `Flexible` on header rows, `SingleChildScrollView` in modal sheets).
- **Verification (`apps/mobile`):**
  - Added `test/features/audio/presentation/widgets/phase2_player_ux_test.dart` (5 tests covering Sleep Timer countdown/end-of-track, speed clamping, queue removal, and `320x568` @ `1.5x` `textScaler` zero-overflow rendering).
  - `dart format --output=none --set-exit-if-changed .`: exited `0` (528 files, 0 changed).
  - `flutter analyze --no-pub`: exited `0` (0 issues).
  - `flutter test --no-pub`: exited `0` (**839** tests passed). No commit, push, deploy, or APK/AAB build was performed.
