# Changelog

All notable changes to **Mankai (満開)** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.14.0] - 2027-01-02

### Added
- **Madoka☆Magica 9th Character — Wasu (`27` Offline WebP Assets)**: Completed the *Walpurgis no Kaiten* cast by adding **Wasu** (`characterId: 42361`, `#D946EF` Imperial Plum accent, `ACT IX • WALPURGIS`, aliases `'wazu'`/`'walpurgis'`, `Horror` & `Thriller` Wrapped Auto-Match, and `Walpurgis Veil Enigmatist` persona) with 3 new offline WebP assets (`hero_wasu.webp` Full-HD *Shattered Mirror* banner, `ambient_wasu.webp` full-body Portrait Banner-Layout wallpaper clear of the `EmptyView` circle, and `avatar_wasu.webp` face-centered *School Uniform* avatar).
- **Wrapped Media Type Filter (`Both` / `Anime` / `Manga`)**: Added `WrappedMediaScope` (`both`, `anime`, `manga`) with instant in-memory recalculation (`_filterRawByScope`), dedicated Manga reading-time estimation (`~8 min/chapter`), isolated First/Last Completed, Hottest Take, Top Genres, RPG Stats (`Reread Loyalty`, `primaryMeanScore`), Manga-only 22-persona unlockability (skipping the `manga > anime` shortcut), auto-stopped/hidden soundtrack in Manga mode, and scoped layouts across Story Mode, Portrait & Widescreen Bento Posters, and Post-to-AniList Markdown/Sheet.
- **Wrapped Batch Download (`Save All` with Progress & Cancel)**: Added sequential single-slot offscreen staging export (`_handleBatchExport`) with cover pre-caching, deterministic zero-padded ordered filenames in `Pictures/Mankai` (`WrappedExportService.buildExportFileName`), GPU image cleanup (`ui.Image.dispose()` in `finally`), live progress overlay with Cancel + `PopScope`, Quick Export sheet (`Save This Slide`, `Download All Slides (Batch)` + *Include Widescreen Bento* toggle, `Save Bento Posters Only`), and a direct `Save All` button on Finale.

### Changed
- **Precision 1280px Widescreen Bento Layout**: Rebuilt `WrappedBentoPoster`'s Widescreen Bento into a true landscape 3-band `IntrinsicHeight` grid (`1280px` width, uniform `12px` gutters) with inline header milestones, side-by-side 50/50 Anime & Manga showcases in `Both` mode, full-width single-media showcases in `Anime`/`Manga` modes, `2×4` Activity Pulse, spacious `First & Last` + `Hottest Take` cards, centered `244px` Genre Radar, and an equal-height Format/Score/Tags analytics strip—eliminating cross-column dead space across all scopes.

### Fixed
- **360dp Export Sheet Scrollability**: Enabled `isScrollControlled: true` and `SingleChildScrollView` on `_showExportOptionsSheet` so the batch export sheet never overflows on compact `360×780` screens.

## [1.13.1] - 2027-01-01

### Fixed
- **Wrapped Same-Day Completion Ordering (`firstCompleted` / `lastCompleted`)**: Fixed `WrappedCalculator.compute` to break same-day `completedAt` ties using exact completion `ListActivity` timestamps (or `updatedAt` within ±1 calendar day for UTC/local midnight rollover) instead of raw `MediaListCollection` order, while preventing unrelated late score edits from shifting completion dates.
- **Madoka & Princess Principal Wrapped Genre Auto-Match**: Added ranked full genre names (`WrappedSummary.topGenres` & `rankedTopGenres`) and shared `WrappedCalculator.expandRadarAxis` (reused in `WrappedAniListMarkdownBuilder`) so `_resolveAutoMadokaCharacter` and `_resolveAutoPriPriAgent` match real AniList genres (including non-radar genres such as `Psychological`, `Thriller`, `Sports`, `Historical`, `Mecha`, and `Supernatural`) instead of always falling through 3-letter radar codes to the episode modulo fallback.

## [1.13.0] - 2026-12-31

