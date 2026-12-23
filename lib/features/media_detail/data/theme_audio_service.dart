import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum ThemeAudioStatus {
  idle,
  loading,
  playing,
  paused,
  error,
}

class ThemeAudioState {
  final String? trackId;
  final ThemeAudioStatus status;

  const ThemeAudioState({
    this.trackId,
    this.status = ThemeAudioStatus.idle,
  });

  bool isActiveFor(String id) =>
      trackId == id &&
      (status == ThemeAudioStatus.loading ||
          status == ThemeAudioStatus.playing ||
          status == ThemeAudioStatus.paused);
}

/// Manages native Android in-app streaming previews for anime theme songs.
class ThemeAudioService {
  static const MethodChannel _channel = MethodChannel('com.tomiprastiyo.mankai/theme_audio');
  static final ThemeAudioService instance = ThemeAudioService._();

  final ValueNotifier<ThemeAudioState> state = ValueNotifier(const ThemeAudioState());
  final StreamController<String> _completedController = StreamController<String>.broadcast();

  /// Fires whenever a track finishes playing natively (before state resets to idle).
  Stream<String> get onTrackCompleted => _completedController.stream;

  ThemeAudioService._() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onStateChanged') return;
    final args = call.arguments as Map?;
    if (args == null) return;
    final trackId = args['trackId'] as String?;
    final rawStatus = args['status'] as String?;
    final mapped = switch (rawStatus) {
      'loading' => ThemeAudioStatus.loading,
      'playing' => ThemeAudioStatus.playing,
      'paused' => ThemeAudioStatus.paused,
      'error' => ThemeAudioStatus.error,
      'completed' || 'stopped' || _ => ThemeAudioStatus.idle,
    };
    state.value = ThemeAudioState(
      trackId: mapped == ThemeAudioStatus.idle ? null : trackId,
      status: mapped,
    );
    if (rawStatus == 'completed' && trackId != null) {
      _completedController.add(trackId);
    }
  }

  Future<void> play(
    String trackId,
    List<String> urls, {
    int fadeInMs = 0,
    double volume = 1.0,
    String? title,
    String? artist,
    String? animeTitle,
  }) async {
    if (urls.isEmpty) return;
    state.value = ThemeAudioState(trackId: trackId, status: ThemeAudioStatus.loading);
    try {
      await _channel.invokeMethod('play', {
        'trackId': trackId,
        'urls': urls,
        'fadeInMs': fadeInMs,
        'volume': volume,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        if (artist != null && artist.trim().isNotEmpty) 'artist': artist.trim(),
        if (animeTitle != null && animeTitle.trim().isNotEmpty)
          'animeTitle': animeTitle.trim(),
      });
    } on MissingPluginException {
      state.value = const ThemeAudioState(status: ThemeAudioStatus.idle);
    } catch (_) {
      state.value = ThemeAudioState(trackId: trackId, status: ThemeAudioStatus.error);
    }
  }

  Future<void> pause() async {
    try {
      await _channel.invokeMethod('pause');
      final cur = state.value;
      if (cur.trackId != null) {
        state.value = ThemeAudioState(trackId: cur.trackId, status: ThemeAudioStatus.paused);
      }
    } on MissingPluginException {
      state.value = const ThemeAudioState();
    } catch (_) {}
  }

  Future<void> resume({int fadeInMs = 0}) async {
    try {
      await _channel.invokeMethod('resume', {'fadeInMs': fadeInMs});
      final cur = state.value;
      if (cur.trackId != null) {
        state.value = ThemeAudioState(trackId: cur.trackId, status: ThemeAudioStatus.playing);
      }
    } on MissingPluginException {
      state.value = const ThemeAudioState();
    } catch (_) {}
  }

  Future<void> stop() async {
    state.value = const ThemeAudioState();
    try {
      await _channel.invokeMethod('stop');
    } on MissingPluginException {
      // Ignore in widget tests / non-Android platforms
    } catch (_) {}
  }
}
