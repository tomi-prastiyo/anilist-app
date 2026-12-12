<p align="center">
  <img src="assets/images/mankai_logo.png" width="140" alt="Mankai Logo" />
</p>

<h1 align="center">Mankai (満開)</h1>

<p align="center">
  <strong>Free &amp; Open-Source Anime &amp; Manga Companion App powered by AniList</strong><br/>
  Inspired by <em>Yuuki Yuuna wa Yuusha de Aru</em> (Sanshu Hero Club &amp; Hero Franchise)
</p>

<p align="center">
  <a href="https://github.com/tomi-prastiyo/anilist-app/releases/latest"><img src="https://img.shields.io/github/v/release/tomi-prastiyo/anilist-app?style=flat-square&color=F472B6" alt="Latest Release" /></a>
  <a href="https://github.com/tomi-prastiyo/anilist-app/actions/workflows/ci.yml"><img src="https://github.com/tomi-prastiyo/anilist-app/actions/workflows/ci.yml/badge.svg" alt="Flutter CI" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Powered%20by-AniList-02A9FF?style=flat-square" alt="Powered by AniList" />
  <img src="https://img.shields.io/badge/Audio-AniSongDB-8B5CF6?style=flat-square" alt="AniSongDB" />
  <img src="https://img.shields.io/badge/Add--on-MyAnimeList-2E51A2?style=flat-square" alt="MyAnimeList Add-on" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPL--3.0-blue?style=flat-square" alt="License: GPL-3.0" /></a>
</p>

---

## ✨ Overview

