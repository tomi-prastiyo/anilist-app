import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../data/local_notification_service.dart';

enum NotificationToggleResult {
  enabled,
  disabled,
  permissionDenied,
}

@immutable
class NotificationSettings {
  final bool enabled;
  final bool airingReminders;
  final int airingLeadMinutes;
  final bool anilistInbox;
  final bool inboxReplies;
  final bool inboxSocial;
  final bool inboxAiring;
  final int checkIntervalMinutes;

  const NotificationSettings({
    this.enabled = false,
    this.airingReminders = true,
    this.airingLeadMinutes = 0,
    this.anilistInbox = true,
    this.inboxReplies = true,
    this.inboxSocial = true,
    this.inboxAiring = false,
    this.checkIntervalMinutes = 30,
  });

  NotificationSettings copyWith({
    bool? enabled,
    bool? airingReminders,
    int? airingLeadMinutes,
    bool? anilistInbox,
    bool? inboxReplies,
    bool? inboxSocial,
    bool? inboxAiring,
    int? checkIntervalMinutes,
  }) {
    return NotificationSettings(
      enabled: enabled ?? this.enabled,
      airingReminders: airingReminders ?? this.airingReminders,
      airingLeadMinutes: airingLeadMinutes ?? this.airingLeadMinutes,
      anilistInbox: anilistInbox ?? this.anilistInbox,
      inboxReplies: inboxReplies ?? this.inboxReplies,
      inboxSocial: inboxSocial ?? this.inboxSocial,
      inboxAiring: inboxAiring ?? this.inboxAiring,
      checkIntervalMinutes: checkIntervalMinutes ?? this.checkIntervalMinutes,
    );
  }

  String statusSummary({required bool isAuthenticated}) {
    if (!enabled) return 'Disabled — no alerts or background checks';
    final parts = <String>[];
    if (airingReminders) {
      parts.add(
        airingLeadMinutes > 0
            ? 'Airing (-${airingLeadMinutes}m)'
            : 'Airing',
      );
    }
    if (anilistInbox && isAuthenticated) {
      final intervalLabel = checkIntervalMinutes >= 60
          ? '${checkIntervalMinutes ~/ 60}h'
          : '${checkIntervalMinutes}m';
      parts.add('AniList ($intervalLabel)');
    }
    if (parts.isEmpty) return 'Enabled — select at least one alert type below';
    return 'Active • ${parts.join(' & ')}';
  }
}

final notificationSettingsProvider =
    StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  final secureStorage = ref.watch(secureStorageServiceProvider);
  final service = ref.watch(localNotificationServiceProvider);
  final authState = ref.watch(authControllerProvider);
  final titleLanguage = ref.watch(titleLanguageProvider);

  return NotificationSettingsNotifier(
    storage: storage,
    secureStorage: secureStorage,
    service: service,
    isAuthenticated: authState is Authenticated,
    titleLanguage: titleLanguage,
    readAnimeLists: () => ref.read(animeListControllerProvider).valueOrNull,
  );
});

