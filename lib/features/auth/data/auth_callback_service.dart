import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Parsed outcome from an AniList OAuth implicit-grant callback URI.
class AniListAuthCallbackResult {
  final String? accessToken;
  final String? error;

  const AniListAuthCallbackResult({
    this.accessToken,
    this.error,
  });

  bool get isSuccess => accessToken != null && accessToken!.isNotEmpty;
}

final authCallbackServiceProvider = Provider<AuthCallbackService>((ref) {
  final service = AuthCallbackService();
  ref.onDispose(service.dispose);
  return service;
});

/// Receives external-browser OAuth deep-link callbacks (`mankai://auth#access_token=...`)
/// from [MainActivity] and parses AniList access tokens / error parameters.
class AuthCallbackService {
  static const MethodChannel _channel =
      MethodChannel('com.tomiprastiyo.mankai/auth_callback');

  final StreamController<String> _uriController =
      StreamController<String>.broadcast();
  bool _disposed = false;

  AuthCallbackService() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  Stream<String> get uriStream => _uriController.stream;

  Future<void> _handleMethodCall(MethodCall call) async {
    if (_disposed) return;
    if (call.method == 'onAuthCallback') {
      final rawUri = call.arguments;
      if (rawUri is String && rawUri.isNotEmpty) {
        _uriController.add(rawUri);
      }
    }
  }

  /// Fetches any deep-link callback URI that launched the app on cold start.
  Future<String?> getInitialCallbackUri() async {
    try {
      final uri = await _channel.invokeMethod<String>('getInitialCallbackUri');
      if (uri != null && uri.isNotEmpty) return uri;
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Pure parser for AniList OAuth callback URIs (fragment `#access_token=...` or query `?access_token=...`).
  static AniListAuthCallbackResult parseCallbackUri(String rawUri) {
    final trimmed = rawUri.trim();
    if (trimmed.isEmpty) return const AniListAuthCallbackResult();

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return const AniListAuthCallbackResult();

    // Never touch MyAnimeList OAuth add-on callbacks.
    if (uri.host.toLowerCase() == 'mal-callback') {
      return const AniListAuthCallbackResult();
    }

    final fragmentParams = _splitParamsSafely(uri.fragment);
    final queryParams = uri.queryParameters;

    final token = fragmentParams['access_token'] ?? queryParams['access_token'];
    if (token != null && token.trim().isNotEmpty) {
      return AniListAuthCallbackResult(accessToken: token.trim());
    }

    final rawError = fragmentParams['error_description'] ??
        queryParams['error_description'] ??
        fragmentParams['error'] ??
        queryParams['error'];
    if (rawError != null && rawError.trim().isNotEmpty) {
      return AniListAuthCallbackResult(error: rawError.trim());
    }

    return const AniListAuthCallbackResult();
  }

  static Map<String, String> _splitParamsSafely(String rawFragment) {
    if (rawFragment.isEmpty) return const {};
    try {
      return Uri.splitQueryString(rawFragment);
    } catch (_) {
      return const {};
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _channel.setMethodCallHandler(null);
    _uriController.close();
  }
}
