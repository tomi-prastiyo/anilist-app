import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import '../../../core/constants/api_constants.dart';

enum UpdateCheckStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  rateLimited,
  error,
}

class GitHubReleaseInfo extends Equatable {
  final String tagName;
  final String version;
  final String name;
  final String body;
  final String htmlUrl;
  final DateTime? publishedAt;
  final String? apkName;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;

  const GitHubReleaseInfo({
    required this.tagName,
    required this.version,
    required this.name,
    required this.body,
    required this.htmlUrl,
    this.publishedAt,
    this.apkName,
    this.apkDownloadUrl,
    this.apkSizeBytes,
  });

  String? get formattedApkSize {
    final bytes = apkSizeBytes;
    if (bytes == null || bytes <= 0) return null;
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  String get primaryDownloadUrl => apkDownloadUrl ?? htmlUrl;

  @override
  List<Object?> get props => [
        tagName,
        version,
        name,
        body,
        htmlUrl,
        publishedAt,
        apkName,
        apkDownloadUrl,
        apkSizeBytes,
      ];
}

class UpdateCheckResult extends Equatable {
  final UpdateCheckStatus status;
  final GitHubReleaseInfo? release;
  final String? errorMessage;

  const UpdateCheckResult({
    required this.status,
    this.release,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [status, release, errorMessage];
}

class GitHubUpdateService {
  final Dio _dio;

  GitHubUpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 12),
                headers: const {'Accept': 'application/vnd.github+json'},
              ),
            );

