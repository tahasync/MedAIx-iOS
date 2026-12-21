# MedAIx Brand Identity & iOS Implementation Guidelines

**Version:** 2027.1  
**Platform:** iOS / Swift / Xcode (`Assets.xcassets`)  
**Brand spelling:** `MedAIx` (exact casing required across UI, `Info.plist`, and App Store Connect metadata)  
**Tagline:** AI Healthcare for a More Connected, Personalized Health Journey

## 1. Visual system

### Design style

Use flat 2D vector geometry with precision-balanced over-under intersections. Avoid drop shadows, gradients, bevels, and artificial 3D lighting in brand artwork.

### Primary symbol

The mark combines a vertical Deep Navy loop (`#182346`) and a horizontal infinity-style Lavender loop (`#E6B8DC`). Optical negative spaces and balanced ribbon widths should remain crisp at 24 pt and 32 pt Spotlight, Settings, and notification icon sizes.

### Typography

Use a clean geometric sans-serif for the MedAIx wordmark, with optical kerning between `d`, `A`, `I`, and `x`.

## 2. iOS color tokens

| Token | Asset catalog name | Hex | RGB | Usage |
| --- | --- | --- | --- | --- |
| Deep Navy | `MedAIxNavy` | `#182346` | `24, 35, 70` | Primary brand color, app icon canvas, light-mode wordmark |
| Lavender | `MedAIxLavender` | `#E6B8DC` | `230, 184, 220` | Secondary accent, ribbon loop, dark-mode highlights |
| Pure White | `MedAIxWhite` | `#FFFFFF` | `255, 255, 255` | Dark-mode wordmark, iOS 18+ tinted monochrome symbol |
| Off-White Surface | `MedAIxSurfaceLight` | `#F7F5FA` | `247, 245, 250` | Light-mode card and header surfaces |

## 3. Asset manifest

The supplied archive contains these iOS and brand resources:

- `iOS/MedAIx.appiconset/AppIcon-1024.png` and its universal single-size `Contents.json`.
- `iOS/medaix-ios-app-icon-1024.png`, the standalone App Store icon.
- `PNG/medaix-app-icon-light-1024.png` and `PNG/medaix-symbol-white-1024.png` for light and monochrome treatments.
- `SVG/medaix-symbol.svg`, `medaix-symbol-navy.svg`, `medaix-symbol-white.svg`, and `medaix-symbol-black.svg`.
- `SVG/medaix-horizontal.svg`, `medaix-horizontal-dark.svg`, and `medaix-stacked.svg`.

In this Swift package, the app icon set and color sets live under `Sources/MedAIx_iOS/Resources/Brand/Assets.xcassets`. The package's app icon source is configured by `iconPath` in `xtool.yml`.

## 4. iOS and Xcode requirements

- Keep the 1024 × 1024 App Store icon opaque. `AppIcon-1024.png` uses RGB color and Deep Navy fills the full square; do not add transparent pixels. iOS applies the system squircle mask.
- Use the modern universal single-size 1024 × 1024 AppIcon entry instead of a legacy multi-size icon grid.
- Match every filename in `Contents.json` to the actual file's casing exactly for Linux/WSL and macOS builds.
- If SVGs are added as image sets in an Xcode asset catalog, set **Scales** to **Single Scale** and enable **Preserve Vector Data**.
- Dark or tinted appearance slots are optional. If they are added, use the supplied white symbol and validate the appearance in Xcode.
