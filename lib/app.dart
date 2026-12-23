import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/data/auth_callback_service.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/splash_loading_screen.dart';
import 'features/navigation/presentation/main_shell_screen.dart';
import 'shared/widgets/mankai_motifs.dart';
import 'shared/widgets/sakura_petals_overlay.dart';

class AniListApp extends ConsumerStatefulWidget {
  const AniListApp({super.key});

  @override
  ConsumerState<AniListApp> createState() => _AniListAppState();
}

class _AniListAppState extends ConsumerState<AniListApp> {
  StreamSubscription<String>? _authCallbackSub;
  final Set<String> _handledCallbackUris = <String>{};

  @override
  void initState() {
    super.initState();
    final callbackService = ref.read(authCallbackServiceProvider);
    _authCallbackSub = callbackService.uriStream.listen(_handleAuthCallbackUri);
    unawaited(_checkInitialAuthCallback());
  }

  Future<void> _checkInitialAuthCallback() async {
    final initialUri =
        await ref.read(authCallbackServiceProvider).getInitialCallbackUri();
    if (!mounted || initialUri == null || initialUri.isEmpty) return;
    _handleAuthCallbackUri(initialUri);
  }

  void _handleAuthCallbackUri(String rawUri) {
    final trimmed = rawUri.trim();
    if (trimmed.isEmpty || _handledCallbackUris.contains(trimmed)) return;

    final parsed = AuthCallbackService.parseCallbackUri(trimmed);
    if (parsed.isSuccess) {
      final current = ref.read(authControllerProvider);
      if (current is Authenticated) return;
      _handledCallbackUris.add(trimmed);
      unawaited(
        ref.read(authControllerProvider.notifier).loginWithToken(parsed.accessToken!),
      );
      return;
    }

    if (parsed.error != null) {
      _handledCallbackUris.add(trimmed);
      ref
          .read(authControllerProvider.notifier)
          .reportAuthError('AniList login failed: ${parsed.error}');
    }
  }

  @override
  void dispose() {
    _authCallbackSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final heroine = ref.watch(yuyuyuHeroineProvider);
    final visualSettings = ref.watch(yuyuyuVisualSettingsProvider);
    final authState = ref.watch(authControllerProvider);

    final isYuYuYu = themeMode == AppThemeMode.yuyuyu;
    final flutterThemeMode = switch (themeMode) {
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark || AppThemeMode.yuyuyu => ThemeMode.dark,
      AppThemeMode.system => ThemeMode.system,
    };

    return MaterialApp(
      title: 'Mankai',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: isYuYuYu ? AppTheme.yuyuyuTheme(heroine) : AppTheme.darkTheme,
      themeMode: flutterThemeMode,
      themeAnimationDuration: const Duration(milliseconds: 280),
      builder: (context, child) {
        if (!isYuYuYu || child == null) return child ?? const SizedBox.shrink();
        return Stack(
          children: [
            child,
            Positioned.fill(
              child: MankaiJukaiBackdrop(accentColor: heroine.accentColor),
            ),
            if (visualSettings.subtlePetals)
              Positioned.fill(
                child: SakuraPetalsOverlay(
                  petalColor: heroine.accentColor,
                  particleStyle: heroine.particleStyle,
                ),
              ),
          ],
        );
      },
      home: switch (authState) {
        AuthLoading() || AuthInitial() => const SplashLoadingScreen(),
        Authenticated() || GuestMode() => const MainShellScreen(),
        Unauthenticated() => const LoginScreen(),
      },
    );
  }
}
