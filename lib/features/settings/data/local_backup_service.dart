import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/madoka_assets.dart';
import '../../../core/constants/pripri_assets.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../oath/domain/oath_model.dart';

class LocalBackupException implements Exception {
  final String message;

  const LocalBackupException(this.message);

  @override
  String toString() => message;
}

/// Non-secret user preferences included in local Mankai backups.
/// Strictly excludes OAuth tokens, credentials, and Recent Searches.
class MankaiBackupPreferences extends Equatable {
  final String themeMode;
  final String yuyuyuHeroineId;
  final String pripriAgentId;
  final String madokaCharacterId;
  final bool yuyuyuAmbientWallpaper;
  final bool yuyuyuSubtlePetals;
  final String titleLanguage;
  final bool displayAdultContent;
  final bool notifAiringReminders;
  final int notifAiringLeadMinutes;
  final bool notifAnilistInbox;
  final bool notifInboxReplies;
  final bool notifInboxSocial;
  final bool notifInboxAiring;
  final int notifCheckIntervalMinutes;

  const MankaiBackupPreferences({
    this.themeMode = 'yuyuyu',
    this.yuyuyuHeroineId = 'yuuna',
    this.pripriAgentId = 'ange',
    this.madokaCharacterId = 'homura',
    this.yuyuyuAmbientWallpaper = false,
    this.yuyuyuSubtlePetals = true,
    this.titleLanguage = 'ROMAJI',
    this.displayAdultContent = false,
    this.notifAiringReminders = true,
    this.notifAiringLeadMinutes = 0,
    this.notifAnilistInbox = true,
    this.notifInboxReplies = true,
    this.notifInboxSocial = true,
    this.notifInboxAiring = false,
    this.notifCheckIntervalMinutes = 30,
  });

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode,
        'yuyuyuHeroineId': yuyuyuHeroineId,
        'pripriAgentId': pripriAgentId,
        'madokaCharacterId': madokaCharacterId,
        'yuyuyuAmbientWallpaper': yuyuyuAmbientWallpaper,
        'yuyuyuSubtlePetals': yuyuyuSubtlePetals,
        'titleLanguage': titleLanguage,
        'displayAdultContent': displayAdultContent,
        'notifAiringReminders': notifAiringReminders,
        'notifAiringLeadMinutes': notifAiringLeadMinutes,
        'notifAnilistInbox': notifAnilistInbox,
        'notifInboxReplies': notifInboxReplies,
        'notifInboxSocial': notifInboxSocial,
        'notifInboxAiring': notifInboxAiring,
        'notifCheckIntervalMinutes': notifCheckIntervalMinutes,
      };

  factory MankaiBackupPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MankaiBackupPreferences();

    final rawTheme = (json['themeMode'] as String?)?.trim().toLowerCase();
    const themeAliases = {
      'yuyuyu': 'yuyuyu',
      'princessprincipal': 'princessPrincipal',
      'madoka': 'madoka',
      'dark': 'dark',
      'light': 'light',
      'system': 'system',
    };
    final themeMode = themeAliases[rawTheme] ?? 'yuyuyu';

    final rawHeroine = (json['yuyuyuHeroineId'] as String?)?.trim();
    final heroineId = YuYuYuAssets.byId(rawHeroine).id;

    final rawAgent = (json['pripriAgentId'] as String?)?.trim();
    final pripriAgentId = PriPriAssets.byId(rawAgent).id;

    final rawMadoka = (json['madokaCharacterId'] as String?)?.trim();
    final madokaCharacterId = MadokaAssets.byId(rawMadoka).id;

    final rawLang = (json['titleLanguage'] as String?)?.trim().toUpperCase();
    const validLangs = {'ROMAJI', 'ENGLISH', 'NATIVE'};
    final titleLanguage = validLangs.contains(rawLang) ? rawLang! : 'ROMAJI';

    final lead = (json['notifAiringLeadMinutes'] as num?)?.toInt() ?? 0;
    final interval = (json['notifCheckIntervalMinutes'] as num?)?.toInt() ?? 30;

    return MankaiBackupPreferences(
      themeMode: themeMode,
      yuyuyuHeroineId: heroineId,
      pripriAgentId: pripriAgentId,
      madokaCharacterId: madokaCharacterId,
      yuyuyuAmbientWallpaper: json['yuyuyuAmbientWallpaper'] == true,
      yuyuyuSubtlePetals: json['yuyuyuSubtlePetals'] is bool
          ? json['yuyuyuSubtlePetals'] as bool
          : true,
      titleLanguage: titleLanguage,
      displayAdultContent: json['displayAdultContent'] == true,
      notifAiringReminders: json['notifAiringReminders'] is bool
          ? json['notifAiringReminders'] as bool
          : true,
      notifAiringLeadMinutes: lead.clamp(0, 180),
      notifAnilistInbox: json['notifAnilistInbox'] is bool
          ? json['notifAnilistInbox'] as bool
          : true,
      notifInboxReplies: json['notifInboxReplies'] is bool
          ? json['notifInboxReplies'] as bool
          : true,
      notifInboxSocial: json['notifInboxSocial'] is bool
          ? json['notifInboxSocial'] as bool
          : true,
      notifInboxAiring: json['notifInboxAiring'] is bool
          ? json['notifInboxAiring'] as bool
          : false,
      notifCheckIntervalMinutes: interval < 15 ? 15 : interval,
    );
  }

  @override
  List<Object?> get props => [
        themeMode,
        yuyuyuHeroineId,
        pripriAgentId,
        madokaCharacterId,
        yuyuyuAmbientWallpaper,
        yuyuyuSubtlePetals,
        titleLanguage,
        displayAdultContent,
        notifAiringReminders,
        notifAiringLeadMinutes,
        notifAnilistInbox,
        notifInboxReplies,
        notifInboxSocial,
        notifInboxAiring,
        notifCheckIntervalMinutes,
      ];
}