  /// Strips leading `v`/`V`, whitespace, and build metadata (`+11`).
  static String normalizeVersion(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('v') || trimmed.startsWith('V')) {
      trimmed = trimmed.substring(1);
    }
    final plusIdx = trimmed.indexOf('+');
    if (plusIdx >= 0) {
      trimmed = trimmed.substring(0, plusIdx);
    }
    return trimmed.trim();
  }

  /// Compares two semantic version strings (`major.minor.patch[-prerelease]`).
  /// Returns `> 0` when [a] is newer than [b], `< 0` when older, or `0` when equal.
  static int compareVersions(String a, String b) {
    final normA = normalizeVersion(a);
    final normB = normalizeVersion(b);

    final partsA = _splitVersion(normA);
    final partsB = _splitVersion(normB);

    final maxLen = partsA.core.length > partsB.core.length
        ? partsA.core.length
        : partsB.core.length;
    for (var i = 0; i < maxLen; i++) {
      final segA = i < partsA.core.length ? partsA.core[i] : 0;
      final segB = i < partsB.core.length ? partsB.core[i] : 0;
      if (segA != segB) return segA.compareTo(segB);
    }

    final preA = partsA.preRelease;
    final preB = partsB.preRelease;
    if (preA == null && preB == null) return 0;
    if (preA == null) return 1; // Final release > prerelease
    if (preB == null) return -1;

    final identsA = preA.split('.');
    final identsB = preB.split('.');
    final maxIdents = identsA.length > identsB.length ? identsA.length : identsB.length;
    for (var i = 0; i < maxIdents; i++) {
      if (i >= identsA.length) return -1;
      if (i >= identsB.length) return 1;
      final numA = int.tryParse(identsA[i]);
      final numB = int.tryParse(identsB[i]);
      if (numA != null && numB != null) {
        if (numA != numB) return numA.compareTo(numB);
      } else if (numA != null) {
        return -1;
      } else if (numB != null) {
        return 1;
      } else {
        final cmp = identsA[i].compareTo(identsB[i]);
        if (cmp != 0) return cmp;
      }
    }
    return 0;
  }

  static ({List<int> core, String? preRelease}) _splitVersion(String version) {
    final dashIdx = version.indexOf('-');
    final coreStr = dashIdx >= 0 ? version.substring(0, dashIdx) : version;
    final preRelease = dashIdx >= 0 ? version.substring(dashIdx + 1) : null;
    final core = coreStr
        .split('.')
        .map((s) => int.tryParse(s.trim()) ?? 0)
        .toList();
    return (
      core: core,
      preRelease: (preRelease != null && preRelease.isNotEmpty) ? preRelease : null,
    );
  }

  /// Parses GitHub `/releases/latest` JSON into [GitHubReleaseInfo], skipping
  /// drafts and pre-releases.
  static GitHubReleaseInfo? parseReleaseJson(Map<String, dynamic> json) {
    if (json['draft'] == true || json['prerelease'] == true) {
      return null;
    }

    final tagName = (json['tag_name'] as String?)?.trim() ?? '';
    if (tagName.isEmpty) return null;

    final htmlUrl = (json['html_url'] as String?)?.trim() ??
        ApiConstants.githubReleasesUrl;
    final name = (json['name'] as String?)?.trim();
    final body = (json['body'] as String?)?.trim() ?? '';
    final publishedRaw = json['published_at'] as String?;
    final publishedAt =
        publishedRaw != null ? DateTime.tryParse(publishedRaw) : null;

    String? apkName;
    String? apkUrl;
    int? apkSize;
    final rawAssets = (json['assets'] as List?) ?? const [];
    for (final raw in rawAssets) {
      if (raw is! Map) continue;
      final assetName = (raw['name'] as String?)?.trim() ?? '';
      final downloadUrl = (raw['browser_download_url'] as String?)?.trim() ?? '';
      if (assetName.isEmpty || downloadUrl.isEmpty) continue;
      final lower = assetName.toLowerCase();
      if (!lower.endsWith('.apk')) continue;

      final size = (raw['size'] as num?)?.toInt();
      if (lower.startsWith('mankai')) {
        apkName = assetName;
        apkUrl = downloadUrl;
        apkSize = size;
        break;
      }
      apkName ??= assetName;
      apkUrl ??= downloadUrl;
      apkSize ??= size;
    }

    return GitHubReleaseInfo(
      tagName: tagName,
      version: normalizeVersion(tagName),
      name: (name != null && name.isNotEmpty) ? name : 'Mankai $tagName',
      body: body,
      htmlUrl: htmlUrl,
      publishedAt: publishedAt,
      apkName: apkName,
      apkDownloadUrl: apkUrl,
      apkSizeBytes: apkSize,
    );
  }

  Future<UpdateCheckResult> checkForUpdate({
    required String currentVersion,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.githubLatestReleaseApiUrl,
        options: Options(
          headers: {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'Mankai-App/${normalizeVersion(currentVersion)}',
          },
        ),
      );

      final data = response.data;
      if (data is! Map) {
        return const UpdateCheckResult(
          status: UpdateCheckStatus.error,
          errorMessage: 'Unexpected response format from GitHub Releases.',
        );
      }

      final release = parseReleaseJson(
        data is Map<String, dynamic> ? data : Map<String, dynamic>.from(data),
      );
      if (release == null) {
        return const UpdateCheckResult(status: UpdateCheckStatus.upToDate);
      }

      final cmp = compareVersions(release.version, currentVersion);
      return UpdateCheckResult(
        status: cmp > 0
            ? UpdateCheckStatus.updateAvailable
            : UpdateCheckStatus.upToDate,
        release: release,
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode ?? 0;
      if (code == 403 || code == 429) {
        return const UpdateCheckResult(
          status: UpdateCheckStatus.rateLimited,
          errorMessage:
              'GitHub API rate limit reached. Open the Releases page directly.',
        );
      }
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        errorMessage: code > 0
            ? 'GitHub returned HTTP $code.'
            : 'Unable to check GitHub Releases. Check your connection.',
      );
    } catch (_) {
      return const UpdateCheckResult(
        status: UpdateCheckStatus.error,
        errorMessage: 'Unable to check for updates right now.',
      );
    }
  }
}
