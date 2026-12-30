import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/madoka_assets.dart';
import '../constants/pripri_assets.dart';
import '../constants/yuyuyu_assets.dart';
import '../storage/local_storage_service.dart';
import 'app_theme.dart';

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, AppThemeMode>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return ThemeModeNotifier(storage);
});

final yuyuyuHeroineProvider =
    StateNotifierProvider<YuYuYuHeroineNotifier, YuYuYuHeroine>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return YuYuYuHeroineNotifier(storage);
});

final pripriAgentProvider =
    StateNotifierProvider<PriPriAgentNotifier, PriPriAgent>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return PriPriAgentNotifier(storage);
});

final madokaCharacterProvider =
    StateNotifierProvider<MadokaCharacterNotifier, MadokaCharacter>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return MadokaCharacterNotifier(storage);
});

final yuyuyuVisualSettingsProvider =
    StateNotifierProvider<YuYuYuVisualSettingsNotifier, YuYuYuVisualSettings>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return YuYuYuVisualSettingsNotifier(storage);
});

final yuyuyuInlineStatusProvider =
    StateNotifierProvider<YuYuYuInlineStatusNotifier, String?>((ref) {
  return YuYuYuInlineStatusNotifier();
});

class YuYuYuVisualSettings extends Equatable {
  final bool ambientWallpaper;
  final bool subtlePetals;

  const YuYuYuVisualSettings({
    this.ambientWallpaper = false,
    this.subtlePetals = true,
  });

  YuYuYuVisualSettings copyWith({
    bool? ambientWallpaper,
    bool? subtlePetals,
  }) {
    return YuYuYuVisualSettings(
      ambientWallpaper: ambientWallpaper ?? this.ambientWallpaper,
      subtlePetals: subtlePetals ?? this.subtlePetals,
    );
  }

  @override
  List<Object?> get props => [
        ambientWallpaper,
        subtlePetals,
      ];
}

class ThemeModeNotifier extends StateNotifier<AppThemeMode> {
  final LocalStorageService _storage;

  ThemeModeNotifier(this._storage)
      : super(_stringToThemeMode(_storage.getString(LocalStorageService.keyAppTheme)));

  void setThemeMode(AppThemeMode mode) {
    state = mode;
    _storage.setString(LocalStorageService.keyAppTheme, mode.name);
  }

  static AppThemeMode _stringToThemeMode(String? val) {
    if (val == AppThemeMode.dark.name) return AppThemeMode.dark;
    if (val == AppThemeMode.light.name) return AppThemeMode.light;
    if (val == AppThemeMode.system.name) return AppThemeMode.system;
    if (val == AppThemeMode.princessPrincipal.name) {
      return AppThemeMode.princessPrincipal;
    }
    if (val == AppThemeMode.madoka.name) {
      return AppThemeMode.madoka;
    }
    return AppThemeMode.yuyuyu;
  }
}

class YuYuYuHeroineNotifier extends StateNotifier<YuYuYuHeroine> {
  final LocalStorageService _storage;

  YuYuYuHeroineNotifier(this._storage)
      : super(YuYuYuAssets.byId(_storage.getString(LocalStorageService.keyYuyuyuHeroine)));

  void setHeroine(YuYuYuHeroine heroine) {
    state = heroine;
    _storage.setString(LocalStorageService.keyYuyuyuHeroine, heroine.id);
  }
}

class PriPriAgentNotifier extends StateNotifier<PriPriAgent> {
  final LocalStorageService _storage;

  PriPriAgentNotifier(this._storage)
      : super(PriPriAssets.byId(_storage.getString(LocalStorageService.keyPripriAgent)));

  void setAgent(PriPriAgent agent) {
    state = agent;
    _storage.setString(LocalStorageService.keyPripriAgent, agent.id);
  }
}

class MadokaCharacterNotifier extends StateNotifier<MadokaCharacter> {
  final LocalStorageService _storage;

  MadokaCharacterNotifier(this._storage)
      : super(
          MadokaAssets.byId(
            _storage.getString(LocalStorageService.keyMadokaCharacter),
          ),
        );

  void setCharacter(MadokaCharacter character) {
    state = character;
    _storage.setString(LocalStorageService.keyMadokaCharacter, character.id);
  }
}

class YuYuYuVisualSettingsNotifier extends StateNotifier<YuYuYuVisualSettings> {
  final LocalStorageService _storage;

  YuYuYuVisualSettingsNotifier(this._storage)
      : super(
          YuYuYuVisualSettings(
            ambientWallpaper: _storage.getBool(
              LocalStorageService.keyYuyuyuAmbientWallpaper,
              defaultValue: false,
            ),
            subtlePetals: _storage.getBool(
              LocalStorageService.keyYuyuyuSubtlePetals,
              defaultValue: true,
            ),
          ),
        );

  void setAmbientWallpaper(bool enabled) {
    state = state.copyWith(ambientWallpaper: enabled);
    _storage.setBool(LocalStorageService.keyYuyuyuAmbientWallpaper, enabled);
  }

  void setSubtlePetals(bool enabled) {
    state = state.copyWith(subtlePetals: enabled);
    _storage.setBool(LocalStorageService.keyYuyuyuSubtlePetals, enabled);
  }

  void applySettings(YuYuYuVisualSettings settings) {
    state = settings;
    _storage.setBool(
      LocalStorageService.keyYuyuyuAmbientWallpaper,
      settings.ambientWallpaper,
    );
    _storage.setBool(
      LocalStorageService.keyYuyuyuSubtlePetals,
      settings.subtlePetals,
    );
  }
}

/// Non-intrusive inline status line for the Hero Terminal (auto-clears after 3s).
class YuYuYuInlineStatusNotifier extends StateNotifier<String?> {
  Timer? _clearTimer;

  YuYuYuInlineStatusNotifier() : super(null);

  void showProgressSaved({
    required bool isManga,
    required int newProgress,
  }) {
    showMessage('✓ ${isManga ? 'Ch' : 'Ep'} $newProgress saved inline');
  }

  void showMessage(String message) {
    _clearTimer?.cancel();
    state = message;
    _clearTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) state = null;
    });
  }

  void clear() {
    _clearTimer?.cancel();
    if (mounted) state = null;
  }

  @override
  void dispose() {
    _clearTimer?.cancel();
    super.dispose();
  }
}
