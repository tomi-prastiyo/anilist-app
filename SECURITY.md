# Security Policy

## Supported Versions

| Version | Supported |
| ------- | --------- |
| 1.9.x   | Yes       |
| < 1.9.0 | No        |

## Authentication, Token Storage & Data Transparency

Mankai respects user privacy and communicates directly with upstream anime/manga APIs—no telemetry, ads, analytics SDKs, or intermediate proxy servers are used:

- **Primary AniList OAuth 2.0**: Launches AniList authorization in the user's default external browser (`mankai://auth` deep-link callback, with an optional `OAuthWebViewScreen` fallback) directly against `https://anilist.co` and stores access tokens locally using `flutter_secure_storage` (Android Keystore / iOS Keychain). GraphQL requests go directly to `https://graphql.anilist.co`.
- **Opt-In MyAnimeList Add-on (`OFF` by default)**: When enabled by the user in **Settings → Add-ons**, Mankai authenticates via official **OAuth 2.0 PKCE** directly against `https://myanimelist.net` and `https://api.myanimelist.net`. MAL access and refresh tokens are stored encrypted in `flutter_secure_storage` and wiped cleanly when disconnected.
- **AniSongDB Theme Songs**: Read-only public requests to `https://anisongdb.com` only include anime/song search metadata; no AniList or MAL credentials are ever sent.
- **Opt-In Local Notifications (`OFF` by default)**: When enabled in **Settings → Notifications**, background `WorkManager` polling uses the locally stored session token strictly to query the user's AniList inbox. Disabling notifications or logging out immediately cancels all scheduled alarms, background workers, and active notifications.

## Reporting a Vulnerability

If you discover a security issue (such as token leakage, insecure storage, or deep-link hijacking), please report it responsibly by opening a private security advisory on GitHub or contacting the maintainer (`@tomi-prastiyo`) rather than posting sensitive exploit details in public issues.