class MankaiBackupData extends Equatable {
  final int schemaVersion;
  final String app;
  final DateTime exportedAt;
  final String appVersion;
  final List<CharacterOath> oaths;
  final int? primaryOathCharacterId;
  final MankaiBackupPreferences preferences;
  final int skippedInvalidOathCount;

  const MankaiBackupData({
    this.schemaVersion = LocalBackupService.currentSchemaVersion,
    this.app = LocalBackupService.appIdentifier,
    required this.exportedAt,
    required this.appVersion,
    required this.oaths,
    this.primaryOathCharacterId,
    required this.preferences,
    this.skippedInvalidOathCount = 0,
  });

  CharacterOath? get primaryOath {
    if (oaths.isEmpty) return null;
    if (primaryOathCharacterId != null) {
      for (final oath in oaths) {
        if (oath.characterId == primaryOathCharacterId) return oath;
      }
    }
    return oaths.first;
  }

  @override
  List<Object?> get props => [
        schemaVersion,
        app,
        exportedAt,
        appVersion,
        oaths,
        primaryOathCharacterId,
        preferences,
        skippedInvalidOathCount,
      ];
}

class LocalBackupService {
  LocalBackupService._();

  static const int currentSchemaVersion = 1;
  static const String appIdentifier = 'Mankai';
  static const MethodChannel _channel =
      MethodChannel('com.tomiprastiyo.mankai/backup');

  static String defaultBackupFileName([DateTime? now]) {
    final dt = (now ?? DateTime.now()).toLocal();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return 'mankai-backup-$y$m$d.json';
  }

