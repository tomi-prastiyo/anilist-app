import 'dart:async';

import 'package:anilist_app/features/auth/data/auth_callback_service.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/domain/models/user_model.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _DelayedAuthRepository implements AuthRepository {
  final Completer<bool> hasTokenCompleter = Completer<bool>();
  String? savedToken;

  @override
  bool get isGuest => false;

  @override
  Future<bool> hasToken() => hasTokenCompleter.future;

  @override
  Future<void> saveToken(String token) async {
    savedToken = token;
  }

  @override
  Future<void> clearAuth() async {
    savedToken = null;
  }

  @override
  Future<UserModel> getViewer() async => const UserModel(id: 1, name: 'Yuuna');

  @override
  Future<void> cacheViewer(UserModel user) async {}

  @override
  UserModel? getCachedViewer() => null;

  @override
  void loginAsGuest() {}

  @override
  Future<bool> updateDisplayAdultContent(bool enabled) async => enabled;

  @override
  Future<String> updateTitleLanguage(String language) async => language;
}

void main() {
  group('AuthCallbackService.parseCallbackUri', () {
    test('extracts access_token from fragment on mankai://auth callback', () {
      const uri =
          'mankai://auth#access_token=tok_mankai_123&token_type=Bearer&expires_in=31536000';
      final result = AuthCallbackService.parseCallbackUri(uri);

      expect(result.isSuccess, isTrue);
      expect(result.accessToken, 'tok_mankai_123');
      expect(result.error, isNull);
    });

    test('extracts access_token from fragment on anilistapp:// callback', () {
      const uri = 'anilistapp://auth#access_token=tok_legacy_456';
      final result = AuthCallbackService.parseCallbackUri(uri);

      expect(result.isSuccess, isTrue);
      expect(result.accessToken, 'tok_legacy_456');
      expect(result.error, isNull);
    });

    test('extracts access_token from query parameters', () {
      const uri = 'mankai://auth?access_token=xyz789&token_type=Bearer';
      final result = AuthCallbackService.parseCallbackUri(uri);

      expect(result.isSuccess, isTrue);
      expect(result.accessToken, 'xyz789');
      expect(result.error, isNull);
    });

    test('parses OAuth error_description from fragment or query', () {
      const fragmentErr =
          'mankai://auth#error=access_denied&error_description=User+denied+access';
      final resFrag = AuthCallbackService.parseCallbackUri(fragmentErr);
      expect(resFrag.isSuccess, isFalse);
      expect(resFrag.error, 'User denied access');

      const queryErr = 'mankai://auth?error=server_error';
      final resQuery = AuthCallbackService.parseCallbackUri(queryErr);
      expect(resQuery.isSuccess, isFalse);
      expect(resQuery.error, 'server_error');
    });

    test('strictly ignores MyAnimeList OAuth callback URIs', () {
      const malUri = 'mankai://mal-callback?code=auth_code_1&state=xyz';
      final result = AuthCallbackService.parseCallbackUri(malUri);

      expect(result.isSuccess, isFalse);
      expect(result.accessToken, isNull);
      expect(result.error, isNull);
    });

    test('returns empty result for unrelated or empty URIs', () {
      expect(AuthCallbackService.parseCallbackUri('').isSuccess, isFalse);
      expect(
        AuthCallbackService.parseCallbackUri('https://anilist.co/home').isSuccess,
        isFalse,
      );
      expect(
        AuthCallbackService.parseCallbackUri('mankai://notifications').error,
        isNull,
      );
    });
  });

  group('AuthController cold-start callback concurrency', () {
    test('reportAuthError during pending checkAuth preserves error message',
        () async {
      final repo = _DelayedAuthRepository();
      final controller = AuthController(repo);
      expect(controller.state, isA<AuthLoading>());

      controller.reportAuthError('AniList login failed: Cold start OK');
      expect(
        (controller.state as Unauthenticated).error,
        'AniList login failed: Cold start OK',
      );

      // Simulate stale startup checkAuth finishing afterwards with no stored token.
      repo.hasTokenCompleter.complete(false);
      await Future<void>.delayed(Duration.zero);

      expect(controller.state, isA<Unauthenticated>());
      expect(
        (controller.state as Unauthenticated).error,
        'AniList login failed: Cold start OK',
      );
    });

    test('loginWithToken during pending checkAuth stays Authenticated',
        () async {
      final repo = _DelayedAuthRepository();
      final controller = AuthController(repo);
      expect(controller.state, isA<AuthLoading>());

      final loginFuture = controller.loginWithToken('tok_cold_start');
      repo.hasTokenCompleter.complete(false);
      await Future.wait([loginFuture]);

      expect(repo.savedToken, 'tok_cold_start');
      expect(controller.state, isA<Authenticated>());
      expect((controller.state as Authenticated).user.name, 'Yuuna');
    });
  });
}
