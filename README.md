# MedAIx-iOS

Native **SwiftUI (iOS 17+, Swift 6)** iOS client for [MedAIx](https://github.com/tahasync/MedAIx), built and packaged with [`xtool`](https://xtool.sh).

MedAIx helps patients review photographed or PDF lab reports in plain language,
track numeric biomarker trends across reports, and log daily wellness habits in
one account-scoped flow. This release achieves full Sprint 6 parity with the
MedAIx backend and Flutter app.

> **iOS version:** `1.0.0+1` — release tag `v1.0.0`.
> See [`release-notes/v1.0.0.md`](release-notes/v1.0.0.md),
> [`CHANGELOG.md`](CHANGELOG.md), and
> [GitHub Releases](https://github.com/tahasync/MedAIx-iOS/releases).

## Live Backend

| | |
|---|---|
| API | <https://medaix.onrender.com> |
| Health | <https://medaix.onrender.com/health> — returns a minimal liveness status |
| Backend repo | [tahasync/MedAIx](https://github.com/tahasync/MedAIx) |

## Stack

| Layer | Choice |
|---|---|
| UI | SwiftUI (iOS 17+, Swift 6 strict concurrency) |
| Charts | Swift Charts (`import Charts`) |
| Build & Packaging | Swift Package Manager + `xtool` (no Xcode project required on Linux) |
| Auth | Zero-dependency Firebase Auth REST API + iOS Keychain (Email/Password, Sign in with Apple, Google OAuth 2.0 + PKCE `S256`) |
| Networking | `URLSession` with Render cold-start 502/503 retries, idempotent multipart upload, and `NWPathMonitor` offline detection |
| CI/CD | GitHub Actions (`macos-latest`) producing unsigned `.ipa` artifacts & GitHub Releases |

## Features

- **Design System**: Exact Ink & Paper Light/Dark palette, Soft Clay surfaces (zero blur), plum-tinted AI cards, bundled Figtree typography, Dynamic Type support, Reduce Motion support, and floating pill navigation.
- **Authentication & Onboarding**: Email/Password with email verification, Sign in with Apple (`AuthenticationServices` + SHA-256 nonce), pure-Swift Google Sign-In (`ASWebAuthenticationSession` + PKCE), Demo Mode for instant offline testing, and 3-step profile/health onboarding.
- **Home Dashboard**: Time-of-day greeting, attention/insight Bento card, quick actions, daily habit score bar (pauses on fasting days), and latest report card.
- **Reports & Upload**: Search and filter chips (`All`, `Needs attention`, `Last 30 days`), Camera scan with pre-permission explainer, `PhotosPicker`, `.fileImporter` (JPG/PNG/PDF), multi-phase upload/OCR/simplification progress, client-side lab value parser, and Plain Words vs. Original Text toggle.
- **Trends**: Overview of abnormal and tracked markers plus interactive Swift Charts with shaded normal reference ranges and date scrubbing.
- **Offline-First Wellness**: Daily habit score ring, 7-day ring strip, Water/Steps/Movement/Check-in/Sleep logging with outbox sync, 5-second undo toast, and Fasting mode with time-of-day water buckets.
- **Profile & Settings**: Profile read/edit, theme & haptics toggles, local API URL / Firebase Web API Key / Google iOS Client ID overrides, health-data wipe (`DELETE /profile`), and account deletion (`DELETE /account` with password reauthentication).

## Layout

```text
.
├── Package.swift                 SwiftPM manifest (iOS 17+, bundled Resources)
├── xtool.yml                     xtool app bundle & icon configuration
├── Info.plist                    App version, permissions, and empty secret placeholders
├── AGENTS.md                     Repository rules (default API URL, no secrets in git)
├── Sources/MedAIx_iOS/
│   ├── App/                      App entry, AppConfig, AppContainer, AppRouter, AppShellView
│   ├── DesignSystem/             Ink & Paper colors, Soft Clay/AI surfaces, Figtree, components
│   ├── Core/                     Networking, Keychain/Firebase/Apple/Google auth, offline stores
│   ├── Models/                   Wire DTOs and domain models
│   ├── Repositories/             Live API repos, LabValueParser, and Demo/Fake repos
│   ├── Features/                 Auth, Onboarding, Home, Reports, Trends, Wellness, Profile, Settings
│   └── Resources/                Bundled Figtree TTFs and brand assets
├── release-notes/                Versioned user-facing notes published with GitHub Releases
├── CHANGELOG.md                  Version history
└── .github/workflows/
    └── ios-build.yml             macOS CI: builds unsigned .ipa and publishes v* releases
```

## Getting started (Local Development with `xtool`)

### Prerequisites

- Swift 6 toolchain and [`xtool`](https://xtool.sh) installed (Linux or macOS).
- An iPhone connected via USB (for `xtool dev`) or local build verification via `xtool dev build`.

### Build & Run

```bash
git clone https://github.com/tahasync/MedAIx-iOS.git
cd MedAIx-iOS

# Verify iOS compilation
xtool dev build

# Build, sign with your Apple ID, and deploy to a connected iPhone
xtool dev
```

### Testing Modes

1. **Demo Mode (No Keys Required)**: Tap **Open Demo Mode** on the Sign In screen to explore sample reports, Swift Charts trends, and offline wellness tracking immediately.
2. **Live Backend (`https://medaix.onrender.com`)**: For local Firebase setup, copy the existing app's `GoogleService-Info.plist` to `Sources/MedAIx_iOS/Resources/GoogleService-Info.plist`. The app reads its Firebase API key and Google iOS client ID from that ignored local file. You can still override either value in the Sign In gear or **More → Backend & Firebase config**, and override the API Base URL (e.g. `http://localhost:8000`) for local API development.

> Never commit real Firebase API keys, `GoogleService-Info.plist`, `.env`, or `Secrets.swift` to the repository. Tracked files only contain empty placeholders.

## Installing `.ipa` Releases (Sideloading)

Prebuilt unsigned `.ipa` files are attached to each tag on the [GitHub Releases](https://github.com/tahasync/MedAIx-iOS/releases) page (and uploaded as workflow artifacts on pushes to `main`).

To install an unsigned `.ipa` on your iPhone:
1. Download `MedAIx-vX.Y.Z-unsigned.ipa` from [Releases](https://github.com/tahasync/MedAIx-iOS/releases) or the latest workflow run.
2. Sign and install it with **SideStore**, **AltStore**, **Sideloadly**, or `xtool install`.
3. On iOS, trust your developer certificate under **Settings → General → VPN & Device Management**.

## CI/CD & Releases

Pushing to `main` runs `.github/workflows/ios-build.yml` on `macos-latest`, injects repository secrets/variables into `Info.plist` at build time, builds a release unsigned `.ipa`, and uploads it as a GitHub Actions artifact.

For each versioned release:
1. Bump `CFBundleShortVersionString` and `CFBundleVersion` in `Info.plist`.
2. Add matching user-facing notes at `release-notes/vX.Y.Z.md`.
3. Update `CHANGELOG.md` and this `README.md`.
4. Tag and push `vX.Y.Z` — the workflow verifies the tag matches `Info.plist` and `release-notes/vX.Y.Z.md` exists, then publishes the `.ipa` to GitHub Releases.

| Secret / Variable | Type | Purpose |
|---|---|---|
| `FIREBASE_WEB_API_KEY` | Secret | Injected into `Info.plist` (`MedAIxFirebaseAPIKey`) at build time |
| `GOOGLE_IOS_CLIENT_ID` | Secret (optional) | Injected into `Info.plist` (`GOOGLE_IOS_CLIENT_ID` + reversed URL scheme) |
| `API_BASE_URL` | Variable | Overrides default `https://medaix.onrender.com` if set |
