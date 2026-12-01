import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/text_util.dart';

final localNotificationServiceProvider = Provider<LocalNotificationService>((ref) {
  return LocalNotificationService.instance;
});

@immutable
class AiringReminderItem {
  final int mediaId;
  final int episode;
  final String animeTitle;
  final int airingAtEpochSec;
  final int triggerAtEpochMs;
  final int leadMinutes;

  const AiringReminderItem({
    required this.mediaId,
    required this.episode,
    required this.animeTitle,
    required this.airingAtEpochSec,
    required this.triggerAtEpochMs,
    required this.leadMinutes,
  });

  int get alarmId => ((mediaId * 1000) + episode).abs() & 0x7FFFFFFF;

  Map<String, dynamic> toJson() => {
        'id': alarmId,
        'mediaId': mediaId,
        'episode': episode,
        'title': animeTitle,
        'leadMinutes': leadMinutes,
        'triggerAtMillis': triggerAtEpochMs,
      };
}

class LocalNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.tomiprastiyo.mankai/notifications');

  static final LocalNotificationService instance = LocalNotificationService();

  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  bool _initialized = false;

  Stream<String> get onNotificationTap => _tapController.stream;

  void init() {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationTap') {
        final route = call.arguments as String?;
        if (route != null && route.isNotEmpty) {
          _tapController.add(route);
        }
      }
    });
  }

  /// Extracts upcoming episode airing reminders from raw AniList anime lists.
  ///
  /// Only considers `CURRENT` and `REPEATING` entries whose trigger time falls
  /// between now and the next 7 days, sorted soonest-first.
  static List<AiringReminderItem> extractUpcomingAiringReminders({
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    required int leadMinutes,
    DateTime? now,
    int maxCount = 30,
  }) {
    final clock = now ?? DateTime.now();
    final nowMs = clock.millisecondsSinceEpoch;
    final nowSec = nowMs ~/ 1000;
    final maxTriggerMs = nowMs + const Duration(days: 7).inMilliseconds;
    final leadMs = leadMinutes.clamp(0, 180) * 60 * 1000;

    final List<AiringReminderItem> items = [];
    final Set<String> seenKeys = {};

    for (final group in rawMediaLists) {
      final groupStatus = (group['status'] as String?)?.toUpperCase() ?? '';
      final entries =
          (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final entry in entries) {
        final status = (entry['status'] as String? ?? groupStatus).toUpperCase();
        if (status != 'CURRENT' && status != 'REPEATING') continue;

        final media = entry['media'] as Map<String, dynamic>?;
        final mediaId = (media?['id'] as num?)?.toInt();
        final next = media?['nextAiringEpisode'] as Map<String, dynamic>?;
        final episode = (next?['episode'] as num?)?.toInt();
        if (mediaId == null || mediaId <= 0 || episode == null || episode <= 0) {
          continue;
        }

        int? airingAtSec = (next?['airingAt'] as num?)?.toInt();
        if (airingAtSec == null || airingAtSec <= 0) {
          final timeUntil = (next?['timeUntilAiring'] as num?)?.toInt();
          if (timeUntil != null && timeUntil > 0) {
            airingAtSec = nowSec + timeUntil;
          }
        }
        if (airingAtSec == null || airingAtSec <= 0) continue;

        final triggerAtMs = (airingAtSec * 1000) - leadMs;
        if (triggerAtMs <= nowMs || triggerAtMs > maxTriggerMs) continue;

        final dedupKey = '$mediaId:$episode';
        if (!seenKeys.add(dedupKey)) continue;

        final title = TextUtil.getPreferredTitle(
          media?['title'] as Map<String, dynamic>?,
          preference: titleLanguage,
        );

        items.add(
          AiringReminderItem(
            mediaId: mediaId,
            episode: episode,
            animeTitle: title,
            airingAtEpochSec: airingAtSec,
            triggerAtEpochMs: triggerAtMs,
            leadMinutes: leadMinutes,
          ),
        );
      }
    }

    items.sort((a, b) {
      final cmp = a.triggerAtEpochMs.compareTo(b.triggerAtEpochMs);
      if (cmp != 0) return cmp;
      return a.mediaId.compareTo(b.mediaId);
    });

    if (items.length > maxCount) {
      return items.sublist(0, maxCount);
    }
    return items;
  }

  Future<bool> hasPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('hasPermission');
      return res ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('requestPermission');
      return res ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openSystemSettings() async {
    try {
      await _channel.invokeMethod<void>('openSystemSettings');
    } on MissingPluginException {
      // No-op in unit tests
    } on PlatformException {
      // Ignore platform errors
    }
  }

  Future<bool> showTestNotification({
    String title = 'Mankai Notifications Active',
    String body = 'Episode reminders and AniList background alerts are enabled.',
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('showTestNotification', {
        'title': title,
        'body': body,
      });
      return res ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> syncConfig({
    required bool enabled,
    required bool airingEnabled,
    required bool inboxEnabled,
    required int intervalMinutes,
    required String? accessToken,
    required bool allowReplies,
    required bool allowSocial,
    required bool allowAiring,
    required String titleLanguage,
    required int baselineLatestId,
  }) async {
    try {
      await _channel.invokeMethod<void>('syncConfig', {
        'enabled': enabled,
        'airingEnabled': airingEnabled,
        'inboxEnabled': inboxEnabled,
        'intervalMinutes': intervalMinutes,
        'accessToken': accessToken,
        'allowReplies': allowReplies,
        'allowSocial': allowSocial,
        'allowAiring': allowAiring,
        'titleLanguage': titleLanguage,
        'baselineLatestId': baselineLatestId,
      });
    } on MissingPluginException {
      // No-op in unit tests
    } on PlatformException {
      // Ignore platform errors
    }
  }

  Future<void> scheduleAiringReminders(List<AiringReminderItem> items) async {
    try {
      final jsonStr = jsonEncode([for (final item in items) item.toJson()]);
      await _channel.invokeMethod<void>('scheduleAiringReminders', {
        'alarmsJson': jsonStr,
      });
    } on MissingPluginException {
      // No-op in unit tests
    } on PlatformException {
      // Ignore platform errors
    }
  }

  Future<void> cancelAll() async {
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } on MissingPluginException {
      // No-op in unit tests
    } on PlatformException {
      // Ignore platform errors
    }
  }

  Future<String?> getInitialRoute() async {
    try {
      return await _channel.invokeMethod<String>('getInitialRoute');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
