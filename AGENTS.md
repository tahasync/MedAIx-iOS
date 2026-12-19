# MedAIx-iOS Project Rules

These rules apply to all agents and contributors working in `tahasync/MedAIx-iOS`.

## 1. Default Backend URL
- Always use `https://medaix.onrender.com` as the default `API_BASE_URL` (in `Info.plist`, `AppConfig.swift`, and build configs).
- Keep the local Settings override so developers can point to a local server (e.g. `http://localhost:8000`) during development.

## 2. No Secrets in Git (Public Repository)
- **Never** hardcode, print, log, or commit Firebase API keys, service credentials, OAuth client secrets, or secret files into tracked files.
- Keep `.gitignore` blocking:
  - `google-services.json`
  - `GoogleService-Info.plist`
  - `.env` and `.env.*`
  - `Secrets.swift`
- CI/CD secrets (`FIREBASE_WEB_API_KEY`, `FIREBASE_CONFIG_JSON`) and repository variable (`API_BASE_URL`) are managed in GitHub Actions on `tahasync/MedAIx-iOS`.
- Tracked config files (like `Info.plist`) must only contain empty placeholders for secret keys.

## 3. Build Verification
- Verify changes with `xtool dev build` after every milestone and before concluding work.
