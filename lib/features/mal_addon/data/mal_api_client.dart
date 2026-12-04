import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/storage/secure_storage_service.dart';

final malApiClientProvider = Provider<MalApiClient>((ref) {
  return MalApiClient(ref.watch(secureStorageServiceProvider));
});

/// MyAnimeList API v2 + OAuth 2.0 PKCE (`plain`) client.
class MalApiClient {
  final SecureStorageService _secureStorage;
  final Dio _dio;

  static const String _pkceCharset =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  MalApiClient(this._secureStorage, {Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: const {'Accept': 'application/json'},
              ),
            );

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
    await _dio.patch(
      '${ApiConstants.malApiBaseUrl}/$segment/$malId/my_list_status',
      data: fields,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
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
}
