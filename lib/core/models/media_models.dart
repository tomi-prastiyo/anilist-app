import 'package:equatable/equatable.dart';

/// Reads a JSON map safely from a dynamic value.
Map<String, dynamic>? _asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

/// Reads a nullable integer defensively from JSON (`int` or `double`).
int? _asInt(Object? value) => value is num ? value.toInt() : null;

/// Reads a nullable double defensively from JSON (`int` or `double`).
double? _asDouble(Object? value) => value is num ? value.toDouble() : null;

/// Reads a nullable string without throwing on unexpected types.
String? _asString(Object? value) => value is String ? value : null;

/// Returns the first non-blank string from [candidates], or `null`.
String? _firstNonBlank(Iterable<String?> candidates) {
  for (final value in candidates) {
    if (value != null && value.trim().isNotEmpty) return value;
  }
  return null;
}

/// Immutable representation of AniList's `MediaTitle` object.
class MediaTitle extends Equatable {
  final String? romaji;
  final String? english;
  final String? native;
  final String? userPreferred;

  const MediaTitle({
    this.romaji,
    this.english,
    this.native,
    this.userPreferred,
  });

  factory MediaTitle.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MediaTitle();
    return MediaTitle(
      romaji: _asString(json['romaji']),
      english: _asString(json['english']),
      native: _asString(json['native']),
      userPreferred: _asString(json['userPreferred']),
    );
  }

  /// Selects the preferred title string for the user's language setting.
  String preferred(String preference) {
    final Iterable<String?> order = switch (preference.toUpperCase()) {
      'ENGLISH' => [english, romaji, userPreferred, native],
      'NATIVE' => [native, romaji, userPreferred, english],
      _ => [romaji, english, userPreferred, native],
    };
    return _firstNonBlank(order) ?? 'Unknown';
  }

  Map<String, dynamic> toJson() => {
        if (romaji != null) 'romaji': romaji,
        if (english != null) 'english': english,
        if (native != null) 'native': native,
        if (userPreferred != null) 'userPreferred': userPreferred,
      };

  @override
  List<Object?> get props => [romaji, english, native, userPreferred];
}

/// Immutable representation of AniList's `MediaCoverImage` object.
class MediaCoverImage extends Equatable {
  final String? extraLarge;
  final String? large;
  final String? medium;
  final String? color;

  const MediaCoverImage({
    this.extraLarge,
    this.large,
    this.medium,
    this.color,
  });

  factory MediaCoverImage.fromJson(Map<String, dynamic> json) {
    return MediaCoverImage(
      extraLarge: _asString(json['extraLarge']),
      large: _asString(json['large']),
      medium: _asString(json['medium']),
      color: _asString(json['color']),
    );
  }

  /// Parses [json] when non-empty; otherwise returns `null`.
  static MediaCoverImage? tryFromJson(Object? json) {
    final map = _asJsonMap(json);
    if (map == null || map.isEmpty) return null;
    return MediaCoverImage.fromJson(map);
  }

  /// Highest-resolution cover URL available.
  String? get bestUrl => _firstNonBlank([extraLarge, large, medium]);

  Map<String, dynamic> toJson() => {
        if (extraLarge != null) 'extraLarge': extraLarge,
        if (large != null) 'large': large,
        if (medium != null) 'medium': medium,
        if (color != null) 'color': color,
      };

  @override
  List<Object?> get props => [extraLarge, large, medium, color];
}

/// Immutable representation of AniList's `AiringSchedule` / `nextAiringEpisode`.
class NextAiringEpisode extends Equatable {
  final int episode;
  final int? airingAt;
  final int? timeUntilAiring;

  const NextAiringEpisode({
    required this.episode,
    this.airingAt,
    this.timeUntilAiring,
  });

  factory NextAiringEpisode.fromJson(Map<String, dynamic> json) {
    return NextAiringEpisode(
      episode: _asInt(json['episode']) ?? 0,
      airingAt: _asInt(json['airingAt']),
      timeUntilAiring: _asInt(json['timeUntilAiring']),
    );
  }

  /// Parses a valid upcoming episode record, returning `null` if required
  /// episode or timing fields are absent.
  static NextAiringEpisode? tryFromJson(Object? json) {
    final map = _asJsonMap(json);
    if (map == null || map.isEmpty) return null;
    final episode = _asInt(map['episode']);
    final airingAt = _asInt(map['airingAt']);
    final timeUntilAiring = _asInt(map['timeUntilAiring']);
    if (episode == null ||
        episode <= 0 ||
        (airingAt == null && timeUntilAiring == null)) {
      return null;
    }
    return NextAiringEpisode(
      episode: episode,
      airingAt: airingAt,
      timeUntilAiring: timeUntilAiring,
    );
  }

