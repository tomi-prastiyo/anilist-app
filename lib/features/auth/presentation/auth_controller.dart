import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../domain/models/user_model.dart';

sealed class AuthState {}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class Authenticated extends AuthState {
  final UserModel user;
  Authenticated(this.user);
}

class GuestMode extends AuthState {}

class Unauthenticated extends AuthState {
  final String? error;
  Unauthenticated([this.error]);
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthController(repo);
});

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _repo;
  int _authOpId = 0;

  AuthController(this._repo) : super(AuthInitial()) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    final opId = ++_authOpId;
    state = AuthLoading();
    try {
      if (_repo.isGuest) {
        if (opId == _authOpId) state = GuestMode();
        return;
      }

      final hasToken = await _repo.hasToken();
      if (opId != _authOpId) return;
      if (!hasToken) {
        state = Unauthenticated();
        return;
      }

      final user = await _repo.getViewer();
      if (opId != _authOpId) return;
      state = Authenticated(user);
    } catch (e) {
      if (opId != _authOpId) return;
      // If fetching user profile fails due to expired token
      await _repo.clearAuth();
      if (opId != _authOpId) return;
      state = Unauthenticated(e.toString());
    }
  }

  Future<void> loginWithToken(String token) async {
    final opId = ++_authOpId;
    state = AuthLoading();
    try {
      await _repo.saveToken(token.trim());
      if (opId != _authOpId) return;
      final user = await _repo.getViewer();
      if (opId != _authOpId) return;
      state = Authenticated(user);
    } catch (e) {
      if (opId != _authOpId) return;
      await _repo.clearAuth();
      if (opId != _authOpId) return;
      state = Unauthenticated('Failed to authenticate: $e');
    }
  }

  void loginAsGuest() {
    ++_authOpId;
    _repo.loginAsGuest();
    state = GuestMode();
  }

  void updateLocalAdultContent(bool enabled) {
    final current = state;
    if (current is Authenticated) {
      state = Authenticated(current.user.copyWith(displayAdultContent: enabled));
    }
  }

  void updateLocalTitleLanguage(String language) {
    final current = state;
    if (current is Authenticated) {
      state = Authenticated(current.user.copyWith(titleLanguage: language));
    }
  }

  /// Refreshes the authenticated viewer profile from AniList without logging out on transient failure.
  Future<void> refreshViewer() async {
    if (state is! Authenticated) return;
    try {
      final user = await _repo.getViewer();
      if (state is Authenticated) {
        state = Authenticated(user);
      }
    } catch (_) {}
  }

  void reportAuthError(String message) {
    if (state is Authenticated || state is GuestMode) return;
    ++_authOpId;
    state = Unauthenticated(message);
  }

  Future<void> logout() async {
    final opId = ++_authOpId;
    state = AuthLoading();
    await _repo.clearAuth();
    if (opId != _authOpId) return;
    state = Unauthenticated();
  }
}
