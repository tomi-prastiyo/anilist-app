import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

class SecureStorageService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const String keyAccessToken = 'anilist_access_token';
  static const String keyMalAccessToken = 'mal_access_token';
  static const String keyMalRefreshToken = 'mal_refresh_token';
  static const String keyMalExpiresAt = 'mal_token_expires_at';

  String? _cachedToken;
  bool _hasLoadedToken = false;

  String? _cachedMalAccessToken;
  bool _hasLoadedMalAccess = false;
  String? _cachedMalRefreshToken;
  bool _hasLoadedMalRefresh = false;
  int? _cachedMalExpiresAt;
  bool _hasLoadedMalExpiresAt = false;

  Future<void> saveAccessToken(String token) async {
    _cachedToken = token;
    _hasLoadedToken = true;
    await _storage.write(key: keyAccessToken, value: token);
  }

  Future<String?> getAccessToken() async {
    if (_hasLoadedToken) return _cachedToken;
    _cachedToken = await _storage.read(key: keyAccessToken);
    _hasLoadedToken = true;
    return _cachedToken;
  }

  Future<void> clearAccessToken() async {
    _cachedToken = null;
    _hasLoadedToken = true;
    await _storage.delete(key: keyAccessToken);
  }

  Future<bool> hasAccessToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveMalTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresAtEpochSec,
  }) async {
    _cachedMalAccessToken = accessToken;
    _hasLoadedMalAccess = true;
    _cachedMalRefreshToken = refreshToken;
    _hasLoadedMalRefresh = true;
    _cachedMalExpiresAt = expiresAtEpochSec;
    _hasLoadedMalExpiresAt = true;
    await _storage.write(key: keyMalAccessToken, value: accessToken);
    await _storage.write(key: keyMalRefreshToken, value: refreshToken);
    await _storage.write(key: keyMalExpiresAt, value: '$expiresAtEpochSec');
  }

  Future<String?> getMalAccessToken() async {
    if (_hasLoadedMalAccess) return _cachedMalAccessToken;
    _cachedMalAccessToken = await _storage.read(key: keyMalAccessToken);
    _hasLoadedMalAccess = true;
    return _cachedMalAccessToken;
  }

  Future<String?> getMalRefreshToken() async {
    if (_hasLoadedMalRefresh) return _cachedMalRefreshToken;
    _cachedMalRefreshToken = await _storage.read(key: keyMalRefreshToken);
    _hasLoadedMalRefresh = true;
    return _cachedMalRefreshToken;
  }

  Future<int?> getMalTokenExpiresAt() async {
    if (_hasLoadedMalExpiresAt) return _cachedMalExpiresAt;
    final raw = await _storage.read(key: keyMalExpiresAt);
    _cachedMalExpiresAt = raw != null ? int.tryParse(raw) : null;
    _hasLoadedMalExpiresAt = true;
    return _cachedMalExpiresAt;
  }

  Future<void> clearMalTokens() async {
    _cachedMalAccessToken = null;
    _hasLoadedMalAccess = true;
    _cachedMalRefreshToken = null;
    _hasLoadedMalRefresh = true;
    _cachedMalExpiresAt = null;
    _hasLoadedMalExpiresAt = true;
    await _storage.delete(key: keyMalAccessToken);
    await _storage.delete(key: keyMalRefreshToken);
    await _storage.delete(key: keyMalExpiresAt);
  }
}