  /// Encodes strictly whitelisted, non-secret backup fields to formatted JSON.
  static String encodeBackup(MankaiBackupData data) {
    final payload = <String, dynamic>{
      'app': appIdentifier,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': data.exportedAt.toUtc().toIso8601String(),
      'appVersion': data.appVersion,
      'oaths': [for (final oath in data.oaths) oath.toJson()],
      'primaryOathCharacterId': data.primaryOathCharacterId,
      'preferences': data.preferences.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses and validates a Mankai backup JSON string.
  /// Throws [LocalBackupException] if malformed or unsupported.
  static MankaiBackupData decodeAndValidate(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const LocalBackupException('Backup content is empty.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      throw const LocalBackupException(
        'Invalid JSON format. Please select a valid Mankai backup file.',
      );
    }

    if (decoded is! Map) {
      throw const LocalBackupException(
        'Invalid backup structure. Expected a JSON object.',
      );
    }
    final map = decoded is Map<String, dynamic>
        ? decoded
        : Map<String, dynamic>.from(decoded);

    final appName = (map['app'] as String?)?.trim();
    if (appName != appIdentifier) {
      throw const LocalBackupException(
        'This file is not a valid Mankai backup.',
      );
    }

    final schemaRaw = map['schemaVersion'];
    final schemaVersion = schemaRaw is int ? schemaRaw : -1;
    if (schemaVersion < 1 || schemaVersion > currentSchemaVersion) {
      throw LocalBackupException(
        'Unsupported backup version ($schemaRaw). Please update Mankai.',
      );
    }

    final exportedAt =
        DateTime.tryParse(map['exportedAt'] as String? ?? '') ?? DateTime.now();
    final appVersion = (map['appVersion'] as String?)?.trim() ?? 'unknown';

    final rawOaths = map['oaths'];
    final parsedOaths = <CharacterOath>[];
    final seenIds = <int>{};
    var skippedCount = 0;

    if (rawOaths is List) {
      for (final item in rawOaths) {
        if (item is! Map) {
          skippedCount++;
          continue;
        }
        final oath = CharacterOath.fromJson(
          item is Map<String, dynamic> ? item : Map<String, dynamic>.from(item),
        );
        if (oath == null) {
          skippedCount++;
          continue;
        }
        if (seenIds.add(oath.characterId)) {
          parsedOaths.add(oath);
        }
      }
    }

    final rawPrimary = map['primaryOathCharacterId'];
    final parsedPrimary = rawPrimary is int
        ? rawPrimary
        : int.tryParse(rawPrimary?.toString() ?? '');
    final validPrimary = (parsedPrimary != null &&
            parsedOaths.any((o) => o.characterId == parsedPrimary))
        ? parsedPrimary
        : (parsedOaths.isNotEmpty ? parsedOaths.first.characterId : null);

    final rawPrefs = map['preferences'];
    final prefsMap = rawPrefs is Map
        ? (rawPrefs is Map<String, dynamic>
            ? rawPrefs
            : Map<String, dynamic>.from(rawPrefs))
        : null;

    return MankaiBackupData(
      schemaVersion: schemaVersion,
      app: appName!,
      exportedAt: exportedAt,
      appVersion: appVersion,
      oaths: parsedOaths,
      primaryOathCharacterId: validPrimary,
      preferences: MankaiBackupPreferences.fromJson(prefsMap),
      skippedInvalidOathCount: skippedCount,
    );
  }

  /// Combines existing and incoming Oaths safely in either Merge or Replace mode.
  static ({
    List<CharacterOath> oaths,
    int? primaryCharacterId,
    int addedCount,
  }) mergeOaths({
    required List<CharacterOath> existing,
    required int? existingPrimaryId,
    required List<CharacterOath> incoming,
    required int? incomingPrimaryId,
    required bool replaceExisting,
  }) {
    if (replaceExisting) {
      final dedup = <CharacterOath>[];
      final seen = <int>{};
      for (final oath in incoming) {
        if (seen.add(oath.characterId)) {
          dedup.add(oath);
        }
      }
      final validPrimary = (incomingPrimaryId != null &&
              dedup.any((o) => o.characterId == incomingPrimaryId))
          ? incomingPrimaryId
          : (dedup.isNotEmpty ? dedup.first.characterId : null);
      return (
        oaths: dedup,
        primaryCharacterId: validPrimary,
        addedCount: dedup.length,
      );
    }

    final merged = List<CharacterOath>.from(existing);
    final existingIds = {for (final o in existing) o.characterId};
    var added = 0;

    for (final oath in incoming) {
      if (existingIds.add(oath.characterId)) {
        merged.add(oath);
        added++;
      }
    }

    int? validPrimary;
    if (merged.isEmpty) {
      validPrimary = null;
    } else if (existingPrimaryId != null &&
        merged.any((o) => o.characterId == existingPrimaryId)) {
      validPrimary = existingPrimaryId;
    } else if (incomingPrimaryId != null &&
        merged.any((o) => o.characterId == incomingPrimaryId)) {
      validPrimary = incomingPrimaryId;
    } else {
      validPrimary = merged.first.characterId;
    }

    return (
      oaths: merged,
      primaryCharacterId: validPrimary,
      addedCount: added,
    );
  }

  /// Opens Android SAF document creator to save [jsonContent].
  /// Returns `true` if saved, `false` if cancelled, or `null` if unavailable.
  static Future<bool?> saveBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('saveBackupFile', {
        'fileName': fileName,
        'jsonContent': jsonContent,
      });
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      throw LocalBackupException(e.message ?? 'Failed to save backup file.');
    }
  }

  /// Opens Android SAF document picker to read a backup JSON file.
  /// Returns `null` if cancelled or unsupported.
  static Future<String?> pickBackupFile() async {
    try {
      return await _channel.invokeMethod<String>('pickBackupFile');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      throw LocalBackupException(e.message ?? 'Failed to read backup file.');
    }
  }
}
