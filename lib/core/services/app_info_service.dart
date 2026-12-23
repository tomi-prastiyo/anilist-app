import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';

final appVersionProvider = FutureProvider<String>((ref) {
  return AppInfoService.getAppVersion();
});

class AppInfoService {
  AppInfoService._();

  static const MethodChannel _channel =
      MethodChannel('com.tomiprastiyo.mankai/app_info');

  static String? _cachedVersion;

  static Future<String> getAppVersion() async {
    if (_cachedVersion != null && _cachedVersion!.isNotEmpty) {
      return _cachedVersion!;
    }
    try {
      final version = await _channel.invokeMethod<String>('getAppVersion');
      if (version != null && version.trim().isNotEmpty) {
        _cachedVersion = version.trim();
        return _cachedVersion!;
      }
    } on MissingPluginException {
      // Fall back to default version on non-Android platforms or unit tests.
    } on PlatformException {
      // Fall back safely if package info lookup fails.
    }
    return ApiConstants.appVersionFallback;
  }
}