  /// Resolves the target epoch time in seconds, falling back to
  /// `now + timeUntilAiring` when `airingAt` is missing or non-positive.
  int? resolvedAiringAt({DateTime? now}) {
    if (airingAt != null && airingAt! > 0) return airingAt;
    if (timeUntilAiring != null && timeUntilAiring! > 0) {
      final nowSec = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
      return nowSec + timeUntilAiring!;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'episode': episode,
        if (airingAt != null) 'airingAt': airingAt,
        if (timeUntilAiring != null) 'timeUntilAiring': timeUntilAiring,
      };

  @override
  List<Object?> get props => [episode, airingAt, timeUntilAiring];
}

/// Immutable representation of AniList's `FuzzyDate` object.
class FuzzyDate extends Equatable {
  final int? year;
  final int? month;
  final int? day;

  const FuzzyDate({this.year, this.month, this.day});

  factory FuzzyDate.fromJson(Map<String, dynamic> json) {
    return FuzzyDate(
      year: _asInt(json['year']),
      month: _asInt(json['month']),
      day: _asInt(json['day']),
    );
  }

  /// Parses [json] when it is a map containing at least one date component.
  static FuzzyDate? tryFromJson(Object? json) {
    final map = _asJsonMap(json);
    if (map == null || map.isEmpty) return null;
    final parsed = FuzzyDate.fromJson(map);
    return parsed.isPopulated ? parsed : null;
  }

  bool get isPopulated => year != null || month != null || day != null;

  Map<String, dynamic> toJson() => {
        if (year != null) 'year': year,
        if (month != null) 'month': month,
        if (day != null) 'day': day,
      };

  @override
  List<Object?> get props => [year, month, day];
}

/// Core strongly-typed summary for an AniList `Media` record.
class MediaSummary extends Equatable {
  final int id;
  final int? idMal;
  final String? type;
  final String? status;
  final String? format;
  final MediaTitle title;
  final MediaCoverImage? coverImage;
  final String? bannerImage;
  final int? episodes;
  final int? chapters;
  final int? volumes;
  final int? averageScore;
  final String? season;
  final int? seasonYear;
  final bool isAdult;
  final FuzzyDate? startDate;
  final NextAiringEpisode? nextAiringEpisode;

  const MediaSummary({
    required this.id,
    this.idMal,
    this.type,
    this.status,
    this.format,
    this.title = const MediaTitle(),
    this.coverImage,
    this.bannerImage,
    this.episodes,
    this.chapters,
    this.volumes,
    this.averageScore,
    this.season,
    this.seasonYear,
    this.isAdult = false,
    this.startDate,
    this.nextAiringEpisode,
  });

  factory MediaSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MediaSummary(id: 0);
    return MediaSummary(
      id: _asInt(json['id']) ?? 0,
      idMal: _asInt(json['idMal']),
      type: _asString(json['type']),
      status: _asString(json['status']),
      format: _asString(json['format']),
      title: MediaTitle.fromJson(_asJsonMap(json['title'])),
      coverImage: MediaCoverImage.tryFromJson(json['coverImage']),
      bannerImage: _asString(json['bannerImage']),
      episodes: _asInt(json['episodes']),
      chapters: _asInt(json['chapters']),
      volumes: _asInt(json['volumes']),
      averageScore: _asInt(json['averageScore']),
      season: _asString(json['season']),
      seasonYear: _asInt(json['seasonYear']),
      isAdult: json['isAdult'] == true,
      startDate: FuzzyDate.tryFromJson(json['startDate']),
      nextAiringEpisode:
          NextAiringEpisode.tryFromJson(json['nextAiringEpisode']),
    );
  }

