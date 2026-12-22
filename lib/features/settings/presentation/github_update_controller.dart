import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/app_info_service.dart';
import '../../../core/storage/local_storage_service.dart';
import '../data/github_update_service.dart';

final githubUpdateServiceProvider = Provider<GitHubUpdateService>((ref) {
  return GitHubUpdateService();
});

final githubUpdateControllerProvider =
    StateNotifierProvider<GitHubUpdateController, GitHubUpdateState>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  final service = ref.watch(githubUpdateServiceProvider);
  return GitHubUpdateController(storage, service);
});

class GitHubUpdateState extends Equatable {
  final bool autoCheckEnabled;
  final UpdateCheckStatus status;
  final GitHubReleaseInfo? latestRelease;
  final String? errorMessage;
  final String? skippedTag;
  final int? lastCheckedAtEpochSec;

  const GitHubUpdateState({
    this.autoCheckEnabled = true,
    this.status = UpdateCheckStatus.idle,
    this.latestRelease,
    this.errorMessage,
    this.skippedTag,
    this.lastCheckedAtEpochSec,
  });

  GitHubUpdateState copyWith({
    bool? autoCheckEnabled,
    UpdateCheckStatus? status,
    GitHubReleaseInfo? latestRelease,
    bool clearRelease = false,
    String? errorMessage,
    bool clearError = false,
    String? skippedTag,
    bool clearSkippedTag = false,
    int? lastCheckedAtEpochSec,
  }) {
    return GitHubUpdateState(
      autoCheckEnabled: autoCheckEnabled ?? this.autoCheckEnabled,
      status: status ?? this.status,
      latestRelease:
          clearRelease ? null : (latestRelease ?? this.latestRelease),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      skippedTag: clearSkippedTag ? null : (skippedTag ?? this.skippedTag),
      lastCheckedAtEpochSec:
          lastCheckedAtEpochSec ?? this.lastCheckedAtEpochSec,
    );
  }

  @override
  List<Object?> get props => [
        autoCheckEnabled,
        status,
        latestRelease,
        errorMessage,
        skippedTag,
        lastCheckedAtEpochSec,
      ];
}

class GitHubUpdateController extends StateNotifier<GitHubUpdateState> {
  final LocalStorageService _storage;
  final GitHubUpdateService _service;

  static const Duration autoCheckCooldown = Duration(hours: 24);

  GitHubUpdateController(this._storage, this._service)
      : super(
          GitHubUpdateState(
            autoCheckEnabled: _storage.getBool(
              LocalStorageService.keyUpdateAutoCheck,
              defaultValue: true,
            ),
            skippedTag: _storage.getString(
              LocalStorageService.keyUpdateSkippedTag,
            ),
            lastCheckedAtEpochSec: _storage.getInt(
              LocalStorageService.keyUpdateLastCheckedAt,
            ),
          ),
        );

  bool _isWithinCooldown(DateTime now) {
    final last = state.lastCheckedAtEpochSec;
    if (last == null || last <= 0) return false;
    final lastDt = DateTime.fromMillisecondsSinceEpoch(last * 1000);
    return now.difference(lastDt) < autoCheckCooldown;
  }

  Future<UpdateCheckResult> checkForUpdates({
    bool force = true,
    String? currentVersionOverride,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    if (!force) {
      if (!state.autoCheckEnabled || _isWithinCooldown(clock)) {
        return const UpdateCheckResult(status: UpdateCheckStatus.idle);
      }
    }

    if (state.status == UpdateCheckStatus.checking) {
      return const UpdateCheckResult(status: UpdateCheckStatus.checking);
    }

    state = state.copyWith(
      status: UpdateCheckStatus.checking,
      clearError: true,
    );

    final currentVersion =
        currentVersionOverride ?? await AppInfoService.getAppVersion();
    final result = await _service.checkForUpdate(currentVersion: currentVersion);
    if (!mounted) return result;

    if (result.status == UpdateCheckStatus.upToDate ||
        result.status == UpdateCheckStatus.updateAvailable) {
      final epochSec = clock.millisecondsSinceEpoch ~/ 1000;
      await _storage.setInt(
        LocalStorageService.keyUpdateLastCheckedAt,
        epochSec,
      );
      if (!mounted) return result;

      final isSkippedAuto = !force &&
          result.status == UpdateCheckStatus.updateAvailable &&
          result.release?.tagName != null &&
          result.release?.tagName == state.skippedTag;

      state = state.copyWith(
        status: isSkippedAuto ? UpdateCheckStatus.upToDate : result.status,
        latestRelease: result.release,
        lastCheckedAtEpochSec: epochSec,
        clearError: true,
      );

      if (isSkippedAuto) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          release: result.release,
        );
      }
      return result;
    }

    state = state.copyWith(
      status: result.status,
      errorMessage: result.errorMessage,
    );
    return result;
  }

  Future<void> setAutoCheckEnabled(bool enabled) async {
    state = state.copyWith(autoCheckEnabled: enabled);
    await _storage.setBool(LocalStorageService.keyUpdateAutoCheck, enabled);
  }

  Future<void> skipReleaseTag(String tagName) async {
    final trimmed = tagName.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(
      skippedTag: trimmed,
      status: UpdateCheckStatus.upToDate,
    );
    await _storage.setString(LocalStorageService.keyUpdateSkippedTag, trimmed);
  }

  Future<void> clearSkippedTag() async {
    state = state.copyWith(clearSkippedTag: true);
    await _storage.remove(LocalStorageService.keyUpdateSkippedTag);
  }
}