### Added
- **Madoka☆Magica: Walpurgis no Kaiten ("Kaiten Eclipse Noir") Theme**: Added a fifth full theme (`AppThemeMode.madoka`) with 8 spoiler-free characters (**Homura Akemi**, **Madoka Kaname**, **Sayaka Miki**, **Kyouko Sakura**, **Mami Tomoe**, **Nagisa Momoe**, **Chouka Shi**, **Selema Terez**), **24 offline WebP assets** (8 Full-HD `1920×1080` *Shattered Mirror* hero banners, 8 `1080×1380` Portrait Banner-Layout *Soft Ambient Wallpapers*, and 8 *School Uniform* circular avatars) processed through Studio Hybrid edge refinement while preserving official Key Visual poses (including Oktavia with Sayaka), `MadokaStageBanner` with scrollable cast strip & Soul Gem notes, `MadokaLabyrinthBackdrop` baroque gold eclipse reticle, `MadokaSoulGemGlyph`, 4 particle styles (`soulGemShard`, `blackFeather`, `crimsonRibbon`, `baroqueStar`), `MadokaThemeCard`, and Local SAF Backup persistence (`'madoka'` + `madokaCharacterId`).
- **Walpurgis Wrapped Adaptation (`WrappedThemeProfile`)**: Adapted all dynamic Story slides, Portrait & Widescreen Bento Posters, loading screen, 8-character switcher (`Auto Sync` + `★ Auto Match` via `matchWrappedCharacter`), Post-to-AniList sheet & Markdown export (dynamic theme emoji), all 22 persona archetypes/quotes, Mitakihara Social / Soul Clarity tiers, and Tea & Cake / Time Loops stats (`Stage Rank`, `Tea & Cake`, `Time Loops Worth ⏳`, `Soul Stamina`) with zero cross-theme leakage.

### Changed
- **DRY Backdrop Wallpaper & Sharpness Improvements**: Consolidated `AnimeHeroBackdropWallpaper` across all anime themes (`YuYuYu`, `Princess Principal`, and `Madoka`), upgraded `MankaiBackdropImage` to `FilterQuality.high`, and configured explicit `cacheWidth: 1920` on `MadokaStageBanner` and `1080` on portrait ambient wallpapers for crisp rendering.

### Fixed
- **360dp & Wrapped Chrome Polish**: Prevented `MadokaThemeCard` badge truncation on `360dp` screens, tightened `WrappedScreen` top chrome spacing, and fixed dynamic emoji rendering in `WrappedPostToAnilistSheet`.

## [1.12.0] - 2026-12-26

### Added
- **Princess Principal ("Albion Nocturne") Theme**: Added a fourth full theme (`AppThemeMode.princessPrincipal`) featuring 5 Team White Pigeon agents (**Ange**, **Princess**, **Dorothy**, **Beatrice**, **Chise**), 5 offline *Game of Mission* hero backdrops (`hero_*.webp`) & 5 dark-framed circular avatars (`avatar_*.webp`), `PriPriDossierBanner` on Home, `PriPriAmbientWallpaper`, Victorian brass clockwork reticle (`PriPriClockworkBackdrop`), `PriPriGearCrestGlyph`, 4 spy particle styles (`cBallOrb`, `whiteFeather`, `brassGear`, `camelliaLeaf`), `PriPriThemeCard` in Settings, and Local SAF Backup persistence (`'princessPrincipal'` + `pripriAgentId`).
- **Albion Wrapped Adaptation (`WrappedThemeProfile`)**: Adapted all up to 21 dynamic Story slides, Portrait & Widescreen Bento Posters, 5 White Pigeon Agents switcher (`Auto Sync` + `★ Auto Match`), Post-to-AniList sheet & Markdown export, all 22 persona archetypes/quotes, Team Vibe/Clearance labels, and Tea & Ops stats (`Black Tea`, `London–Paris`, `Tea Stamina`) cleanly while keeping all 22 YuYuYu Heroines untouched.

