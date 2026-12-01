import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Decorative ring style chosen when sealing a Mankai Character Oath.
enum OathRingStyle {
  sakuraBlossom,
  shinjuGold,
  twilightCrystal;

  String get id {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return 'sakura_blossom';
      case OathRingStyle.shinjuGold:
        return 'shinju_gold';
      case OathRingStyle.twilightCrystal:
        return 'twilight_crystal';
    }
  }

  String get displayName {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return 'Sakura Blossom';
      case OathRingStyle.shinjuGold:
        return 'Shinju Gold';
      case OathRingStyle.twilightCrystal:
        return 'Twilight Crystal';
    }
  }

  String get subtitle {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return 'Full bloom cherry petal & rose quartz';
      case OathRingStyle.shinjuGold:
        return 'Divine amber gold & Hero Club crest';
      case OathRingStyle.twilightCrystal:
        return 'Midnight violet & starlight prism';
    }
  }

  Color get primaryColor {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return const Color(0xFFF472B6);
      case OathRingStyle.shinjuGold:
        return const Color(0xFFFBBF24);
      case OathRingStyle.twilightCrystal:
        return const Color(0xFFC084FC);
    }
  }

  Color get secondaryColor {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return const Color(0xFFFBBF24);
      case OathRingStyle.shinjuGold:
        return const Color(0xFFFDE68A);
      case OathRingStyle.twilightCrystal:
        return const Color(0xFF38BDF8);
    }
  }

  LinearGradient get badgeGradient {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return const LinearGradient(
          colors: [Color(0xFF3E1838), Color(0xFF23112D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case OathRingStyle.shinjuGold:
        return const LinearGradient(
          colors: [Color(0xFF3A2610), Color(0xFF1F1622)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case OathRingStyle.twilightCrystal:
        return const LinearGradient(
          colors: [Color(0xFF221A48), Color(0xFF13132B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  IconData get icon {
    switch (this) {
      case OathRingStyle.sakuraBlossom:
        return Icons.local_florist_rounded;
      case OathRingStyle.shinjuGold:
        return Icons.workspace_premium_rounded;
      case OathRingStyle.twilightCrystal:
        return Icons.auto_awesome_rounded;
    }
  }

  static OathRingStyle fromId(String? id) {
    for (final value in OathRingStyle.values) {
      if (value.id == id || value.name == id) return value;
    }
    return OathRingStyle.sakuraBlossom;
  }
}

/// Certificate role & visual motif derived from AniList gender or chosen manually.
enum OathCertificateStyle {
  brideFloral,
  groomRoyal,
  belovedCelestial;

  String get id {
    switch (this) {
      case OathCertificateStyle.brideFloral:
        return 'bride_floral';
      case OathCertificateStyle.groomRoyal:
        return 'groom_royal';
      case OathCertificateStyle.belovedCelestial:
        return 'beloved_celestial';
    }
  }

  String get roleTag {
    switch (this) {
      case OathCertificateStyle.brideFloral:
        return 'BRIDE';
      case OathCertificateStyle.groomRoyal:
        return 'GROOM';
      case OathCertificateStyle.belovedCelestial:
        return 'BELOVED';
    }
  }

  String get shortLabel {
    switch (this) {
      case OathCertificateStyle.brideFloral:
        return 'Bride';
      case OathCertificateStyle.groomRoyal:
        return 'Groom';
      case OathCertificateStyle.belovedCelestial:
        return 'Beloved';
    }
  }

  String get styleLabel {
    switch (this) {
      case OathCertificateStyle.brideFloral:
        return 'Floral';
      case OathCertificateStyle.groomRoyal:
        return 'Royal';
      case OathCertificateStyle.belovedCelestial:
        return 'Celestial';
    }
  }

  String get displayName => '$shortLabel • $styleLabel';

  IconData get icon {
    switch (this) {
      case OathCertificateStyle.brideFloral:
        return Icons.local_florist_rounded;
      case OathCertificateStyle.groomRoyal:
        return Icons.shield_outlined;
      case OathCertificateStyle.belovedCelestial:
        return Icons.auto_awesome_rounded;
    }
  }

  OathRingStyle get defaultRingStyle {
    switch (this) {
      case OathCertificateStyle.brideFloral:
        return OathRingStyle.sakuraBlossom;
      case OathCertificateStyle.groomRoyal:
        return OathRingStyle.shinjuGold;
      case OathCertificateStyle.belovedCelestial:
        return OathRingStyle.twilightCrystal;
    }
  }

  static OathCertificateStyle fromAniListGender(String? gender) {
    final normalized = (gender ?? '').trim().toLowerCase();
    if (normalized == 'female') return OathCertificateStyle.brideFloral;
    if (normalized == 'male') return OathCertificateStyle.groomRoyal;
    return OathCertificateStyle.belovedCelestial;
  }

  static OathCertificateStyle fromId(String? id, {String? fallbackGender}) {
    for (final value in OathCertificateStyle.values) {
      if (value.id == id || value.name == id) return value;
    }
    return fromAniListGender(fallbackGender);
  }
}

/// Persistent local record for a character married via Mankai Oath.
class CharacterOath extends Equatable {
  static const int maxVowLength = 140;

  /// Normalizes whitespace/newlines and clamps vows to [maxVowLength].
  static String sanitizeVow(String raw) {
    final normalized = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= maxVowLength) return normalized;
    return normalized.substring(0, maxVowLength).trimRight();
  }

  final int characterId;
  final String characterName;
  final String? characterNativeName;
  final String? characterImageUrl;
  final String? primaryMediaTitle;
  final int? birthMonth;
  final int? birthDay;
  final String? characterGender;
  final OathCertificateStyle certificateStyle;
  final OathRingStyle ringStyle;
  final String vowMessage;
  final DateTime marriedAt;
  final String? partnerNickname;

  const CharacterOath({
    required this.characterId,
    required this.characterName,
    this.characterNativeName,
    this.characterImageUrl,
    this.primaryMediaTitle,
    this.birthMonth,
    this.birthDay,
    this.characterGender,
    this.certificateStyle = OathCertificateStyle.belovedCelestial,
    required this.ringStyle,
    required this.vowMessage,
    required this.marriedAt,
    this.partnerNickname,
  });

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// 1-based number of calendar days together since [marriedAt].
  int daysTogether([DateTime? now]) {
    final today = _dateOnly(now ?? DateTime.now());
    final start = _dateOnly(marriedAt);
    final diff = today.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  /// True when today matches the wedding month & day and at least one year/day has passed.
  bool isAnniversaryToday([DateTime? now]) {
    final ref = now ?? DateTime.now();
    return daysTogether(ref) > 1 &&
        ref.month == marriedAt.month &&
        ref.day == marriedAt.day;
  }

  /// True when AniList provides a birth month & day matching [now].
  bool isCharacterBirthdayToday([DateTime? now]) {
    if (birthMonth == null || birthDay == null) return false;
    final ref = now ?? DateTime.now();
    return ref.month == birthMonth && ref.day == birthDay;
  }

  /// Number of calendar days until the next wedding anniversary (safely handles Feb 29).
  int daysUntilNextAnniversary([DateTime? now]) {
    final today = _dateOnly(now ?? DateTime.now());
    DateTime candidateForYear(int year) {
      final lastDayOfMonth = DateTime(year, marriedAt.month + 1, 0).day;
      final clampedDay = marriedAt.day > lastDayOfMonth ? lastDayOfMonth : marriedAt.day;
      return DateTime(year, marriedAt.month, clampedDay);
    }

    var target = candidateForYear(today.year);
    if (!target.isAfter(today)) {
      target = candidateForYear(today.year + 1);
    }
    return target.difference(today).inDays;
  }

  /// Deterministic ornamental certificate serial code.
  String get certificateNumber =>
      'MK-${marriedAt.year}-${characterId.toString().padLeft(5, '0')}';

  CharacterOath copyWith({
    String? characterName,
    String? characterNativeName,
    String? characterImageUrl,
    String? primaryMediaTitle,
    int? birthMonth,
    int? birthDay,
    String? characterGender,
    OathCertificateStyle? certificateStyle,
    OathRingStyle? ringStyle,
    String? vowMessage,
    DateTime? marriedAt,
    String? partnerNickname,
  }) {
    return CharacterOath(
      characterId: characterId,
      characterName: characterName ?? this.characterName,
      characterNativeName: characterNativeName ?? this.characterNativeName,
      characterImageUrl: characterImageUrl ?? this.characterImageUrl,
      primaryMediaTitle: primaryMediaTitle ?? this.primaryMediaTitle,
      birthMonth: birthMonth ?? this.birthMonth,
      birthDay: birthDay ?? this.birthDay,
      characterGender: characterGender ?? this.characterGender,
      certificateStyle: certificateStyle ?? this.certificateStyle,
      ringStyle: ringStyle ?? this.ringStyle,
      vowMessage: vowMessage ?? this.vowMessage,
      marriedAt: marriedAt ?? this.marriedAt,
      partnerNickname: partnerNickname ?? this.partnerNickname,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'characterId': characterId,
      'characterName': characterName,
      'characterNativeName': characterNativeName,
      'characterImageUrl': characterImageUrl,
      'primaryMediaTitle': primaryMediaTitle,
      'birthMonth': birthMonth,
      'birthDay': birthDay,
      'characterGender': characterGender,
      'certificateStyle': certificateStyle.id,
      'ringStyle': ringStyle.id,
      'vowMessage': vowMessage,
      'marriedAt': marriedAt.toIso8601String(),
      'partnerNickname': partnerNickname,
    };
  }

  static CharacterOath? fromJson(Map<String, dynamic> json) {
    final idRaw = json['characterId'];
    final characterId = idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '');
    final name = (json['characterName'] as String?)?.trim() ?? '';
    if (characterId == null || characterId <= 0 || name.isEmpty) return null;

    final parsedDate =
        DateTime.tryParse(json['marriedAt'] as String? ?? '') ?? DateTime.now();
    final sanitizedVow = sanitizeVow(json['vowMessage'] as String? ?? '');
    final gender = (json['characterGender'] as String?)?.trim();
    return CharacterOath(
      characterId: characterId,
      characterName: name,
      characterNativeName: json['characterNativeName'] as String?,
      characterImageUrl: json['characterImageUrl'] as String?,
      primaryMediaTitle: json['primaryMediaTitle'] as String?,
      birthMonth: json['birthMonth'] is int
          ? json['birthMonth'] as int
          : int.tryParse(json['birthMonth']?.toString() ?? ''),
      birthDay: json['birthDay'] is int
          ? json['birthDay'] as int
          : int.tryParse(json['birthDay']?.toString() ?? ''),
      characterGender: (gender != null && gender.isNotEmpty) ? gender : null,
      certificateStyle: OathCertificateStyle.fromId(
        json['certificateStyle'] as String?,
        fallbackGender: gender,
      ),
      ringStyle: OathRingStyle.fromId(json['ringStyle'] as String?),
      vowMessage: sanitizedVow.isNotEmpty
          ? sanitizedVow
          : 'In full bloom, forever yours.',
      marriedAt: parsedDate,
      partnerNickname: (json['partnerNickname'] as String?)?.trim(),
    );
  }

  @override
  List<Object?> get props => [
        characterId,
        characterName,
        characterNativeName,
        characterImageUrl,
        primaryMediaTitle,
        birthMonth,
        birthDay,
        characterGender,
        certificateStyle,
        ringStyle,
        vowMessage,
        marriedAt,
        partnerNickname,
      ];
}

/// Complete state of all sealed Character Oaths and primary partner.
class OathState extends Equatable {
  final List<CharacterOath> oaths;
  final int? primaryCharacterId;

  const OathState({
    this.oaths = const [],
    this.primaryCharacterId,
  });

  CharacterOath? get primaryOath {
    if (oaths.isEmpty) return null;
    if (primaryCharacterId != null) {
      for (final oath in oaths) {
        if (oath.characterId == primaryCharacterId) return oath;
      }
    }
    return oaths.first;
  }

  bool isMarriedTo(int characterId) =>
      oaths.any((o) => o.characterId == characterId);

  CharacterOath? oathFor(int characterId) {
    for (final oath in oaths) {
      if (oath.characterId == characterId) return oath;
    }
    return null;
  }

  /// Summarizes unique completed entries and repeat counts across AniList Anime
  /// and Manga collections while ignoring custom lists to prevent double counting.
  static ({int uniqueCompleted, int totalRepeats, int effectiveTotal})
      summarizeAniListCompletions(
    List<dynamic>? animeGroups,
    List<dynamic>? mangaGroups,
  ) {
    var uniqueCompleted = 0;
    var totalRepeats = 0;

    void processCollection(List<dynamic>? groups) {
      if (groups == null) return;
      final seenIds = <int>{};
      for (final rawGroup in groups) {
        if (rawGroup is! Map) continue;
        if (rawGroup['isCustomList'] == true) continue;
        final groupStatus =
            (rawGroup['status'] as String? ?? '').toUpperCase();
        final entries = rawGroup['entries'] as List?;
        if (entries == null) continue;

        for (final rawEntry in entries) {
          if (rawEntry is! Map) continue;
          final media = rawEntry['media'] as Map?;
          final rawId = media?['id'] ?? rawEntry['id'];
          final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
          if (id != null && !seenIds.add(id)) continue;

          final entryStatus =
              (rawEntry['status'] as String? ?? groupStatus).toUpperCase();
          final rawRepeat = rawEntry['repeat'];
          final repeat = rawRepeat is int
              ? rawRepeat
              : (int.tryParse(rawRepeat?.toString() ?? '') ?? 0);
          final safeRepeat = repeat < 0 ? 0 : repeat;

          if (entryStatus == 'COMPLETED' || entryStatus == 'REPEATING') {
            uniqueCompleted += 1;
            totalRepeats += safeRepeat;
          } else if (safeRepeat > 0) {
            totalRepeats += safeRepeat;
          }
        }
      }
    }

    processCollection(animeGroups);
    processCollection(mangaGroups);

    return (
      uniqueCompleted: uniqueCompleted,
      totalRepeats: totalRepeats,
      effectiveTotal: uniqueCompleted + totalRepeats,
    );
  }

  /// Calculates total unlocked Promise Ring slots from completed + repeat count.
  static int unlockedRingSlots({required int completedCount}) {
    final safe = completedCount < 0 ? 0 : completedCount;
    return (safe ~/ 50) + 1;
  }

  static const List<String> _bondTitles = [
    'First Blossom',
    'Warm Resonance',
    'Petal Promise',
    'Hero Club Bond',
    'Starlight Vow',
    'Radiant Trust',
    'Sacred Devotion',
    'Twin Spirits',
    'Shinju Blessing',
    'Full Bloom Eternal',
  ];

  /// Computes Bond Level (`Lv.1`..`Lv.10`), poetic title, and progress toward next level.
  static ({int level, String title, double progress}) computeBondLevel({
    required int daysTogether,
    required int sharedCompletedMedia,
  }) {
    final safeDays = daysTogether < 1 ? 1 : daysTogether;
    final safeMedia = sharedCompletedMedia < 0 ? 0 : sharedCompletedMedia;
    final totalPoints = ((safeDays - 1) * 4) + (safeMedia * 18);

    const thresholds = [0, 20, 50, 90, 145, 215, 300, 410, 550, 720];
    var level = 1;
    for (var i = thresholds.length - 1; i >= 0; i--) {
      if (totalPoints >= thresholds[i]) {
        level = i + 1;
        break;
      }
    }

    double progress;
    if (level >= thresholds.length) {
      progress = 1.0;
    } else {
      final currentFloor = thresholds[level - 1];
      final nextTarget = thresholds[level];
      progress = ((totalPoints - currentFloor) / (nextTarget - currentFloor))
          .clamp(0.0, 1.0);
    }

    return (
      level: level,
      title: _bondTitles[level - 1],
      progress: progress,
    );
  }

  OathState copyWith({
    List<CharacterOath>? oaths,
    int? primaryCharacterId,
    bool clearPrimary = false,
  }) {
    return OathState(
      oaths: oaths ?? this.oaths,
      primaryCharacterId:
          clearPrimary ? null : (primaryCharacterId ?? this.primaryCharacterId),
    );
  }

  @override
  List<Object?> get props => [oaths, primaryCharacterId];
}
