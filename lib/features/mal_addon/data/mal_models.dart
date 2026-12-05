import 'package:flutter/foundation.dart';

/// Public MyAnimeList community statistics for a single anime or manga.
@immutable
class MalMediaStats {
  final int malId;
  final bool isManga;
  final double? mean;
  final int? rank;
  final int? popularity;
  final int? numListUsers;
  final int? numScoringUsers;

  const MalMediaStats({
    required this.malId,
    required this.isManga,
    this.mean,
    this.rank,
    this.popularity,
    this.numListUsers,
    this.numScoringUsers,
  });

  String get malWebUrl =>
      'https://myanimelist.net/${isManga ? 'manga' : 'anime'}/$malId';

  factory MalMediaStats.fromJson(
    Map<String, dynamic> json, {
    required int malId,
    required bool isManga,
  }) {
    return MalMediaStats(
      malId: (json['id'] as num?)?.toInt() ?? malId,
      isManga: isManga,
      mean: (json['mean'] as num?)?.toDouble(),
      rank: (json['rank'] as num?)?.toInt(),
      popularity: (json['popularity'] as num?)?.toInt(),
      numListUsers: (json['num_list_users'] as num?)?.toInt(),
      numScoringUsers: (json['num_scoring_users'] as num?)?.toInt(),
    );
  }
}

/// Unified representation of a MyAnimeList user-list entry or catalog item.
@immutable
class MalListEntry {
  final int malId;
  final bool isManga;
  final String title;
  final String? pictureUrl;
  final String? mediaType;
  final double? meanScore;
  final int? totalEpisodes;
  final int? totalChapters;
  final int? totalVolumes;
  final String? airingStatus;
  final int? startYear;
  final String? synopsis;
  final String? listStatus;
  final int score;
  final int progress;
  final int progressVolumes;
  final bool isRepeating;
  final int repeat;
  final String? startDate;
  final String? finishDate;
  final String? updatedAt;
  final String? comments;

  const MalListEntry({
    required this.malId,
    required this.isManga,
    required this.title,
    this.pictureUrl,
    this.mediaType,
    this.meanScore,
    this.totalEpisodes,
    this.totalChapters,
    this.totalVolumes,
    this.airingStatus,
    this.startYear,
    this.synopsis,
    this.listStatus,
    this.score = 0,
    this.progress = 0,
    this.progressVolumes = 0,
    this.isRepeating = false,
    this.repeat = 0,
    this.startDate,
    this.finishDate,
    this.updatedAt,
    this.comments,
  });

  bool get isInList => listStatus != null && listStatus!.trim().isNotEmpty;

  int? get maxProgress => isManga ? totalChapters : totalEpisodes;

  factory MalListEntry._fromNodeAndStatus({
    required Map<String, dynamic> node,
    required Map<String, dynamic>? statusMap,
    required bool isManga,
  }) {
    final malId = (node['id'] as num?)?.toInt() ?? 0;
    final rawTitle = (node['title'] as String?)?.trim();
    final mainPicture = node['main_picture'] is Map
        ? Map<String, dynamic>.from(node['main_picture'] as Map)
        : null;
    final pictureUrl = (mainPicture?['large'] as String?)?.trim().isNotEmpty == true
        ? (mainPicture!['large'] as String).trim()
        : (mainPicture?['medium'] as String?)?.trim();

    int? startYear;
    final startSeason = node['start_season'];
    if (startSeason is Map && startSeason['year'] is num) {
      startYear = (startSeason['year'] as num).toInt();
    } else if (node['start_date'] is String) {
      final parts = (node['start_date'] as String).split('-');
      startYear = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    }

    final progress = isManga
        ? ((statusMap?['num_chapters_read'] as num?)?.toInt() ?? 0)
        : ((statusMap?['num_episodes_watched'] as num?)?.toInt() ?? 0);
    final progressVolumes = isManga
        ? ((statusMap?['num_volumes_read'] as num?)?.toInt() ?? 0)
        : 0;
    final isRepeating = isManga
        ? (statusMap?['is_rereading'] == true)
        : (statusMap?['is_rewatching'] == true);
    final repeat = isManga
        ? ((statusMap?['num_times_reread'] as num?)?.toInt() ?? 0)
        : ((statusMap?['num_times_rewatched'] as num?)?.toInt() ?? 0);

    return MalListEntry(
      malId: malId,
      isManga: isManga,
      title: rawTitle != null && rawTitle.isNotEmpty ? rawTitle : 'MAL #$malId',
      pictureUrl: pictureUrl?.isNotEmpty == true ? pictureUrl : null,
      mediaType: (node['media_type'] as String?)?.trim(),
      meanScore: (node['mean'] as num?)?.toDouble(),
      totalEpisodes: (node['num_episodes'] as num?)?.toInt(),
      totalChapters: (node['num_chapters'] as num?)?.toInt(),
      totalVolumes: (node['num_volumes'] as num?)?.toInt(),
      airingStatus: (node['status'] as String?)?.trim(),
      startYear: startYear,
      synopsis: (node['synopsis'] as String?)?.trim(),
      listStatus: (statusMap?['status'] as String?)?.trim(),
      score: (statusMap?['score'] as num?)?.toInt() ?? 0,
      progress: progress,
      progressVolumes: progressVolumes,
      isRepeating: isRepeating,
      repeat: repeat,
      startDate: (statusMap?['start_date'] as String?)?.trim(),
      finishDate: (statusMap?['finish_date'] as String?)?.trim(),
      updatedAt: (statusMap?['updated_at'] as String?)?.trim(),
      comments: (statusMap?['comments'] as String?)?.trim(),
    );
  }

