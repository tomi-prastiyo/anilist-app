/// Pure-Dart helper to extract YouTube video IDs and build canonical watch,
/// nocookie embed, and thumbnail URLs from all common YouTube URL formats.
class YoutubeUrlUtil {
  YoutubeUrlUtil._();

  static final RegExp _bareIdRegex = RegExp(r'^[A-Za-z0-9_-]{11}$');

  static final RegExp _urlIdRegex = RegExp(
    r'(?:youtube\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/|v/)|youtube-nocookie\.com/embed/|youtu\.be/)([A-Za-z0-9_-]{6,})',
    caseSensitive: false,
  );

  /// Extracts a YouTube video ID from `watch?v=`, `youtu.be/`, `shorts/`,
  /// `live/`, `embed/`, `music.youtube.com`, or a bare 11-char ID.
  static String? extractVideoId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (_bareIdRegex.hasMatch(trimmed)) return trimmed;

    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final host = uri.host.toLowerCase();
      if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
        final v = uri.queryParameters['v'];
        if (v != null && RegExp(r'^[A-Za-z0-9_-]{6,}$').hasMatch(v)) {
          return v;
        }
        final segs = uri.pathSegments;
        if (segs.length >= 2 &&
            (segs[0] == 'shorts' ||
                segs[0] == 'live' ||
                segs[0] == 'embed' ||
                segs[0] == 'v')) {
          final id = segs[1];
          if (RegExp(r'^[A-Za-z0-9_-]{6,}$').hasMatch(id)) return id;
        }
      } else if (host == 'youtu.be' && uri.pathSegments.isNotEmpty) {
        final id = uri.pathSegments.first;
        if (RegExp(r'^[A-Za-z0-9_-]{6,}$').hasMatch(id)) return id;
      }
    }

    return _urlIdRegex.firstMatch(trimmed)?.group(1);
  }

  /// Whether [raw] points to a recognized YouTube URL.
  static bool isYoutubeUrl(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('youtube.com/') ||
        lower.contains('youtube-nocookie.com/') ||
        lower.contains('youtu.be/');
  }

  /// Canonical watch URL (`https://www.youtube.com/watch?v=<id>`), or null.
  static String? watchUrl(String raw) {
    final id = extractVideoId(raw);
    return id != null ? 'https://www.youtube.com/watch?v=$id' : null;
  }

  /// Privacy-enhanced embed URL (`youtube-nocookie.com`) suitable for WebView iframe playback.
  static String? embedUrl(String raw, {bool autoplay = false}) {
    final id = extractVideoId(raw);
    if (id == null) return null;
    final ap = autoplay ? 1 : 0;
    return 'https://www.youtube-nocookie.com/embed/$id?autoplay=$ap&playsinline=1&rel=0&modestbranding=1';
  }

  /// High-quality static thumbnail URL (`https://img.youtube.com/vi/<id>/hqdefault.jpg`).
  static String? thumbnailUrl(String raw) {
    final id = extractVideoId(raw);
    return id != null ? 'https://img.youtube.com/vi/$id/hqdefault.jpg' : null;
  }
}