**Mankai** is a free &amp; open-source Flutter client for [AniList](https://anilist.co) crafted with a *Yuuki Yuuna wa Yuusha de Aru* (**Mankai Sakura Twilight**) aesthetic alongside clean Dark, Light, and System themes. Beyond tracking your anime &amp; manga progress, Mankai includes **Mankai × AniList Wrapped**, an **Anime Songs Hub** with in-app audio &amp; WebM video playback, **Mankai Character Oaths**, **live airing countdowns**, an opt-in **MyAnimeList (MAL) Add-on &amp; Smart Sync Center**, and opt-in **local Android notifications**.

---

## 📥 Download

Download the latest signed Android APK directly from [**GitHub Releases**](https://github.com/tomi-prastiyo/anilist-app/releases/latest) *(enable **Install unknown apps** when installing on Android; updating preserves your existing AniList login, MAL add-on connection, Oath data, and themes)*.

---

## 📸 Screenshots

<table align="center">
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/home.jpg" alt="Mankai Home &amp; 22 Hero Themes" /><br/>
      <sub><strong>Home &amp; 22 Hero Themes</strong></sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/wrapped_bento.jpg" alt="Mankai Wrapped Bento" /><br/>
      <sub><strong>Mankai Wrapped Bento</strong></sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/wrapped_post.jpg" alt="Post Wrapped to AniList" /><br/>
      <sub><strong>Post Wrapped to AniList</strong></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/anime_songs.jpg" alt="Anime Songs Hub" /><br/>
      <sub><strong>Anime Songs Hub</strong></sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/mal_dual_score.jpg" alt="Live Countdown &amp; Dual Score" /><br/>
      <sub><strong>Live Countdown &amp; MAL Score</strong></sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/oath_certificate.jpg" alt="Mankai Character Oath" /><br/>
      <sub><strong>Mankai Character Oath</strong></sub>
    </td>
  </tr>
</table>

---

## 🌸 Key Features

### 🎨 22 Franchise Hero Themes & Visuals
- **YuYuYu • Mankai Theme**: Twilight plum-violet palette (`#120B1C`), drifting sakura petals overlay, chibi greetings, and flower motifs across **22 Heroines** spanning 5 chapters (`YuYuYu`, `WaSuYu`, `NoWaYu`, `KuMeYu`, and `YuYuYui`).
- **Light, Dark & System Modes**: Crisp contrast and seamless theme transitions across Home, Lists, Stats charts, Wrapped, Oaths, Bios, and Activity sheets.

### 🎆 Mankai × AniList Wrapped (Yearly &amp; All-Time)
- **Chronological Activity Engine**: Computes accurate yearly (`2026`, `2025`, `2024`, …) and `All-Time` recaps—splitting **Best New** vs **Rewatches / Rereads**, deduplicating multi-season franchises via AniList relations, ranking **Most Active Day**, **Top Fan**, **Hottest Take**, **Genre Radar**, and **Backlog Survivor**.
- **20-Slide Interactive Story Mode &amp; Soundtrack**: Choreographed Anime + Manga Story chapters with smooth initial autoplay and a curated 5-track **Wrapped Soundtrack** mini-playlist (`OP`/`ED` themes from AniSongDB with native fade-in audio).
- **Bento Posters &amp; 22-Heroine Auto-Match**: Switch between Story Mode, **Portrait (9:16)**, and **Widescreen Bento** posters with automatic Heroine matching (`22` themes), native Android **Save PNG** (`Pictures/Mankai`), and **Share**.
- **Non-Blocking Cancellable Year Switching**: Displays an in-canvas Heroine transition card with an inline spinner and instant **`Back to <Previous Year>`** cancel button when fetching uncached years.
- **Post Wrapped Directly to AniList**: Publish **Bento Full**, **Showcase**, or **Compact** recaps straight to your **Activity Feed** or **Profile Bio** (`Append` / `Replace`), featuring up to 5-poster **Top Anime**, **Best New**, and **Rewatches / Rereads** strips alongside a **100% WYSIWYG Preview** matching live `anilist.co`.

### 🎶 Anime Songs Hub &amp; In-App Audio/Video
- **Dedicated `My List` &amp; `Explore` Hub**: Accessible from Home, Anime List, Search, and other users' Profiles. Streams `OP`, `ED`, and `Insert` tracks for titles in your list alongside Trending &amp; global **AniSongDB** discovery.
- **Complete AniSongDB Filters &amp; Sorting**: Filter by Search In (`Anime`, `Song`, `Artist`, `Composer/Arranger`), Match Mode (`Partial`/`Exact`, `Match Case`), Broadcasts (`Normal`, `Rebroadcast`, `Dub`), Song Category, Anime Type, Difficulty &amp; Length sliders, **Season &amp; Year**, and sorting (`Newest`, `Oldest`, `Anime A-Z`, `Song A-Z`) with automatic AMQ ranked-time fallback.
- **Sticky Mini-Player &amp; Media Detail Themes**: Continuous auto-next queue with Previous/Pause/Next/Stop controls, native MP3/OGG playback with dual-CDN failover, **in-app HTML5 WebM video playback** (`HQ`/`MQ` failover), and external link/copy actions.
- **Browse Any Account + MAL-Only Songs**: Look up another user's public anime theme songs by **AniList** or **MyAnimeList** username, and automatically merge connected MAL-only anime tracks into `My List`.

### 🔗 Opt-In MyAnimeList (MAL) Add-on &amp; Smart Sync
- **Strictly Opt-In (`OFF` by default)**: Connect your MAL account via official **OAuth2 PKCE** under **Settings → Add-ons → MyAnimeList (MAL)** with encrypted token storage and auto-refresh. **AniList** remains your primary source of truth.
- **Non-Blocking AniList → MAL Auto-Sync**: Mirrors `+1` episodes/chapters/volumes, status, converted scores (`0–10` across all 5 AniList scoring formats), repeats, fuzzy dates, and deletions to MAL asynchronously with an offline retry queue.
- **Dual Community Score**: Compare **AniList %** side-by-side with **MAL Mean**, **MAL Rank**, and **Members** directly on Media Detail pages.
- **Smart Sync Center**: Reconcile libraries across **Conflicts**, **Export → MAL**, **Import ← MAL**, and **MAL-Only** tabs with smart `COMPLETED` episode matching, title search, `Batch 25` / `All` actions, and rate-limit cooldown protection.
- **Full MAL-Only Catalog, Detail Pages &amp; Editor**: Search, view synopsis/stats/genres/related entries/AniSongDB themes, and track MAL-only titles absent from AniList.

### 💍 Mankai Character Oath Ceremony
- **Propose to Any AniList Character**: Seal an Oath directly from any Character detail page with 3 Promise Rings (*Sakura Blossom*, *Shinju Gold*, *Twilight Crystal*), set your **Soulmate** card on Profile, and track **Bond Levels** (`Lv.1`–`Lv.10`), Days Together, Birthdays, and Anniversaries.
- **3 Gender-Aware &amp; Overridable Certificate Styles**: Automatically adapts to AniList gender—or lets you choose freely—between **Bride • Floral**, **Groom • Royal**, and **Beloved • Celestial**.
- **HD Export &amp; Adaptive 140-Char Vows**: Write custom vows up to **140 characters** with adaptive serif sizing, fullscreen pinch-to-zoom, and export crisp **`1700×1000` PNG** certificates (`Save PNG` &amp; `Share`).
- **AniList-Backed Ring Quota**: Unlocks `+1` Promise Ring slot every `50` unique completions (including rewatch/reread repeats).

### 📺 Anime &amp; Manga Tracking, Live Countdowns &amp; Discovery
- **Quick Progress Increments**: Instant **`+1`** episode increments for Anime and dual proportional **`+Ch` / `+Vol`** pills for Manga &amp; Light Novels across Home shelves and List, Compact, &amp; Grid views.
- **Sticky Top Save List Editor**: Update status, all AniList scoring formats, progress, volumes, repeat counts, dates, notes, and privacy with a sticky `SafeArea` top **Save** header so keyboards and navigation bars never block it.
- **Live Episode Countdowns &amp; Schedule**: Real-time airing countdowns (`LiveAiringBuilder`) color-coded by urgency across **Media Detail** (live seconds, local air time, quick Schedule jump), **Home**, **Anime List** (`Next Airing (Soonest)` sort), **Seasonal Chart**, **Search**, and **Airing Schedule**.
- **Advanced Search &amp; Discovery**: Filter by Genre, full **AniList Tags** (`include` &amp; `exclude`), Format, **Year &amp; Season**, Status, and Release Date sorting alongside clean Recent Searches and **True Random Pick**.

### 🔔 Opt-In Local Notifications &amp; Background Alerts
- **Strictly Opt-In (`OFF` by default)**: Configure under **Settings → Notifications**; turning it off immediately cancels all scheduled alarms, background workers, and active notifications.
- **Airing Reminders &amp; Inbox Polling**: Native Android `AlarmManager` episode reminders (*At air time*, *15m*, *30m*, *1h* before) with boot rescheduling, periodic `WorkManager` AniList Inbox alerts (`15m`/`30m`/`1h`/`3h`) with category filters, notification deep-linking, and Mankai's monochrome 5-petal sakura status bar icon.

### ❤️ Profiles, Complete Favorites, Friend Lists &amp; Social
- **Full Paginated Favorites &amp; Reordering**: Loads complete Anime, Manga, Characters, Staff, and Studios favorites past AniList's 25-item page limit, featuring drag-and-drop &amp; one-tap **Move to #1 (`↑`)** (`UpdateFavouriteOrder`) plus instant Love/Unlove sync.
- **In-App Avatar &amp; Banner Editor**: Update your AniList profile **Avatar** and **Banner** without leaving the app.
- **Friend Lists &amp; Unified Social Feed**: Browse friends' Anime &amp; Manga lists, switch between **Friends Only (Following)** and **Global** Activity Feeds (or Global-only Guest Mode), view likes, compose comments, delete own activities, and sync **Read / Unread** notifications.
- **Rich Bio Renderer &amp; Branded External Links**: Full AniList Markdown/HTML bio rendering &amp; editing (fenced `~~~` blocks, collapsible multi-line spoilers, inline images, YouTube/`.webm` embeds) plus branded `ExternalLinkChip` links across Media, Character, and Staff pages.

---

## 🛠 Tech Stack &amp; Native Bridges

- **Framework**: Flutter &amp; Dart (`sdk: ^3.11.5`)
- **State Management**: Riverpod (`flutter_riverpod`)
- **Networking &amp; APIs**: Dio with rate-limit handling across **AniList GraphQL API v2** (`graphql.anilist.co`), **AniSongDB** (`anisongdb.com`), and optional **MyAnimeList API v2** (`api.myanimelist.net`)
- **Auth &amp; Storage**: AniList OAuth 2.0 via External Browser (`mankai://auth` deep link with In-App WebView fallback), MAL OAuth2 PKCE WebView, &amp; Guest Mode via `flutter_secure_storage` and `shared_preferences`
- **UI, Charts &amp; Media**: `fl_chart`, `cached_network_image`, `shimmer`, `flutter_animate`, `flutter_markdown`, `google_fonts`, `webview_flutter`, `url_launcher`, `intl`, `equatable`
- **Native Android Channels (`MainActivity.kt`)**:
  - `com.tomiprastiyo.mankai/auth_callback` — External-browser OAuth deep-link callback bridge (`mankai://auth`) supporting cold start &amp; warm resume
  - `com.tomiprastiyo.mankai/theme_audio` — In-app MP3/OGG streaming with fade-in audio &amp; queue auto-advance
  - `com.tomiprastiyo.mankai/wrapped_export` — HD PNG saving (`Pictures/Mankai`) &amp; system sharing for Wrapped &amp; Oath Certificates
  - `com.tomiprastiyo.mankai/notifications` — `AlarmManager` episode reminders, boot rescheduler, &amp; `WorkManager` inbox alerts

---

## 📂 Project Structure (`lib/features/`)

Organized across **17 feature modules**:
`activity` • `anime_songs` • `auth` • `character_staff` • `home` • `mal_addon` • `media_detail` • `media_editor` • `media_list` • `navigation` • `notifications` • `oath` • `profile` • `search` • `seasonal` • `settings` • `wrapped`

---

## 🌟 Powered by AniList

**Mankai** is an unofficial third-party client **Powered by [AniList](https://anilist.co)** (`graphql.anilist.co`). All primary user, anime, manga, character, staff, airing, and community data is provided by the AniList GraphQL API v2, with theme song metadata powered by [AniSongDB](https://anisongdb.com) and optional sync powered by [MyAnimeList API v2](https://myanimelist.net/apiconfig/references/api/v2).

---

## ⚖️ Community &amp; Open-Source Attribution

- **UI &amp; Feature Reference**: Design concepts, tracker workflows, and layout inspiration reference [**AL-chan**](https://github.com/zend10/AL-chan) (an unofficial Android AniList client licensed under the **GNU General Public License v3.0 / GPL-3.0**).
- **OAuth Client Note**: Development defaults mirror test client IDs. Before publishing your own public distribution, register dedicated applications under [AniList Developer Settings](https://anilist.co/settings/developer) and [MyAnimeList API Settings](https://myanimelist.net/apiconfig) so users see your own app identity on OAuth consent prompts.

---

## 🚀 Getting Started

```bash
flutter pub get
flutter analyze lib/ test/
flutter test --timeout 15s
flutter run
```

To build split-per-ABI release APKs:

```bash
flutter build apk --release --split-per-abi
```

### 🔐 OAuth Configuration for Public / Fork Builds

1. Register an AniList application at [AniList Developer Settings](https://anilist.co/settings/developer) with Redirect URL `mankai://auth` and update `ApiConstants.anilistClientId` in `lib/core/constants/api_constants.dart`.
2. *(Optional for MAL Add-on)* Register a MyAnimeList API v2 application and pass `--dart-define=MAL_CLIENT_ID=<your_id>` at build time or update `ApiConstants.malClientId` in `lib/core/constants/api_constants.dart`.
3. Android package / application ID is `com.tomiprastiyo.mankai` with custom OAuth callback schemes `mankai://` (`mankai://auth` for AniList, `mankai://mal-callback` for MAL) and `anilistapp://`.

---

## 🤝 Contributing &amp; Policies

- [Changelog](CHANGELOG.md)
- [Contributing Guide](CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)
- [Security Policy](SECURITY.md)

---

## 📄 License &amp; Disclaimer

Licensed under the [**GNU General Public License v3.0 (GPL-3.0)**](LICENSE).

**Mankai** is a free &amp; open-source unofficial third-party AniList client and is not affiliated with, endorsed by, or sponsored by **AniList**, **MyAnimeList**, or **Studio Gokumi / Project 2H** (*Yuuki Yuuna wa Yuusha de Aru*).
