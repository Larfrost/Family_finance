# Android build plan

## Current milestone: reproducible debug APK

The Android wrapper uses Capacitor 9 and Node.js 24 and packages the existing web application. The current workflow targets Android 17 (API 37). The website remains the source of truth; the build copies the current app shell into www/ and creates a native Android project in CI.

### Build a test APK

1. Open the repository on GitHub.
2. Select Actions → Build Android debug APK.
3. Choose Run workflow (or wait for a push that changes one of the watched files).
4. Open the completed workflow run and download the family-finance-android-debug artifact.
5. Extract the ZIP and install app-debug.apk on an Android test phone. Android may ask to allow installation from the browser/file manager.

The workflow currently creates a fresh Capacitor Android project during each run. The generated android/ directory is not yet committed. This is a debug build for private testing, not a signed Google Play release.

## Known items before public release

- Configure Android App Links / a verified HTTPS callback for Supabase email confirmation. Current email confirmation still redirects to the GitHub Pages website; the user can then sign in inside the app, but seamless return to the native app is not yet configured.
- Add native secure session storage and review Supabase auth persistence for the Android WebView.
- Add app icon assets in Android densities, splash screen, back-button behavior, keyboard/edge-to-edge checks, offline state and deep-link tests.
- Generate a release signing key outside the repository. Store signing material only in protected GitHub Actions secrets; never commit keystores or passwords.
- Build a signed AAB and test internal distribution before Google Play submission.
- Review Google Play Data safety, privacy policy, account deletion, and financial-data disclosures.

## Security boundary

The current wrapper does not add bank access. The existing Supabase publishable/anon client key is not a server secret. Bank credentials, provider client secrets, refresh tokens, and encryption keys must never be embedded in the APK, HTML, JavaScript, or Git repository.