### Changed
- **Soft Ambient Wallpaper Opacity (`20%`)**: Tuned shared `MankaiAmbientWallpaper.ambientOpacity` from `0.15` to `0.20` across both YuYuYu and Princess Principal themes.
- **External Browser Profile Media Edit & Auto-Sync**: `Edit Banner` and `Edit Avatar` on `ProfileScreen` now launch `ApiConstants.anilistSettingsUrl` directly in the user's external browser (`LaunchMode.externalApplication`) to reuse their existing web login session and automatically evict image caches + refresh the profile on return (`WidgetsBindingObserver`), retaining `AniListProfileMediaWebViewScreen` as fallback.

### Fixed
- **Pushed `ProfileScreen` Header Overlap & Home AppBar Clipping**: Separated the dark circular Back button and `"Edit Banner"` pill (`left: showBackButton ? 58 : 14`) when opening Profile from the Home avatar, and constrained Home AppBar subtitles (`Expanded` + `ellipsis`) so the notification bell never clips.

## [1.11.0] - 2026-12-23

### Added
- **YuYuYu Theme Overhaul (v2 Minimalis + 22/22 Solo Hero Form Banners)**: Rebuilt the YuYuYu Hero Terminal with pop-out official chibi/fairy inline notes (zero SnackBars), silent inline `+1` acknowledgments, 9 heroine-specific floral petal silhouettes, centered **Soft Full-Color Ambient Wallpaper** (`15%` opacity, default `OFF`) rendered strictly behind opaque cards, and 22 unique offline *YuYuYui* Awakened SSR Hero Form WebP banners.
- **Media Detail Redesign & Universal Easy Copy-Paste**: Added `MediaKeyStatsStrip`, clickable genres & expandable tags (with spoiler toggle and Tag Detail bottom sheet), Personal Notes card, `SelectionArea`, AppBar copy/share actions, and reusable `ClipboardUtil`, `CopyableTextRow`, `CopyableChip`, `CopyIconButton`, and `TextUtil` helpers across Media Detail, Character, Staff, Studio, MAL Media, Profile, and Activity screens.
- **Studio Detail, Custom Lists & Native Audio Session**: Added `StudioDetailScreen` (favorite sync, sort chips, On My List filter, paginated filmography), dynamic AniList Custom Lists tabs & editor `FilterChip` selectors, and native Android `AudioFocus`, noisy-audio receiver, and `MediaSession` (`MankaiThemeAudio`) lockscreen controls.
- **Offline-First List Cache, GitHub Update Checker & SAF Backup**: Added atomic `MediaListCacheService` with stale-while-revalidate caching and `OfflineCacheBanner`, in-app `GitHubUpdateService` + `UpdateAvailableSheet` (24h auto-check cooldown, skip-version, rate-limit handling), and Android SAF `LocalBackupService` (Oaths, theme/heroine, content & notification prefs with zero tokens, Merge vs Replace All).
- **Hardening, Offline Fonts & Core Typed Models**: Added `MediaListCollection` `hasNextChunk` pagination with deduplication, bundled static `Overpass` fonts offline, and introduced core immutable typed media models (`MediaTitle`, `MediaCoverImage`, `NextAiringEpisode`, `FuzzyDate`, `MediaSummary`, `MediaListEntryModel`).

### Changed
- **360dp UI Polish & Anti-Truncation Overhaul**: Removed duplicate `Sort`/`Layout` icons from `MediaListScreen` AppBar so `Anime List` & `Manga List` titles fit cleanly, redesigned `MediaCard` Compact progress labels (`Ep 11/25` / `Ch 11/25` with wrapped countdowns) and added subtle `✓ Latest` chips on up-to-date List cards, cleaned up `YuYuYuThemeCard` (adaptive `Active` contrast), shortened Settings/Profile/Hero Terminal/Airing Countdown/Anime Songs labels, hid redundant `Mean` when identical to `Score` in `MediaKeyStatsStrip`, and removed the overlapping `Chibi Corner Peek` overlay.
- **Modular Architecture & Release Hardening**: Modularized `settings_screen.dart`, `anime_songs_screen.dart`, `wrapped_screen.dart`, and test suites; enabled explicit R8/ProGuard shrinking with `res/raw/keep.xml`; unified `AppTheme` & DRY helpers (`ScoreUtil`, `MediaStatusUtil`, `ThemeSongUtil`, `MarkdownInputUtil`, `MediaInProgressShelf`, `ActivityFeedMixin`); encrypted native notification tokens via Android Keystore AES-GCM (`MankaiTokenCipher`); read dynamic native app version via `AppInfoService`; and added `--dart-define=ANILIST_CLIENT_ID` support.

