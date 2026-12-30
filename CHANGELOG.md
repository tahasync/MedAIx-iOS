# Changelog

## 1.1.0 — 2026-12-30

- Upgrade `MedAIx-iOS` to full API and feature parity with
  [MedAIx v0.2.6](https://github.com/tahasync/MedAIx/releases/tag/v0.2.6).
- Add **Medications & Vision label scanning** (`MedsListView`, `ScanLabelView`,
  `LocalMedsRepository` with persisted schedules, interaction checks, and
  on-device `Vision` OCR).
- Add **Doctor Match & time-limited sharing** (`DoctorView`, `ShareView` with
  QR code, countdown timer, native `ShareLink`, revocation, and read-only
  `DoctorPortalView`).
- Add **Records Gallery** (`GalleryView`) with search, filter chips, previews,
  and links to reports and medications.
- Add **Local Reminders** (`ReminderScheduler` using `UNUserNotificationCenter`
  with fasting-aware hydration schedules and `RemindersView`).
- Upgrade **Reports & Trends** with `ExplainabilityCardView`, `RangeGaugeBar`,
  standardized `LabSeverity` mapping, explainability DTOs (`matched_terms`,
  `reasoning_factors`, `data_provenance`), and report renaming
  (`PATCH /reports/{id}`).
- Add **Apple HealthKit foreground sync** (`HealthKitRepository`,
  `HealthKitForegroundSync`) connected to `/wellness/imported-steps/{day}`,
  `/wellness/imported-sleep/{day}`, and `/wellness/imported-health`, plus
  `WellnessWidgetSnapshotStore`.
- Complete **Profile parity** (`dateOfBirth`, `sexAtBirth`, conditional
  pregnancy/prostate fields, `firstGoal`, Metric/Imperial live conversion, and
  consent re-acceptance after data deletion).
- Add **FeatureFlags** (Sprint 7 + preview flags), **In-App Update Checker**
  (`UpdateCheckerService`, `UpdatePromptView`), `StatusBannerView`,
  `SlowOperationHintView`, and experimental screening DTOs/repository.
- Exclude `Resources/Brand/Assets.xcassets` from Linux SwiftPM resource
  processing in `Package.swift` (keeping the asset catalog intact for
  `xtool.yml` and Xcode) so `xtool dev build` passes cleanly on Linux.

See [`release-notes/v1.1.0.md`](release-notes/v1.1.0.md) for the user-facing
release notes.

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
