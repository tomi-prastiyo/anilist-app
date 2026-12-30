import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/app_info_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../home/presentation/home_screen.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../../media_list/presentation/media_list_screen.dart';
import '../../notifications/data/local_notification_service.dart';
import '../../notifications/presentation/notification_settings_provider.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/data/github_update_service.dart';
import '../../settings/presentation/github_update_controller.dart';
import '../../settings/presentation/widgets/update_available_sheet.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;
  final Set<int> _activatedTabs = {0};
  StreamSubscription<String>? _notifTapSub;
  Timer? _updateCheckTimer;

  final List<Widget> _screens = const [
    HomeScreen(),
    MediaListScreen(type: 'ANIME'),
    MediaListScreen(type: 'MANGA'),
    SearchScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    final notifService = ref.read(localNotificationServiceProvider);
    notifService.init();
    _notifTapSub = notifService.onNotificationTap.listen(_handleNotificationRoute);

    Future.microtask(() async {
      if (!mounted) return;
      final settings = ref.read(notificationSettingsProvider);
      if (settings.enabled) {
        final rawLists = ref.read(animeListControllerProvider).valueOrNull;
        await ref
            .read(notificationSettingsProvider.notifier)
            .syncNative(rawAnimeLists: rawLists);
      }
      final initialRoute = await notifService.getInitialRoute();
      if (mounted && initialRoute != null && initialRoute.isNotEmpty) {
        _handleNotificationRoute(initialRoute);
      }
    });

    _updateCheckTimer = Timer(
      const Duration(seconds: 2),
      _runSilentUpdateCheck,
    );
  }

  Future<void> _runSilentUpdateCheck() async {
    if (!mounted) return;
    final currentVersion = ref.read(appVersionProvider).valueOrNull ??
        ApiConstants.appVersionFallback;
    final result = await ref
        .read(githubUpdateControllerProvider.notifier)
        .checkForUpdates(force: false, currentVersionOverride: currentVersion);
    if (!mounted) return;
    if (result.status != UpdateCheckStatus.updateAvailable ||
        result.release == null) {
      return;
    }

    final release = result.release!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Mankai ${release.tagName} is available!'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'View',
          textColor: context.appAccent,
          onPressed: () {
            if (!mounted) return;
            UpdateAvailableSheet.show(
              context,
              currentVersion: currentVersion,
              release: release,
              onSkipVersion: () => ref
                  .read(githubUpdateControllerProvider.notifier)
                  .skipReleaseTag(release.tagName),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _updateCheckTimer?.cancel();
    _notifTapSub?.cancel();
    super.dispose();
  }

  void _handleNotificationRoute(String route) {
    if (!mounted) return;
    if (route == 'notifications') {
      Navigator.of(context).push(
        AppPageRoute(page: const NotificationsScreen()),
      );
      return;
    }
    if (route.startsWith('media:')) {
      final id = int.tryParse(route.substring('media:'.length));
      if (id != null && id > 0) {
        Navigator.of(context).push(
          AppPageRoute(page: MediaDetailScreen(mediaId: id)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<Map<String, dynamic>>>>(
      animeListControllerProvider,
      (prev, next) {
        final lists = next.valueOrNull;
        if (lists != null) {
          final settings = ref.read(notificationSettingsProvider);
          if (settings.enabled && settings.airingReminders) {
            ref
                .read(notificationSettingsProvider.notifier)
                .syncNative(rawAnimeLists: lists);
          }
        }
      },
    );

    ref.listen<AuthState>(
      authControllerProvider,
      (prev, next) {
        if (next is Unauthenticated) {
          ref.read(localNotificationServiceProvider).cancelAll();
        } else if (next is Authenticated) {
          final settings = ref.read(notificationSettingsProvider);
          if (settings.enabled) {
            ref.read(notificationSettingsProvider.notifier).syncNative();
          }
        }
      },
    );
    return Scaffold(
      backgroundColor: context.appBackground,
      body: IndexedStack(
        index: _currentIndex,
        children: List.generate(
          _screens.length,
          (i) => _activatedTabs.contains(i) ? _screens[i] : const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: Container(
        color: context.appBackground,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                color: context.isAnimeTheme ? null : (context.isDark ? null : Colors.white),
                gradient: context.isDark
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: context.isYuYuYu
                            ? const [
                                Color(0xFF26183D),
                                Color(0xFF170F26),
                              ]
                            : context.isPrincessPrincipal
                                ? const [
                                    Color(0xFF211E26),
                                    Color(0xFF131118),
                                  ]
                                : context.isMadoka
                                    ? const [
                                        Color(0xFF181822),
                                        Color(0xFF0C0C12),
                                      ]
                                    : const [
                                        Color(0xFF172334),
                                        Color(0xFF121B28),
                                      ],
                      )
                    : null,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: context.isAnimeTheme
                      ? context.appSecondaryAccent.withValues(alpha: 0.32)
                      : (context.isDark ? context.appBorder : AppColors.lightBorder),
                  width: context.isAnimeTheme ? 1.1 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: context.isDark ? 0.45 : 0.10),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: context.appAccent.withValues(alpha: context.isAnimeTheme ? 0.16 : 0.08),
                    blurRadius: context.isAnimeTheme ? 14 : 12,
                    offset: const Offset(0, 0),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildNavItem(0, Icons.explore_outlined, Icons.explore_rounded, 'Home'),
                  _buildNavItem(1, Icons.tv_outlined, Icons.tv_rounded, 'Anime'),
                  _buildNavItem(2, Icons.menu_book_outlined, Icons.menu_book_rounded, 'Manga'),
                  _buildNavItem(3, Icons.search_rounded, Icons.search_rounded, 'Search'),
                  _buildNavItem(4, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData outlineIcon, IconData activeIcon, String label) {
    final isSelected = _currentIndex == index;
    final activeColor = context.appAccent;

    return Expanded(
      child: Semantics(
        label: label,
        selected: isSelected,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_currentIndex != index) {
              HapticFeedback.lightImpact();
              setState(() {
                _currentIndex = index;
                _activatedTabs.add(index);
              });
            }
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: isSelected ? 12 : 8,
                  vertical: 2.5,
                ),
                decoration: isSelected
                    ? BoxDecoration(
                        color: activeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: context.isAnimeTheme
                            ? Border.all(color: activeColor.withValues(alpha: 0.40), width: 1)
                            : null,
                      )
                    : null,
                child: AnimatedScale(
                  scale: isSelected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    isSelected ? activeIcon : outlineIcon,
                    key: ValueKey<bool>(isSelected),
                    size: 20,
                    color: isSelected ? activeColor : context.appTextSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? activeColor : context.appTextMuted,
                ),
              ),
              if (context.isAnimeTheme) ...[
                const SizedBox(height: 1.5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: isSelected ? 4 : 0,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: isSelected ? context.appSecondaryAccent : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