### Fixed
- **Offline Auth Stability & Media Detail Polish**: Prevented `AuthController.checkAuth` from logging out on offline or transient network errors (clears auth only on HTTP `401`), removed the duplicate ranking banner from `MediaInfoGrid`, and fixed word-safe synopsis truncation.

## [1.10.0] - 2026-12-12

### Added
- **External Browser AniList OAuth Login**: Added external default-browser login via `mankai://auth` deep link (`AuthCallbackParser`, PKCE/implicit token callback handling, and `LaunchMode.externalApplication`) alongside an optional In-App WebView fallback.
- **Shared Mankai UI Primitives**: Unified sheets, dialogs, search bars, skeleton loaders, and pagination buttons across the app via `MankaiBottomSheet`, `showMankaiConfirmDialog`, `MankaiSearchField`, `ShimmerListCard`, and `MankaiLoadMoreButton`.
- **Anime Songs Explore Pagination**: Added page-by-page `Load More Songs` (`$page` + `pageInfo.hasNextPage`), pull-to-refresh (`RefreshIndicator`), `trackId` deduplication, and 40-track client slicing for long search results on **Explore**.
- **Community & CI Documentation**: Added pinned Flutter CI workflow versioning, expanded `README.md`, `CONTRIBUTING.md`, `SECURITY.md`, bug report/PR templates, and `CHANGELOG.md`.

### Changed
- **Wave 1–3 UI/UX Consistency Overhaul**:
  - Standardized luminance-aware foreground contrast (`AppColors.foregroundOn`, `context.appOnAccent`), corner radii (`cardTheme` `10`, `bottomSheetTheme` `24`), floating `SnackBar`s (`r: 12`), and image-overlay readability (`FormatChip(overImage: true)`).
  - Aligned MyAnimeList add-on screens (`MalEntryEditorBottomSheet`, `MalMediaDetailScreen`, `MalAddonSettingsScreen`, `MalSyncCenterScreen`, `MalCatalogScreen`) with AniList twin screens.
  - Standardized `Activity` & Home Feed `'Following'` tab naming, Title Case season dropdowns and responsive `3/2` grid layout on `SeasonalScreen`, uniform `300px` `ProgressShelfCard` sizing, `AppPageRoute` page transitions, and shared `PopScope`/progress/error handling across all 3 WebViews.
- **Anime Songs Year Filter**: Extended the year dropdown minimum from `1965` down to `1940` to match Search Filters.

### Fixed
- **Theme Leakage & Empty/Error States**: Fixed Light/Dark/YuYuYu theme leakage in Settings dropdowns/dialogs/cache controls, Activity Light Mode segment contrast, Character/Staff loading/empty states, and unified error/empty views across MAL & AniList flows.

## [1.9.0] - 2026-12-09

### Added
- **Post Wrapped to AniList (`Bento Full`, `Showcase`, `Compact`)**: Publish Year-End Wrapped directly to your AniList Activity Feed or Profile Bio (`Append` / `Replace`) with up to 5-poster Top Anime, Best New, & Rewatches/Rereads rows, centered Hero quotes, and Banner/Manga/Spoiler toggles.
- **100% WYSIWYG Preview Fidelity**: Added fenced `~~~` code blocks, collapsible multi-line spoilers, `BioSpacerBlock`, and `anilist.co`-aligned spacing/sizing in `AniListBioParser` & `AniListBioWidget`.
- **20-Slide Year-End Wrapped & 22-Heroine Auto-Match**: Choreographed sequential Anime + Manga Story reveals (`WrappedMotion`) and deterministic Heroine persona matching (`matchHeroinePersona`) across all 22 YuYuYu Heroines.
- **MAL Username Browsing in Anime Songs**: Look up public anime theme songs by **MyAnimeList** username inside *Browse Another Account*, with fixed MAL cover fallbacks on dual-ID AniSongDB rows.

