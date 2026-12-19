# Changelog

## 1.0.0 — 2026-12-19

- Initial native SwiftUI (iOS 17+, Swift 6) release of MedAIx built with `xtool`,
  achieving Sprint 6 feature parity with [tahasync/MedAIx](https://github.com/tahasync/MedAIx).
- Implement the Ink & Paper light/dark design system, Soft Clay elevation
  surfaces, AI plum-tinted surfaces, bundled Figtree typography, and floating
  pill navigation.
- Add zero-dependency Firebase Authentication via REST + iOS Keychain supporting
  Email/Password (with email verification), Sign in with Apple
  (`AuthenticationServices` + SHA-256 nonce), pure-Swift Google Sign-In
  (`ASWebAuthenticationSession` + OAuth 2.0 PKCE `S256`), and an offline Demo Mode.
- Connect all Sprint 6 API flows (`https://medaix.onrender.com`): 3-step
  onboarding, Home Bento dashboard, lab report scanning/upload (Camera, Photos,
  PDF/Files) with client-side lab value parsing, interactive Swift Charts
  trends, offline-first Wellness tracking with 5-second undo and Fasting mode,
  profile editing, and account/health-data deletion.
- Add macOS GitHub Actions CI (`.github/workflows/ios-build.yml`) to build
  unsigned `.ipa` artifacts and publish tagged GitHub Releases.

See [`release-notes/v1.0.0.md`](release-notes/v1.0.0.md) for the user-facing
release notes.