  /// Parses an item from `/users/@me/animelist` or `/users/@me/mangalist`.
  factory MalListEntry.fromListNode(
    Map<String, dynamic> item, {
    required bool isManga,
  }) {
    final node = item['node'] is Map
        ? Map<String, dynamic>.from(item['node'] as Map)
        : const <String, dynamic>{};
    final statusMap = item['list_status'] is Map
        ? Map<String, dynamic>.from(item['list_status'] as Map)
        : null;
    return MalListEntry._fromNodeAndStatus(
      node: node,
      statusMap: statusMap,
      isManga: isManga,
    );
  }

  /// Parses an item from `/anime?q=...` or `/manga?q=...`.
  factory MalListEntry.fromSearchNode(
    Map<String, dynamic> item, {
    required bool isManga,
  }) {
    final node = item['node'] is Map
        ? Map<String, dynamic>.from(item['node'] as Map)
        : const <String, dynamic>{};
    final statusMap = node['my_list_status'] is Map
        ? Map<String, dynamic>.from(node['my_list_status'] as Map)
        : null;
    return MalListEntry._fromNodeAndStatus(
      node: node,
      statusMap: statusMap,
      isManga: isManga,
    );
  }

  MalListEntry copyWith({
    String? listStatus,
    bool clearListStatus = false,
    int? score,
    int? progress,
    int? progressVolumes,
    bool? isRepeating,
    int? repeat,
    String? startDate,
    String? finishDate,
    String? updatedAt,
    String? comments,
  }) {
    return MalListEntry(
      malId: malId,
      isManga: isManga,
      title: title,
      pictureUrl: pictureUrl,
      mediaType: mediaType,
      meanScore: meanScore,
      totalEpisodes: totalEpisodes,
      totalChapters: totalChapters,
      totalVolumes: totalVolumes,
      airingStatus: airingStatus,
      startYear: startYear,
      synopsis: synopsis,
      listStatus: clearListStatus ? null : (listStatus ?? this.listStatus),
      score: score ?? this.score,
      progress: progress ?? this.progress,
      progressVolumes: progressVolumes ?? this.progressVolumes,
      isRepeating: isRepeating ?? this.isRepeating,
      repeat: repeat ?? this.repeat,
      startDate: startDate ?? this.startDate,
      finishDate: finishDate ?? this.finishDate,
      updatedAt: updatedAt ?? this.updatedAt,
      comments: comments ?? this.comments,
    );
  }
}

@immutable
class MalRelatedItem {
  final int malId;
  final String title;
  final String? pictureUrl;
  final String relation;

  const MalRelatedItem({
    required this.malId,
    required this.title,
    this.pictureUrl,
    required this.relation,
  });
}

@immutable
class MalRecommendationItem {
  final int malId;
  final String title;
  final String? pictureUrl;
  final int numRecommendations;

  const MalRecommendationItem({
    required this.malId,
    required this.title,
    this.pictureUrl,
    this.numRecommendations = 0,
  });
}