### Fixed
- **Initial Story Autoplay**: Fixed Story Mode stalling on slide `1` on first open (`_chapterCountFor` + post-frame slide timer scheduling).
- **Non-Blocking Cancellable Year Switching**: Replaced the blocking year-switch dialog with an in-canvas Heroine transition card, inline pill spinner, cooperative cancellation (`isCancelled`), and an instant `Back to <Year>` button.
- **List Editor Controller Disposal**: Hardened `MediaEditorBottomSheet` & `MalEntryEditorBottomSheet` numeric controllers against post-dispose errors.

## [1.8.0] - 2026-12-05

### Added
- **Opt-In MyAnimeList (MAL) Add-on**: Official OAuth2 PKCE authentication (`OFF` by default) in **Settings → Add-ons**, encrypted token storage, and non-blocking **AniList → MAL Auto-Sync** (`+1`, status, score conversion across 5 AniList formats, repeats, fuzzy dates, deletions) backed by an offline retry queue (`MalSyncQueueStore`).
- **Dual Community Score**: Side-by-side `MAL ★ mean • #rank` pill and 4-column comparison card (`AniList`, `MAL Mean`, `MAL Rank`, `Members`) on Media Detail.
- **Smart Bi-Directional Sync Center**: Reconcile **Conflicts**, **Export → MAL**, **Import ← MAL**, and **MAL-Only** tabs with smart `COMPLETED` episode checks, `Batch 25`/`All` controls, and HTTP `307`/`429` cooldown handling.
- **MAL-Only Detail, Catalog Search & Songs**: Dedicated `MalCatalogScreen`, `MalMediaDetailScreen`, `MalEntryEditorBottomSheet`, and automatic MAL-only OP/ED/Insert merging inside **Anime Songs → My List**.

## [1.7.0] - 2026-12-04

### Added
- **Live Episode Countdowns**: Battery-friendly `LiveAiringBuilder` timers with urgency colors (`< 24h`, `1–7d`, `> 7d`) across **Media Detail** (live seconds + local air time), **Home**, **Anime List**, **Seasonal Chart**, **Search**, and **Airing Schedule**.
- **Next Airing List Sort**: Added `Next Airing (Soonest)` sorting for Anime lists.
- **Complete AniSongDB Filters**: Search In (`Anime`, `Song`, `Artist`, `Composer/Arranger`), Match Mode (`Partial`/`Exact`, `Match Case`), Broadcasts (`Normal`, `Rebroadcast`, `Dub` enabled by default), Song Category, Anime Type, Difficulty & Length sliders, and Media (`Any`/`Audio`/`Video`).
- **Search Tag Filter**: Full `MediaTagCollection` picker with `include` (`tag_in`) & `exclude` (`tag_not_in`) filters.

### Fixed
- **Clean Recent Searches**: Prevented partial typing keystrokes (`n`, `na`) from saving prematurely in Search history.

## [1.6.0] - 2026-12-02

### Added
- **Mankai Character Oath Ceremony**: Propose to any AniList character with 3 Promise Rings (*Sakura Blossom*, *Shinju Gold*, *Twilight Crystal*), **Soulmate** Profile card, Bond Levels (`Lv.1`–`Lv.10`), Days Together, Birthdays & Anniversaries.
- **3 Gender-Aware & Overridable Certificate Styles**: Auto-selects or lets you override between **Bride • Floral**, **Groom • Royal**, and **Beloved • Celestial** with adaptive 140-character vows, fullscreen zoom, and `1700×1000` HD PNG export & sharing.
- **AniList-Backed Promise Ring Quota**: Dynamically unlocks `+1` ring slot per `50` unique completions (including repeats).
- **Recent Searches Layout Polish**: Cleaner recent-search chip spacing on Search.