class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  final LocalStorageService _storage;
  final SecureStorageService _secureStorage;
  final LocalNotificationService _service;
  final bool _isAuthenticated;
  final String _titleLanguage;
  final List<Map<String, dynamic>>? Function() _readAnimeLists;

  NotificationSettingsNotifier({
    required LocalStorageService storage,
    required SecureStorageService secureStorage,
    required LocalNotificationService service,
    required bool isAuthenticated,
    required String titleLanguage,
    List<Map<String, dynamic>>? Function()? readAnimeLists,
  })  : _storage = storage,
        _secureStorage = secureStorage,
        _service = service,
        _isAuthenticated = isAuthenticated,
        _titleLanguage = titleLanguage,
        _readAnimeLists = readAnimeLists ?? (() => null),
        super(
          NotificationSettings(
            enabled: storage.getBool(
              LocalStorageService.keyNotificationsEnabled,
              defaultValue: false,
            ),
            airingReminders: storage.getBool(
              LocalStorageService.keyNotifAiringReminders,
              defaultValue: true,
            ),
            airingLeadMinutes:
                storage.getInt(LocalStorageService.keyNotifAiringLeadMinutes) ?? 0,
            anilistInbox: storage.getBool(
              LocalStorageService.keyNotifAnilistInbox,
              defaultValue: true,
            ),
            inboxReplies: storage.getBool(
              LocalStorageService.keyNotifInboxReplies,
              defaultValue: true,
            ),
            inboxSocial: storage.getBool(
              LocalStorageService.keyNotifInboxSocial,
              defaultValue: true,
            ),
            inboxAiring: storage.getBool(
              LocalStorageService.keyNotifInboxAiring,
              defaultValue: false,
            ),
            checkIntervalMinutes:
                storage.getInt(LocalStorageService.keyNotifCheckIntervalMinutes) ??
                    30,
          ),
        );

  Future<NotificationToggleResult> setMasterEnabled(
    bool enabled, {
    List<Map<String, dynamic>>? rawAnimeLists,
  }) async {
    if (!enabled) {
      state = state.copyWith(enabled: false);
      await _storage.setBool(LocalStorageService.keyNotificationsEnabled, false);
      await _service.cancelAll();
      return NotificationToggleResult.disabled;
    }

    final granted = await _service.requestPermission();
    if (!mounted) {
      return granted
          ? NotificationToggleResult.enabled
          : NotificationToggleResult.permissionDenied;
    }
    if (!granted) {
      state = state.copyWith(enabled: false);
      await _storage.setBool(LocalStorageService.keyNotificationsEnabled, false);
      return NotificationToggleResult.permissionDenied;
    }

    state = state.copyWith(enabled: true);
    await _storage.setBool(LocalStorageService.keyNotificationsEnabled, true);
    await syncNative(rawAnimeLists: rawAnimeLists);
    return NotificationToggleResult.enabled;
  }

  Future<void> setAiringReminders(bool value) async {
    state = state.copyWith(airingReminders: value);
    await _storage.setBool(LocalStorageService.keyNotifAiringReminders, value);
    await syncNative();
  }

  Future<void> setAiringLeadMinutes(int minutes) async {
    final safe = minutes.clamp(0, 180);
    state = state.copyWith(airingLeadMinutes: safe);
    await _storage.setInt(LocalStorageService.keyNotifAiringLeadMinutes, safe);
    await syncNative();
  }

  Future<void> setAnilistInbox(bool value) async {
    state = state.copyWith(anilistInbox: value);
    await _storage.setBool(LocalStorageService.keyNotifAnilistInbox, value);
    await syncNative();
  }

  Future<void> setInboxReplies(bool value) async {
    state = state.copyWith(inboxReplies: value);
    await _storage.setBool(LocalStorageService.keyNotifInboxReplies, value);
    await syncNative();
  }

  Future<void> setInboxSocial(bool value) async {
    state = state.copyWith(inboxSocial: value);
    await _storage.setBool(LocalStorageService.keyNotifInboxSocial, value);
    await syncNative();
  }

  Future<void> setInboxAiring(bool value) async {
    state = state.copyWith(inboxAiring: value);
    await _storage.setBool(LocalStorageService.keyNotifInboxAiring, value);
    await syncNative();
  }

  Future<void> setCheckIntervalMinutes(int minutes) async {
    final safe = minutes < 15 ? 15 : minutes;
    state = state.copyWith(checkIntervalMinutes: safe);
    await _storage.setInt(LocalStorageService.keyNotifCheckIntervalMinutes, safe);
    await syncNative();
  }

  /// Restores notification sub-preferences without force-enabling master alerts
  /// or bypassing Android notification permission prompts.
  Future<void> applyBackupPreferences({
    required bool airingReminders,
    required int airingLeadMinutes,
    required bool anilistInbox,
    required bool inboxReplies,
    required bool inboxSocial,
    required bool inboxAiring,
    required int checkIntervalMinutes,
  }) async {
    final safeLead = airingLeadMinutes.clamp(0, 180);
    final safeInterval = checkIntervalMinutes < 15 ? 15 : checkIntervalMinutes;
    state = state.copyWith(
      airingReminders: airingReminders,
      airingLeadMinutes: safeLead,
      anilistInbox: anilistInbox,
      inboxReplies: inboxReplies,
      inboxSocial: inboxSocial,
      inboxAiring: inboxAiring,
      checkIntervalMinutes: safeInterval,
    );
    await _storage.setBool(LocalStorageService.keyNotifAiringReminders, airingReminders);
    await _storage.setInt(LocalStorageService.keyNotifAiringLeadMinutes, safeLead);
    await _storage.setBool(LocalStorageService.keyNotifAnilistInbox, anilistInbox);
    await _storage.setBool(LocalStorageService.keyNotifInboxReplies, inboxReplies);
    await _storage.setBool(LocalStorageService.keyNotifInboxSocial, inboxSocial);
    await _storage.setBool(LocalStorageService.keyNotifInboxAiring, inboxAiring);
    await _storage.setInt(LocalStorageService.keyNotifCheckIntervalMinutes, safeInterval);
    if (state.enabled) {
      await syncNative();
    }
  }

  Future<void> syncNative({List<Map<String, dynamic>>? rawAnimeLists}) async {
    if (!state.enabled) {
      await _service.cancelAll();
      return;
    }

    final token = _isAuthenticated ? await _secureStorage.getAccessToken() : null;
    final cachedIds = _storage.getIntIdList(LocalStorageService.keyLastNotificationIds);
    int baselineLatestId = 0;
    for (final id in cachedIds) {
      if (id > baselineLatestId) baselineLatestId = id;
    }

    await _service.syncConfig(
      enabled: state.enabled,
      airingEnabled: state.airingReminders,
      inboxEnabled: state.anilistInbox && _isAuthenticated,
      intervalMinutes: state.checkIntervalMinutes,
      accessToken: token,
      allowReplies: state.inboxReplies,
      allowSocial: state.inboxSocial,
      allowAiring: state.inboxAiring,
      titleLanguage: _titleLanguage,
      baselineLatestId: baselineLatestId,
    );

    if (state.airingReminders) {
      final lists = rawAnimeLists ?? _readAnimeLists();
      if (lists != null) {
        final items = LocalNotificationService.extractUpcomingAiringReminders(
          rawMediaLists: lists,
          titleLanguage: _titleLanguage,
          leadMinutes: state.airingLeadMinutes,
        );
        await _service.scheduleAiringReminders(items);
      }
    }
  }

  Future<bool> sendTestNotification() async {
    if (!state.enabled) return false;
    final permitted = await _service.hasPermission();
    if (!permitted) return false;
    return _service.showTestNotification();
  }

  Future<void> openSystemSettings() => _service.openSystemSettings();
}