/// Complete anime/manga metadata fetched from MyAnimeList API v2.
@immutable
class MalMediaDetail {
  final int malId;
  final bool isManga;
  final String title;
  final String? pictureUrl;
  final String? enTitle;
  final String? jaTitle;
  final List<String> synonyms;
  final String? synopsis;
  final String? background;
  final double? mean;
  final int? rank;
  final int? popularity;
  final int? numListUsers;
  final int? numScoringUsers;
  final String? mediaType;
  final String? status;
  final int? numEpisodes;
  final int? numChapters;
  final int? numVolumes;
  final int? averageEpisodeDurationSec;
  final String? startDate;
  final String? endDate;
  final String? season;
  final int? seasonYear;
  final String? source;
  final String? rating;
  final List<String> genres;
  final List<String> studios;
  final List<String> authors;
  final List<String> pictures;
  final List<MalRelatedItem> related;
  final List<MalRecommendationItem> recommendations;
  final MalListEntry listEntry;

  const MalMediaDetail({
    required this.malId,
    required this.isManga,
    required this.title,
    this.pictureUrl,
    this.enTitle,
    this.jaTitle,
    this.synonyms = const [],
    this.synopsis,
    this.background,
    this.mean,
    this.rank,
    this.popularity,
    this.numListUsers,
    this.numScoringUsers,
    this.mediaType,
    this.status,
    this.numEpisodes,
    this.numChapters,
    this.numVolumes,
    this.averageEpisodeDurationSec,
    this.startDate,
    this.endDate,
    this.season,
    this.seasonYear,
    this.source,
    this.rating,
    this.genres = const [],
    this.studios = const [],
    this.authors = const [],
    this.pictures = const [],
    this.related = const [],
    this.recommendations = const [],
    required this.listEntry,
  });

  String get malWebUrl =>
      'https://myanimelist.net/${isManga ? 'manga' : 'anime'}/$malId';

  static String? _extractPicture(dynamic rawPic) {
    if (rawPic is! Map) return null;
    final large = (rawPic['large'] as String?)?.trim();
    if (large != null && large.isNotEmpty) return large;
    final medium = (rawPic['medium'] as String?)?.trim();
    return medium != null && medium.isNotEmpty ? medium : null;
  }

