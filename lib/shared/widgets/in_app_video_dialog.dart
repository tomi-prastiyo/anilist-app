import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/youtube_url_util.dart';

/// Launches a URL externally (YouTube app / browser) without failing on strict
/// package visibility checks, falling back to platformDefault if needed.
Future<void> launchExternalVideoOrWebUrl(String rawUrl) async {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return;
  final canonical = YoutubeUrlUtil.isYoutubeUrl(trimmed)
      ? (YoutubeUrlUtil.watchUrl(trimmed) ?? trimmed)
      : trimmed;
  final uri = Uri.tryParse(canonical);
  if (uri == null) return;
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
  } catch (_) {
    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {}
  }
}

/// Reusable modal video player supporting HTML5 WebM/MP4 videos and YouTube embeds.
class InAppVideoDialog {
  InAppVideoDialog._();

  static void show(
    BuildContext context, {
    required String url,
    String? fallbackUrl,
    required bool isYoutube,
    required Color accentColor,
    String? title,
  }) {
    HapticFeedback.lightImpact();
    final externalTarget =
        isYoutube ? (YoutubeUrlUtil.watchUrl(url) ?? url) : url;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              color: const Color(0xFF111827),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    isYoutube ? Icons.play_circle_fill_rounded : Icons.movie_rounded,
                    color: accentColor,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title ?? (isYoutube ? 'YouTube Video' : 'Video Player'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.style(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.open_in_new_rounded, color: Colors.white70, size: 18),
                    tooltip: 'Open externally',
                    onPressed: () => launchExternalVideoOrWebUrl(externalTarget),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            AspectRatio(
              aspectRatio: 16 / 9,
              child: InlineVideoWebView(
                url: url,
                fallbackUrl: fallbackUrl,
                isYoutube: isYoutube,
                autoplayWithSound: true,
              ),
            ),
            if (isYoutube)
              Container(
                color: const Color(0xFF111827),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Playback restricted on some YouTube videos?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white60,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => launchExternalVideoOrWebUrl(externalTarget),
                      style: TextButton.styleFrom(
                        foregroundColor: accentColor,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: const Text(
                        'Watch on YouTube',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shared inline 16:9 WebView player for HTML5 `<video>` streams and YouTube embeds.
class InlineVideoWebView extends StatefulWidget {
  final String url;
  final String? fallbackUrl;
  final bool isYoutube;
  final bool autoplayWithSound;

  const InlineVideoWebView({
    super.key,
    required this.url,
    this.fallbackUrl,
    required this.isYoutube,
    this.autoplayWithSound = false,
  });

  @override
  State<InlineVideoWebView> createState() => _InlineVideoWebViewState();
}

class _InlineVideoWebViewState extends State<InlineVideoWebView> {
  static const String _chromeMobileUserAgent =
      'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(_chromeMobileUserAgent)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (request) {
            final dest = request.url;
            if (widget.isYoutube &&
                (dest.contains('youtube.com/watch') || dest.contains('youtu.be/'))) {
              launchExternalVideoOrWebUrl(dest);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    if (widget.isYoutube) {
      final embedSrc =
          YoutubeUrlUtil.embedUrl(widget.url, autoplay: true) ?? widget.url;
      final escapedEmbed = _htmlEscapeAttr(embedSrc);
      final iframeHtml = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
  <style>
    html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: #000; overflow: hidden; }
    iframe { width: 100%; height: 100%; border: 0; display: block; }
  </style>
</head>
<body>
  <iframe
    src="$escapedEmbed"
    referrerpolicy="strict-origin-when-cross-origin"
    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
    allowfullscreen>
  </iframe>
</body>
</html>
''';
      _controller.loadHtmlString(
        iframeHtml,
        baseUrl: 'https://www.youtube-nocookie.com',
      );
    } else {
      final escaped = _htmlEscapeAttr(widget.url);
      final fb = widget.fallbackUrl?.trim();
      final fallbackSource = (fb != null && fb.isNotEmpty && fb != widget.url)
          ? '\n    <source src="${_htmlEscapeAttr(fb)}" />'
          : '';
      final mutedAttr = widget.autoplayWithSound ? '' : 'muted';
      final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
  <style>
    html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: #000; display: flex; align-items: center; justify-content: center; overflow: hidden; }
    video { width: 100%; height: 100%; object-fit: contain; outline: none; }
  </style>
</head>
<body>
  <video controls autoplay loop playsinline $mutedAttr preload="auto">
    <source src="$escaped" />$fallbackSource
  </video>
</body>
</html>
''';
      _controller.loadHtmlString(html);
    }
  }

  static String _htmlEscapeAttr(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: WebViewWidget(controller: _controller)),
        if (_isLoading)
          const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Colors.white70,
            ),
          ),
      ],
    );
  }
}
