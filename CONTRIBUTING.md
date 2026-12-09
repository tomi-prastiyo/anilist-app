# Contributing to Mankai

Thank you for your interest in contributing to **Mankai**! Contributions, bug reports, and feature ideas from the community are warmly welcomed.

## Getting Started

1. Fork the repository and create a branch from `dev` (or `main`):
   ```bash
   git checkout -b feat/your-feature
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. *(Optional for OAuth testing)*
   - **AniList**: Register your own free AniList API client under [AniList Developer Settings](https://anilist.co/settings/developer) and update `ApiConstants.anilistClientId` in `lib/core/constants/api_constants.dart`.
   - **MyAnimeList Add-on**: Register a MAL API v2 client under [MyAnimeList API Settings](https://myanimelist.net/apiconfig) (redirect URI `mankai://mal-callback`) and run with `--dart-define=MAL_CLIENT_ID=<your_client_id>` or update `ApiConstants.malClientId`.

## Verification Checklist

Before opening a Pull Request, please ensure all checks pass locally:

```bash
flutter analyze lib/ test/
flutter test --timeout 15s
```

## Coding Guidelines

- Follow existing Riverpod & feature-first folder conventions under `lib/features/`, `lib/core/`, and `lib/shared/`.
- Use theme context helpers (`context.appSurface`, `context.appTextPrimary`, `context.appAccent`, etc.) instead of hardcoded dark/light colors so Light, Dark, and all **22 YuYuYu • Mankai Hero themes** stay consistent.
- When modifying native Android channels (`theme_audio`, `wrapped_export`, `notifications`) in `android/app/src/main/kotlin/com/tomiprastiyo/mankai/MainActivity.kt`, keep Dart/Kotlin method signatures backward-compatible and cover serialization/controller behavior with tests.
- Add or update unit/widget tests in `test/` when modifying repositories, parsers, or state controllers.
- Keep PRs focused and well-scoped.
