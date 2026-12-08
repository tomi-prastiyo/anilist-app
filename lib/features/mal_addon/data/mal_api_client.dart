import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/storage/secure_storage_service.dart';
import 'mal_models.dart';

final malApiClientProvider = Provider<MalApiClient>((ref) {
  return MalApiClient(ref.watch(secureStorageServiceProvider));
});

/// MyAnimeList API v2 + OAuth 2.0 PKCE (`plain`) client.
class MalApiClient {
  final SecureStorageService _secureStorage;
  final Dio _dio;
  final Map<String, ({MalMediaStats? stats, DateTime cachedAt})> _statsCache =
      {};
  final Map<int, String?> _coverCache = {};

  static const Duration _statsTtl = Duration(minutes: 30);

  static const String _pkceCharset =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  MalApiClient(this._secureStorage, {Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 45),
                sendTimeout: const Duration(seconds: 20),
                headers: const {'Accept': 'application/json'},
              ),
            );

  /// True when MAL / edge WAF responded with HTTP 307 or 429 throttle/redirect.
  static bool isRateLimitError(Object error) {
    if (error is! DioException) return false;
    final code = error.response?.statusCode ?? 0;
    return code == 429 || code == 307;
  }

  static bool _isRetryableDioError(DioException e) {
    if (e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.connectionError) {
      return true;
    }
    final code = e.response?.statusCode ?? 0;
    return code == 307 || code == 429 || code == 502 || code == 503 || code == 504;
  }

  Future<T> _withRetry<T>(
    Future<T> Function() fn, {
    int maxRetries = 2,
  }) async {
    int attempt = 0;
    while (true) {
      try {
        return await fn();
      } on DioException catch (e) {
        if (attempt >= maxRetries || !_isRetryableDioError(e)) {
          rethrow;
        }
        attempt++;
        final code = e.response?.statusCode ?? 0;
        final retryAfterRaw = e.response?.headers.value('retry-after');
        final retryAfterSec = int.tryParse(retryAfterRaw ?? '');
        final int delaySec;
        if (code == 307 || code == 429) {
          delaySec = retryAfterSec != null
              ? retryAfterSec.clamp(3, 20)
              : (attempt == 1 ? 6 : 15);
        } else {
          delaySec = retryAfterSec != null
              ? retryAfterSec.clamp(1, 10)
              : (attempt * 2);
        }
        await Future.delayed(Duration(seconds: delaySec));
      }
    }
  }

  /// Extracts a concise human-readable error message from MAL / Dio errors.
  static String formatError(Object error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return 'Request timed out (${error.type.name}).';
        case DioExceptionType.connectionError:
          return 'No internet connection or MAL unreachable.';
        default:
          break;
      }
      final code = error.response?.statusCode;
      if (code == 307 || code == 429) {
        return 'Rate limited by MyAnimeList (HTTP $code). Please wait a moment and retry.';
      }
      final data = error.response?.data;
      String? msg;
      if (data is Map) {
        msg = (data['message'] as String?)?.trim() ??
            (data['error'] as String?)?.trim();
      } else if (data is String && data.trim().isNotEmpty) {
        final raw = data.trim();
        final lower = raw.toLowerCase();
        if (!lower.startsWith('<!doctype') && !lower.startsWith('<html')) {
          msg = raw;
        }
      }
      if (code != null) {
        return msg != null && msg.isNotEmpty
            ? 'MAL HTTP $code: $msg'
            : 'MAL HTTP $code error';
      }
      return error.message ?? 'Network error';
    }
    return '$error';
  }

  static final RegExp _isoDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static Map<String, dynamic> _sanitizePatchFields(
    Map<String, dynamic> raw, {
    required bool isManga,
  }) {
    final cleaned = Map<String, dynamic>.from(raw);
    final progKey = isManga ? 'num_chapters_read' : 'num_watched_episodes';
    if (cleaned[progKey] is num && (cleaned[progKey] as num) < 0) {
      cleaned[progKey] = 0;
    }
    if (cleaned['num_volumes_read'] is num &&
        (cleaned['num_volumes_read'] as num) < 0) {
      cleaned['num_volumes_read'] = 0;
    }
    final repeatKey = isManga ? 'num_times_reread' : 'num_times_rewatched';
    if (cleaned[repeatKey] is num && (cleaned[repeatKey] as num) < 0) {
      cleaned[repeatKey] = 0;
    }

    final start = (cleaned['start_date'] as String?)?.trim();
    final finish = (cleaned['finish_date'] as String?)?.trim();
    if (start == null || !_isoDateRegex.hasMatch(start)) {
      cleaned.remove('start_date');
    } else {
      cleaned['start_date'] = start;
    }
    if (finish == null || !_isoDateRegex.hasMatch(finish)) {
      cleaned.remove('finish_date');
    } else {
      cleaned['finish_date'] = finish;
    }

    final s = cleaned['start_date'] as String?;
    final f = cleaned['finish_date'] as String?;
    if (s != null && f != null && s.compareTo(f) > 0) {
      cleaned.remove('start_date');
      cleaned.remove('finish_date');
    }
    return cleaned;
  }

  /// Generates a high-entropy PKCE verifier compliant with MAL OAuth2 (`plain`).
  static String generateCodeVerifier({int length = 128}) {
    final clamped = length.clamp(43, 128);
    final rng = Random.secure();
    return List.generate(
      clamped,
      (_) => _pkceCharset[rng.nextInt(_pkceCharset.length)],
    ).join();
  }

  static String generateState({int length = 32}) {
    final rng = Random.secure();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Builds the official MAL OAuth2 authorize URL (`code_challenge_method=plain`).
  static Uri buildAuthorizationUri({
    required String codeVerifier,
    required String state,
    String? clientId,
    String? redirectUri,
  }) {
    return Uri.parse(ApiConstants.malAuthUrl).replace(
      queryParameters: {
        'response_type': 'code',
        'client_id': clientId ?? ApiConstants.malClientId,
        'state': state,
        'redirect_uri': redirectUri ?? ApiConstants.malRedirectUri,
        'code_challenge': codeVerifier,
        'code_challenge_method': 'plain',
      },
    );
  }

  Future<({String accessToken, String refreshToken, int expiresAtEpochSec})>
      exchangeCodeForTokens({
    required String code,
    required String codeVerifier,
    String? clientId,
    String? redirectUri,
  }) async {
    final response = await _dio.post(
      ApiConstants.malTokenUrl,
      data: {
        'client_id': clientId ?? ApiConstants.malClientId,
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': redirectUri ?? ApiConstants.malRedirectUri,
        'code_verifier': codeVerifier,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return _parseAndPersistTokens(response.data);
  }

  Future<({String accessToken, String refreshToken, int expiresAtEpochSec})>
      _refreshAccessToken(String refreshToken) async {
    final response = await _dio.post(
      ApiConstants.malTokenUrl,
      data: {
        'client_id': ApiConstants.malClientId,
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return _parseAndPersistTokens(response.data);
  }

  Future<({String accessToken, String refreshToken, int expiresAtEpochSec})>
      _parseAndPersistTokens(dynamic rawData) async {
    final data = rawData is Map ? Map<String, dynamic>.from(rawData) : const {};
    final accessToken = (data['access_token'] as String?)?.trim() ?? '';
    final refreshToken = (data['refresh_token'] as String?)?.trim() ?? '';
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 2592000;
    if (accessToken.isEmpty) {
      throw StateError('MAL token response missing access_token');
    }
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final expiresAt = nowSec + expiresIn;
    await _secureStorage.saveMalTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAtEpochSec: expiresAt,
    );
    return (
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAtEpochSec: expiresAt,
    );
  }

  /// Returns a valid bearer token, auto-refreshing within 5 minutes of expiry.
  Future<String?> getValidAccessToken() async {
    final access = await _secureStorage.getMalAccessToken();
    if (access == null || access.isEmpty) return null;

    final expiresAt = await _secureStorage.getMalTokenExpiresAt();
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (expiresAt != null && expiresAt - nowSec <= 300) {
      final refresh = await _secureStorage.getMalRefreshToken();
      if (refresh != null && refresh.isNotEmpty) {
        try {
          final refreshed = await _refreshAccessToken(refresh);
          return refreshed.accessToken;
        } catch (_) {
          if (expiresAt > nowSec) return access;
          return null;
        }
      }
    }
    return access;
  }

  Future<({int id, String name, String? picture})> fetchCurrentUser() async {
    final token = await getValidAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Not connected to MyAnimeList');
    }
    final response = await _dio.get(
      '${ApiConstants.malApiBaseUrl}/users/@me',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final id = (data['id'] as num?)?.toInt() ?? 0;
    final name = (data['name'] as String?)?.trim() ?? 'MAL User';
    final picture = (data['picture'] as String?)?.trim();
    return (
      id: id,
      name: name,
      picture: picture?.isNotEmpty == true ? picture : null,
    );
  }

  Future<void> updateMediaListStatus({
    required bool isManga,
    required int malId,
    required Map<String, dynamic> fields,
  }) async {
    final token = await getValidAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Not connected to MyAnimeList');
    }
    final segment = isManga ? 'manga' : 'anime';
    final sanitized = _sanitizePatchFields(fields, isManga: isManga);

    Future<void> sendPatch(Map<String, dynamic> body) {
      return _withRetry(
        () => _dio.patch(
          '${ApiConstants.malApiBaseUrl}/$segment/$malId/my_list_status',
          data: body,
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            headers: {'Authorization': 'Bearer $token'},
          ),
        ),
      );
    }

    try {
      await sendPatch(sanitized);
    } on DioException catch (e) {
      if (e.response?.statusCode != 400) rethrow;
      // Fallback 1: if MAL rejects optional dates or long comments with 400,
      // retry once without start_date/finish_date/comments.
      var body = Map<String, dynamic>.from(sanitized);
      final hasOptional = body.containsKey('start_date') ||
          body.containsKey('finish_date') ||
          body.containsKey('comments');
      if (hasOptional) {
        body
          ..remove('start_date')
          ..remove('finish_date')
          ..remove('comments');
        if (body.isNotEmpty) {
          try {
            await sendPatch(body);
            return;
          } on DioException catch (e2) {
            if (e2.response?.statusCode != 400) rethrow;
          }
        }
      }

      // Fallback 2: if MAL still rejects with 400 (e.g. episode/chapter count
      // exceeds MAL's catalog total), retry once omitting progress counters.
      final hasProgress = body.containsKey('num_watched_episodes') ||
          body.containsKey('num_chapters_read') ||
          body.containsKey('num_volumes_read');
      if (hasProgress) {
        body
          ..remove('num_watched_episodes')
          ..remove('num_chapters_read')
          ..remove('num_volumes_read');
        if (body.isNotEmpty) {
          await sendPatch(body);
          return;
        }
      }
      rethrow;
    }
  }

  Future<void> deleteMediaListStatus({
    required bool isManga,
    required int malId,
  }) async {
    final token = await getValidAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Not connected to MyAnimeList');
    }
    final segment = isManga ? 'manga' : 'anime';
    try {
      await _dio.delete(
        '${ApiConstants.malApiBaseUrl}/$segment/$malId/my_list_status',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      rethrow;
    }
  }

  Future<Map<String, String>> _buildReadHeaders() async {
    final token = await getValidAccessToken();
    if (token != null && token.isNotEmpty) {
      return {'Authorization': 'Bearer $token'};
    }
    return {'X-MAL-CLIENT-ID': ApiConstants.malClientId};
  }

  /// Fetches public MAL community score/rank stats with a 30-minute memory cache.
  /// Returns `null` if unavailable (never breaks AniList screens).
  Future<MalMediaStats?> fetchMediaStats({
    required bool isManga,
    required int malId,
  }) async {
    if (malId <= 0) return null;
    final key = '${isManga ? 'MANGA' : 'ANIME'}:$malId';
    final cached = _statsCache[key];
    if (cached != null &&
        DateTime.now().difference(cached.cachedAt) < _statsTtl) {
      return cached.stats;
    }

    final segment = isManga ? 'manga' : 'anime';
    try {
      final headers = await _buildReadHeaders();
      final response = await _dio.get(
        '${ApiConstants.malApiBaseUrl}/$segment/$malId',
        queryParameters: const {
          'fields': 'id,mean,rank,popularity,num_list_users,num_scoring_users',
        },
        options: Options(headers: headers),
      );
      if (response.data is! Map) return null;
      final stats = MalMediaStats.fromJson(
        Map<String, dynamic>.from(response.data as Map),
        malId: malId,
        isManga: isManga,
      );
      _statsCache[key] = (stats: stats, cachedAt: DateTime.now());
      return stats;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        _statsCache[key] = (stats: null, cachedAt: DateTime.now());
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Fetches the signed-in user's full MAL anime or manga list across pages.
  Future<List<MalListEntry>> fetchUserMediaList({
    required bool isManga,
    int maxPages = 15,
  }) async {
    final token = await getValidAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Not connected to MyAnimeList');
    }

    final segment = isManga ? 'mangalist' : 'animelist';
    final nodeAndStatusFields = isManga
        ? 'id,title,main_picture,media_type,mean,num_chapters,num_volumes,status,start_date,list_status{status,score,num_chapters_read,num_volumes_read,is_rereading,num_times_reread,start_date,finish_date,updated_at,comments}'
        : 'id,title,main_picture,media_type,mean,num_episodes,status,start_season,start_date,list_status{status,score,num_episodes_watched,is_rewatching,num_times_rewatched,start_date,finish_date,updated_at,comments}';

    final results = <MalListEntry>[];
    String? nextUrl;

    for (var page = 0; page < maxPages; page++) {
      final response = await _withRetry(
        () => nextUrl == null
            ? _dio.get(
                '${ApiConstants.malApiBaseUrl}/users/@me/$segment',
                queryParameters: {
                  'limit': 250,
                  'nsfw': true,
                  'fields': nodeAndStatusFields,
                },
                options: Options(headers: {'Authorization': 'Bearer $token'}),
              )
            : _dio.get(
                nextUrl,
                options: Options(headers: {'Authorization': 'Bearer $token'}),
              ),
      );

      final body = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};
      final items = (body['data'] as List?) ?? const [];
      for (final raw in items) {
        if (raw is Map) {
          results.add(
            MalListEntry.fromListNode(
              Map<String, dynamic>.from(raw),
              isManga: isManga,
            ),
          );
        }
      }

      final paging = body['paging'] is Map
          ? Map<String, dynamic>.from(body['paging'] as Map)
          : null;
      final candidateNext = (paging?['next'] as String?)?.trim();
      if (candidateNext == null || candidateNext.isEmpty) break;
      nextUrl = candidateNext;
    }

    return results;
  }

  /// Fetches any MAL user's public anime or manga list by username.
  /// Works even without an active MAL OAuth sign-in by falling back to `X-MAL-CLIENT-ID`.
  Future<List<MalListEntry>> fetchPublicUserMediaList({
    required String username,
    required bool isManga,
    int maxPages = 10,
  }) async {
    final trimmed = username.trim();
    if (trimmed.isEmpty) return const [];

    final segment = isManga ? 'mangalist' : 'animelist';
    final nodeAndStatusFields = isManga
        ? 'id,title,main_picture,media_type,mean,num_chapters,num_volumes,status,start_date,list_status{status,score,num_chapters_read,num_volumes_read,is_rereading,num_times_reread,start_date,finish_date,updated_at}'
        : 'id,title,main_picture,media_type,mean,num_episodes,status,start_season,start_date,list_status{status,score,num_episodes_watched,is_rewatching,num_times_rewatched,start_date,finish_date,updated_at}';

    final headers = await _buildReadHeaders();
    final encodedUser = Uri.encodeComponent(trimmed);
    final results = <MalListEntry>[];
    String? nextUrl;

    for (var page = 0; page < maxPages; page++) {
      final response = await _withRetry(
        () => nextUrl == null
            ? _dio.get(
                '${ApiConstants.malApiBaseUrl}/users/$encodedUser/$segment',
                queryParameters: {
                  'limit': 250,
                  'nsfw': true,
                  'fields': nodeAndStatusFields,
                },
                options: Options(headers: headers),
              )
            : _dio.get(
                nextUrl,
                options: Options(headers: headers),
              ),
      );

      final body = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};
      final items = (body['data'] as List?) ?? const [];
      for (final raw in items) {
        if (raw is Map) {
          final entry = MalListEntry.fromListNode(
            Map<String, dynamic>.from(raw),
            isManga: isManga,
          );
          final pic = entry.pictureUrl;
          if (entry.malId > 0 && pic != null && pic.isNotEmpty) {
            _coverCache[entry.malId] = pic;
          }
          results.add(entry);
        }
      }

      final paging = body['paging'] is Map
          ? Map<String, dynamic>.from(body['paging'] as Map)
          : null;
      final candidateNext = (paging?['next'] as String?)?.trim();
      if (candidateNext == null || candidateNext.isEmpty) break;
      nextUrl = candidateNext;
    }

    return results;
  }

  /// Fetches the MAL `main_picture` cover URL for a single anime with memory caching.
  Future<String?> fetchAnimeCoverUrl(int malId) async {
    if (malId <= 0) return null;
    if (_coverCache.containsKey(malId)) return _coverCache[malId];
    try {
      final headers = await _buildReadHeaders();
      final response = await _dio.get(
        '${ApiConstants.malApiBaseUrl}/anime/$malId',
        queryParameters: const {'fields': 'id,main_picture'},
        options: Options(headers: headers),
      );
      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};
      final pic = data['main_picture'] is Map
          ? Map<String, dynamic>.from(data['main_picture'] as Map)
          : null;
      final url =
          (pic?['large'] as String?)?.trim() ?? (pic?['medium'] as String?)?.trim();
      final resolved = (url != null && url.isNotEmpty) ? url : null;
      _coverCache[malId] = resolved;
      return resolved;
    } catch (_) {
      return null;
    }
  }

  /// Batch-fetches MAL cover URLs with bounded concurrency of 5.
  Future<Map<int, String?>> fetchAnimeCovers(List<int> malIds) async {
    final missing = malIds
        .where((id) => id > 0 && !_coverCache.containsKey(id))
        .toSet()
        .take(25)
        .toList();
    if (missing.isEmpty) {
      return {
        for (final id in malIds)
          if (_coverCache.containsKey(id)) id: _coverCache[id],
      };
    }

    const int concurrency = 5;
    for (var i = 0; i < missing.length; i += concurrency) {
      final batch = missing.sublist(i, (i + concurrency).clamp(0, missing.length));
      await Future.wait(batch.map(fetchAnimeCoverUrl));
    }

    return {
      for (final id in malIds)
        if (_coverCache.containsKey(id)) id: _coverCache[id],
    };
  }

  /// Searches the official MyAnimeList anime or manga catalog.
  /// Queries shorter than 3 characters return empty (MAL API v2 requirement).
  Future<List<MalListEntry>> searchCatalog({
    required bool isManga,
    required String query,
    int limit = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];

    final token = await getValidAccessToken();
    final hasBearer = token != null && token.isNotEmpty;
    final headers = hasBearer
        ? {'Authorization': 'Bearer $token'}
        : {'X-MAL-CLIENT-ID': ApiConstants.malClientId};

    final segment = isManga ? 'manga' : 'anime';
    final baseFields = isManga
        ? 'id,title,main_picture,media_type,mean,num_chapters,num_volumes,status,start_date,synopsis'
        : 'id,title,main_picture,media_type,mean,num_episodes,status,start_season,start_date,synopsis';
    final statusFields = isManga
        ? 'my_list_status{status,score,num_chapters_read,num_volumes_read,is_rereading,num_times_reread,start_date,finish_date,updated_at,comments}'
        : 'my_list_status{status,score,num_episodes_watched,is_rewatching,num_times_rewatched,start_date,finish_date,updated_at,comments}';

    final response = await _dio.get(
      '${ApiConstants.malApiBaseUrl}/$segment',
      queryParameters: {
        'q': trimmed,
        'limit': limit.clamp(1, 50),
        'nsfw': true,
        'fields': hasBearer ? '$baseFields,$statusFields' : baseFields,
      },
      options: Options(headers: headers),
    );

    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : const <String, dynamic>{};
    final items = (body['data'] as List?) ?? const [];
    return items
        .whereType<Map>()
        .map(
          (raw) => MalListEntry.fromSearchNode(
            Map<String, dynamic>.from(raw),
            isManga: isManga,
          ),
        )
        .toList();
  }

  /// Fetches full detailed metadata for a single MAL anime or manga entry.
  Future<MalMediaDetail> fetchMediaDetail({
    required bool isManga,
    required int malId,
  }) async {
    final token = await getValidAccessToken();
    final hasBearer = token != null && token.isNotEmpty;
    final headers = hasBearer
        ? {'Authorization': 'Bearer $token'}
        : {'X-MAL-CLIENT-ID': ApiConstants.malClientId};

    final segment = isManga ? 'manga' : 'anime';
    final baseFields = isManga
        ? 'id,title,main_picture,alternative_titles,start_date,end_date,synopsis,mean,rank,popularity,num_list_users,num_scoring_users,nsfw,media_type,status,genres,num_chapters,num_volumes,authors{first_name,last_name},pictures,background,related_manga,recommendations'
        : 'id,title,main_picture,alternative_titles,start_date,end_date,synopsis,mean,rank,popularity,num_list_users,num_scoring_users,nsfw,media_type,status,genres,num_episodes,start_season,broadcast,source,average_episode_duration,rating,pictures,background,related_anime,recommendations,studios';
    final statusFields = isManga
        ? 'my_list_status{status,score,num_chapters_read,num_volumes_read,is_rereading,num_times_reread,start_date,finish_date,updated_at,comments}'
        : 'my_list_status{status,score,num_episodes_watched,is_rewatching,num_times_rewatched,start_date,finish_date,updated_at,comments}';

    final response = await _withRetry(
      () => _dio.get(
        '${ApiConstants.malApiBaseUrl}/$segment/$malId',
        queryParameters: {
          'fields': hasBearer ? '$baseFields,$statusFields' : baseFields,
        },
        options: Options(headers: headers),
      ),
    );

    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{'id': malId};
    return MalMediaDetail.fromJson(body, isManga: isManga);
  }
}