  MediaSummary copyWith({
    int? id,
    int? idMal,
    String? type,
    String? status,
    String? format,
    MediaTitle? title,
    MediaCoverImage? coverImage,
    String? bannerImage,
    int? episodes,
    int? chapters,
    int? volumes,
    int? averageScore,
    String? season,
    int? seasonYear,
    bool? isAdult,
    FuzzyDate? startDate,
    NextAiringEpisode? nextAiringEpisode,
  }) {
    return MediaSummary(
      id: id ?? this.id,
      idMal: idMal ?? this.idMal,
      type: type ?? this.type,
      status: status ?? this.status,
      format: format ?? this.format,
      title: title ?? this.title,
      coverImage: coverImage ?? this.coverImage,
      bannerImage: bannerImage ?? this.bannerImage,
      episodes: episodes ?? this.episodes,
      chapters: chapters ?? this.chapters,
      volumes: volumes ?? this.volumes,
      averageScore: averageScore ?? this.averageScore,
      season: season ?? this.season,
      seasonYear: seasonYear ?? this.seasonYear,
      isAdult: isAdult ?? this.isAdult,
      startDate: startDate ?? this.startDate,
      nextAiringEpisode: nextAiringEpisode ?? this.nextAiringEpisode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (idMal != null) 'idMal': idMal,
        if (type != null) 'type': type,
        if (status != null) 'status': status,
        if (format != null) 'format': format,
        'title': title.toJson(),
        if (coverImage != null) 'coverImage': coverImage!.toJson(),
        if (bannerImage != null) 'bannerImage': bannerImage,
        if (episodes != null) 'episodes': episodes,
        if (chapters != null) 'chapters': chapters,
        if (volumes != null) 'volumes': volumes,
        if (averageScore != null) 'averageScore': averageScore,
        if (season != null) 'season': season,
        if (seasonYear != null) 'seasonYear': seasonYear,
        if (isAdult) 'isAdult': isAdult,
        if (startDate != null) 'startDate': startDate!.toJson(),
        if (nextAiringEpisode != null)
          'nextAiringEpisode': nextAiringEpisode!.toJson(),
      };

  @override
  List<Object?> get props => [
        id,
        idMal,
        type,
        status,
        format,
        title,
        coverImage,
        bannerImage,
        episodes,
        chapters,
        volumes,
        averageScore,
        season,
        seasonYear,
        isAdult,
        startDate,
        nextAiringEpisode,
      ];
}

/// Core strongly-typed representation of an AniList `MediaList` entry.
class MediaListEntryModel extends Equatable {
  final int id;
  final int mediaId;
  final String? status;
  final String? groupStatus;
  final int progress;
  final int progressVolumes;
  final double? score;
  final int repeat;
  final int? updatedAt;
  final FuzzyDate? startedAt;
  final FuzzyDate? completedAt;
  final MediaSummary media;

  const MediaListEntryModel({
    required this.id,
    required this.mediaId,
    this.status,
    this.groupStatus,
    this.progress = 0,
    this.progressVolumes = 0,
    this.score,
    this.repeat = 0,
    this.updatedAt,
    this.startedAt,
    this.completedAt,
    this.media = const MediaSummary(id: 0),
  });

  factory MediaListEntryModel.fromJson(
    Map<String, dynamic> json, {
    String? groupStatus,
  }) {
    final media = MediaSummary.fromJson(_asJsonMap(json['media']));
    return MediaListEntryModel(
      id: _asInt(json['id']) ?? 0,
      mediaId: _asInt(json['mediaId']) ?? media.id,
      status: _asString(json['status']),
      groupStatus: groupStatus ?? _asString(json['_groupStatus']),
      progress: _asInt(json['progress']) ?? 0,
      progressVolumes: _asInt(json['progressVolumes']) ?? 0,
      score: _asDouble(json['score']),
      repeat: _asInt(json['repeat']) ?? 0,
      updatedAt: _asInt(json['updatedAt']),
      startedAt: FuzzyDate.tryFromJson(json['startedAt']),
      completedAt: FuzzyDate.tryFromJson(json['completedAt']),
      media: media,
    );
  }

  /// Uppercase entry status resolved from the entry itself, its list group,
  /// or `'CURRENT'` when neither is provided.
  String get effectiveStatus => (status ?? groupStatus ?? 'CURRENT').toUpperCase();

  MediaListEntryModel copyWith({
    int? id,
    int? mediaId,
    String? status,
    String? groupStatus,
    int? progress,
    int? progressVolumes,
    double? score,
    int? repeat,
    int? updatedAt,
    FuzzyDate? startedAt,
    FuzzyDate? completedAt,
    MediaSummary? media,
  }) {
    return MediaListEntryModel(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      status: status ?? this.status,
      groupStatus: groupStatus ?? this.groupStatus,
      progress: progress ?? this.progress,
      progressVolumes: progressVolumes ?? this.progressVolumes,
      score: score ?? this.score,
      repeat: repeat ?? this.repeat,
      updatedAt: updatedAt ?? this.updatedAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      media: media ?? this.media,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mediaId': mediaId,
        if (status != null) 'status': status,
        if (groupStatus != null) '_groupStatus': groupStatus,
        'progress': progress,
        'progressVolumes': progressVolumes,
        if (score != null) 'score': score,
        'repeat': repeat,
        if (updatedAt != null) 'updatedAt': updatedAt,
        if (startedAt != null) 'startedAt': startedAt!.toJson(),
        if (completedAt != null) 'completedAt': completedAt!.toJson(),
        'media': media.toJson(),
      };

  @override
  List<Object?> get props => [
        id,
        mediaId,
        status,
        groupStatus,
        progress,
        progressVolumes,
        score,
        repeat,
        updatedAt,
        startedAt,
        completedAt,
        media,
      ];
}
