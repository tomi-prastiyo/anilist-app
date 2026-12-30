import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Must override in main ProviderScope');
});

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalStorageService(prefs);
});

class LocalStorageService {
  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  static const String keyAppTheme = 'key_app_theme';
  static const String keyYuyuyuHeroine = 'key_yuyuyu_heroine';
  static const String keyPripriAgent = 'key_pripri_agent';
  static const String keyMadokaCharacter = 'key_madoka_character';
  static const String keyYuyuyuAmbientWallpaper = 'key_yuyuyu_ambient_wallpaper';
  static const String keyYuyuyuSubtlePetals = 'key_yuyuyu_subtle_petals';
  static const String keyIsGuest = 'key_is_guest';
  static const String keyTitleLanguage = 'key_title_language';
  static const String keyScoreFormat = 'key_score_format';
  static const String keyViewerId = 'key_viewer_id';
  static const String keyRecentSearches = 'key_recent_searches';
  static const String keyReadNotificationIds = 'key_read_notification_ids';
  static const String keyForcedUnreadNotificationIds = 'key_forced_unread_notification_ids';
  static const String keyLastNotificationIds = 'key_last_notification_ids';
  static const String keyDisplayAdultContent = 'key_display_adult_content';
  static const String keyNotificationsEnabled = 'key_notifications_enabled';
  static const String keyNotifAiringReminders = 'key_notif_airing_reminders';
  static const String keyNotifAiringLeadMinutes = 'key_notif_airing_lead_minutes';
  static const String keyNotifAnilistInbox = 'key_notif_anilist_inbox';
  static const String keyNotifInboxReplies = 'key_notif_inbox_replies';
  static const String keyNotifInboxSocial = 'key_notif_inbox_social';
  static const String keyNotifInboxAiring = 'key_notif_inbox_airing';
  static const String keyNotifCheckIntervalMinutes = 'key_notif_check_interval_minutes';
  static const String keyCharacterOaths = 'key_character_oaths_v1';
  static const String keyOathPrimaryId = 'key_oath_primary_id';
  static const String keyMalAddonEnabled = 'key_mal_addon_enabled';
  static const String keyMalAutoSync = 'key_mal_auto_sync';
  static const String keyMalSyncScores = 'key_mal_sync_scores';
  static const String keyMalUsername = 'key_mal_username';
  static const String keyMalAvatarUrl = 'key_mal_avatar_url';
  static const String keyMalLastSyncAt = 'key_mal_last_sync_at';
  static const String keyMalLastSyncSummary = 'key_mal_last_sync_summary';
  static const String keyMalPendingQueue = 'key_mal_pending_queue_v1';
  static const String keyCachedViewerProfile = 'key_cached_viewer_profile_v1';
  static const String keyUpdateAutoCheck = 'key_update_auto_check';
  static const String keyUpdateLastCheckedAt = 'key_update_last_checked_at';
  static const String keyUpdateSkippedTag = 'key_update_skipped_tag';

  String? getString(String key) => _prefs.getString(key);
  Future<bool> setString(String key, String value) => _prefs.setString(key, value);

  bool getBool(String key, {bool defaultValue = false}) =>
      _prefs.getBool(key) ?? defaultValue;
  Future<bool> setBool(String key, bool value) => _prefs.setBool(key, value);

  int? getInt(String key) => _prefs.getInt(key);
  Future<bool> setInt(String key, int value) => _prefs.setInt(key, value);

  List<String> getRecentSearches() => _prefs.getStringList(keyRecentSearches) ?? [];

  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return;

    final current = getRecentSearches();
    final lower = trimmed.toLowerCase();
    current.removeWhere((e) => e.toLowerCase() == lower);
    current.insert(0, trimmed);
    if (current.length > 10) current.removeLast();
    await _prefs.setStringList(keyRecentSearches, current);
  }

  Future<void> removeRecentSearch(String query) async {
    final current = getRecentSearches();
    current.remove(query);
    await _prefs.setStringList(keyRecentSearches, current);
  }

  Future<void> clearRecentSearches() async {
    await _prefs.remove(keyRecentSearches);
  }

  Future<bool> remove(String key) => _prefs.remove(key);

  Set<int> getIntIdSet(String key) {
    final raw = _prefs.getStringList(key) ?? const [];
    return raw.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> setIntIdSet(String key, Set<int> ids, {int maxEntries = 200}) async {
    final list = ids.toList();
    if (list.length > maxEntries) {
      list.removeRange(0, list.length - maxEntries);
    }
    await _prefs.setStringList(key, list.map((e) => e.toString()).toList());
  }

  List<int> getIntIdList(String key) {
    final raw = _prefs.getStringList(key) ?? const [];
    return raw.map(int.tryParse).whereType<int>().toList();
  }

  Future<void> setIntIdList(String key, List<int> ids, {int maxEntries = 50}) async {
    final list = ids.length > maxEntries ? ids.sublist(0, maxEntries) : ids;
    await _prefs.setStringList(key, list.map((e) => e.toString()).toList());
  }

  bool get isGuest => getBool(keyIsGuest, defaultValue: false);
  set isGuest(bool val) => setBool(keyIsGuest, val);

  String get titleLanguage => getString(keyTitleLanguage) ?? 'ROMAJI';
  set titleLanguage(String val) => setString(keyTitleLanguage, val);

  String get scoreFormat => getString(keyScoreFormat) ?? 'POINT_100';
  set scoreFormat(String val) => setString(keyScoreFormat, val);

  bool get displayAdultContent => getBool(keyDisplayAdultContent, defaultValue: false);
  set displayAdultContent(bool val) => setBool(keyDisplayAdultContent, val);
}