## [1.5.0] - 2026-12-01

### Added
- **Opt-In Local Notifications & Background Alerts (`OFF` by default)**: Native Android `AlarmManager` episode reminders + boot rescheduling, periodic `WorkManager` AniList Inbox alerts (`15m`/`30m`/`1h`/`3h`), category filters, notification deep-linking, monochrome 5-petal sakura icon, and full cleanup on disable/logout.
- **Anime Songs Hub Upgrades**: Full-list Artist & Song Search, **Season & Year Filter & Sort**, and **Browse Another Account** (via username search, Profile cards, or Anime Lists).
- **In-App Avatar & Banner Editor + Branded External Links**: Edit AniList Avatar/Banner directly inside Mankai (`AnilistProfileMediaWebViewScreen`) and view branded site chips (`ExternalLinkChip`).

### Fixed
- **Wrapped Slide Index & 360dp Settings**: Reset Story `PageController` cleanly when returning from Bento posters and fixed narrow-screen `SettingsScreen` rows.

## [1.4.0] - 2026-12-01

### Added
- **Anime Songs Hub (`My List` & `Explore`) + Sticky Mini-Player**: Dedicated browser accessible from Home, Anime List, and Search with `Play All`, continuous queue, and AMQ ranked-time search fallback.
- **Wrapped Soundtrack Mini-Playlist**: Curated 5-track `OP`/`ED` playlist with smooth 50 ms fade-in native audio (`ThemeAudioService`) excluded from exported PNGs.
- **AniSongDB In-App Video**: HTML5 WebM video playback (`HQ`/`MQ` failover) alongside MP3 preview and external link/copy options.
- **Anime Search Year & Season Filters**: Filter Anime queries and Random Picks by exact Year and Season.

## [1.3.0] - 2026-11-30

### Added
- **Mankai × AniList Wrapped**: Activity-accurate yearly & All-Time recap engine with interactive Story Slides, Portrait (`9:16`) & Widescreen Bento posters, and native Android PNG save/share (`Pictures/Mankai`).
- **Upgraded Anime Theme Songs**: AniSongDB exact AniList/MAL ID pipeline, dynamic `Inserts` tab, in-app MP3/OGG preview player, and AnimeThemes integration.
- **Sticky Top Save in List Editor**: Moved `Save` into a sticky `SafeArea` top bar inside `MediaEditorBottomSheet`.
- **Unified English UI**: Translated remaining UI strings to English.

## [1.2.0] - 2026-11-29

### Added
- **Friend Media Lists & Unified Social Activity**: Browse friends' Anime/Manga lists, view activity likes, switch Following/Global feeds, and enjoy Global Guest Mode.
- **Favorites & Bio Redesign + True Random Pick**: Drag-and-drop & one-tap `Move to #1` favorite reordering (`UpdateFavouriteOrder`), rich Bio rendering, Release Date sort, and True Random Pick.

## [1.1.0] - 2026-11-28

### Added
- **22 Franchise Hero Themes**: Expanded YuYuYu Mankai theme to all 22 Heroines across `YuYuYu`, `WaSuYu`, `NoWaYu`, `KuMeYu`, and `YuYuYui`, plus progress/date sync fixes and performance optimizations.

## [1.0.0] - 2026-11-25

### Added
- **Initial Launch**: YuYuYu Sakura Twilight theme, Anime/Manga tracking (`+1`, `+Ch`, `+Vol`), List Editor, Airing Schedule, Favorites, Notifications, Rich Bios, Media/Character/Staff detail pages, and AniList OAuth + Guest Mode.

[1.9.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.9.0
[1.8.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.8.0
[1.7.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.7.0
[1.6.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.6.0
[1.5.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.5.0
[1.4.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.4.0
[1.3.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.3.0
[1.2.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.2.0
[1.1.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.1.0
[1.0.0]: https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.0.0