  factory MalMediaDetail.fromJson(
    Map<String, dynamic> json, {
    required bool isManga,
  }) {
    final malId = (json['id'] as num?)?.toInt() ?? 0;
    final title = (json['title'] as String?)?.trim().isNotEmpty == true
        ? (json['title'] as String).trim()
        : 'MAL #$malId';
    final pictureUrl = _extractPicture(json['main_picture']);

    final alt = json['alternative_titles'] is Map
        ? Map<String, dynamic>.from(json['alternative_titles'] as Map)
        : const <String, dynamic>{};
    final enTitle = (alt['en'] as String?)?.trim();
    final jaTitle = (alt['ja'] as String?)?.trim();
    final synonyms = ((alt['synonyms'] as List?) ?? const [])
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final startSeason = json['start_season'] is Map
        ? Map<String, dynamic>.from(json['start_season'] as Map)
        : null;
    final season = (startSeason?['season'] as String?)?.trim();
    final seasonYear = (startSeason?['year'] as num?)?.toInt();

    final genres = ((json['genres'] as List?) ?? const [])
        .whereType<Map>()
        .map((g) => (g['name'] as String?)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final studios = ((json['studios'] as List?) ?? const [])
        .whereType<Map>()
        .map((s) => (s['name'] as String?)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final authors = ((json['authors'] as List?) ?? const [])
        .whereType<Map>()
        .map((a) {
          final node = a['node'] is Map ? a['node'] as Map : const {};
          final first = (node['first_name'] as String?)?.trim() ?? '';
          final last = (node['last_name'] as String?)?.trim() ?? '';
          final role = (a['role'] as String?)?.trim() ?? '';
          final full = [first, last].where((s) => s.isNotEmpty).join(' ');
          if (full.isEmpty) return '';
          return role.isNotEmpty ? '$full ($role)' : full;
        })
        .where((s) => s.isNotEmpty)
        .toList();

    final pictures = <String>[];
    if (pictureUrl != null) pictures.add(pictureUrl);
    for (final p in (json['pictures'] as List?) ?? const []) {
      final url = _extractPicture(p);
      if (url != null && !pictures.contains(url)) pictures.add(url);
    }

    final rawRelated = isManga
        ? ((json['related_manga'] as List?) ?? const [])
        : ((json['related_anime'] as List?) ?? const []);
    final related = <MalRelatedItem>[];
    for (final r in rawRelated) {
      if (r is! Map) continue;
      final node = r['node'] is Map ? r['node'] as Map : null;
      final relId = (node?['id'] as num?)?.toInt();
      if (relId == null || relId <= 0) continue;
      final relTitle = (node?['title'] as String?)?.trim() ?? 'MAL #$relId';
      final relation = (r['relation_type_formatted'] as String?)?.trim() ??
          (r['relation_type'] as String?)?.trim() ??
          'Related';
      related.add(
        MalRelatedItem(
          malId: relId,
          title: relTitle,
          pictureUrl: _extractPicture(node?['main_picture']),
          relation: relation,
        ),
      );
    }

    final recs = <MalRecommendationItem>[];
    for (final r in (json['recommendations'] as List?) ?? const []) {
      if (r is! Map) continue;
      final node = r['node'] is Map ? r['node'] as Map : null;
      final recId = (node?['id'] as num?)?.toInt();
      if (recId == null || recId <= 0) continue;
      final recTitle = (node?['title'] as String?)?.trim() ?? 'MAL #$recId';
      recs.add(
        MalRecommendationItem(
          malId: recId,
          title: recTitle,
          pictureUrl: _extractPicture(node?['main_picture']),
          numRecommendations: (r['num_recommendations'] as num?)?.toInt() ?? 0,
        ),
      );
    }

    final listEntry = MalListEntry.fromSearchNode(
      {'node': json},
      isManga: isManga,
    );

    return MalMediaDetail(
      malId: malId,
      isManga: isManga,
      title: title,
      pictureUrl: pictureUrl,
      enTitle: enTitle?.isNotEmpty == true ? enTitle : null,
      jaTitle: jaTitle?.isNotEmpty == true ? jaTitle : null,
      synonyms: synonyms,
      synopsis: (json['synopsis'] as String?)?.trim(),
      background: (json['background'] as String?)?.trim(),
      mean: (json['mean'] as num?)?.toDouble(),
      rank: (json['rank'] as num?)?.toInt(),
      popularity: (json['popularity'] as num?)?.toInt(),
      numListUsers: (json['num_list_users'] as num?)?.toInt(),
      numScoringUsers: (json['num_scoring_users'] as num?)?.toInt(),
      mediaType: (json['media_type'] as String?)?.trim(),
      status: (json['status'] as String?)?.trim(),
      numEpisodes: (json['num_episodes'] as num?)?.toInt(),
      numChapters: (json['num_chapters'] as num?)?.toInt(),
      numVolumes: (json['num_volumes'] as num?)?.toInt(),
      averageEpisodeDurationSec:
          (json['average_episode_duration'] as num?)?.toInt(),
      startDate: (json['start_date'] as String?)?.trim(),
      endDate: (json['end_date'] as String?)?.trim(),
      season: season,
      seasonYear: seasonYear,
      source: (json['source'] as String?)?.trim(),
      rating: (json['rating'] as String?)?.trim(),
      genres: genres,
      studios: studios,
      authors: authors,
      pictures: pictures,
      related: related,
      recommendations: recs,
      listEntry: listEntry,
    );
  }

  MalMediaDetail copyWith({MalListEntry? listEntry}) {
    return MalMediaDetail(
      malId: malId,
      isManga: isManga,
      title: title,
      pictureUrl: pictureUrl,
      enTitle: enTitle,
      jaTitle: jaTitle,
      synonyms: synonyms,
      synopsis: synopsis,
      background: background,
      mean: mean,
      rank: rank,
      popularity: popularity,
      numListUsers: numListUsers,
      numScoringUsers: numScoringUsers,
      mediaType: mediaType,
      status: status,
      numEpisodes: numEpisodes,
      numChapters: numChapters,
      numVolumes: numVolumes,
      averageEpisodeDurationSec: averageEpisodeDurationSec,
      startDate: startDate,
      endDate: endDate,
      season: season,
      seasonYear: seasonYear,
      source: source,
      rating: rating,
      genres: genres,
      studios: studios,
      authors: authors,
      pictures: pictures,
      related: related,
      recommendations: recommendations,
      listEntry: listEntry ?? this.listEntry,
    );
  }
}
