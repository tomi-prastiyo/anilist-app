import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/feedback/error_view.dart';

class AniListProfileMediaWebViewScreen extends StatefulWidget {
  const AniListProfileMediaWebViewScreen({super.key});

  @override
  State<AniListProfileMediaWebViewScreen> createState() =>
      _AniListProfileMediaWebViewScreenState();
}

class _AniListProfileMediaWebViewScreenState
    extends State<AniListProfileMediaWebViewScreen> {
  static const String _settingsUrl = 'https://anilist.co/settings';
  static const MethodChannel _mediaChannel =
      MethodChannel('com.tomiprastiyo.mankai/profile_media');

  late final WebViewController _controller;
  double _progress = 0;
  String? _errorMessage;
  bool _showTipBanner = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) {
              setState(() => _progress = (p / 100.0).clamp(0.0, 1.0));
            }
          },
          onPageStarted: (_) {
            if (mounted) setState(() => _errorMessage = null);
          },
          onWebResourceError: (error) {
            if ((error.isForMainFrame ?? true) && mounted) {
              setState(() => _errorMessage = error.description.isNotEmpty
                  ? error.description
                  : 'Failed to load AniList settings.');
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_settingsUrl));

    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setOnShowFileSelector((params) async {
        try {
          final uriString = await _mediaChannel.invokeMethod<String>('pickImage');
          if (uriString != null && uriString.isNotEmpty) {
            return [uriString];
          }
        } catch (_) {}
        return const [];
      });
    }
  }

  Future<void> _openInExternalBrowser() async {
    final uri = Uri.parse(_settingsUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final fgOnAccent =
        accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        } else if (mounted) {
          nav.pop();
        }
      },
      child: Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          title: const Text(
            'Edit Avatar & Banner',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'Reload',
              icon: const Icon(Icons.refresh_rounded, size: 20),
              onPressed: () {
                setState(() => _errorMessage = null);
                _controller.reload();
              },
            ),
            IconButton(
              tooltip: 'Open in Browser',
              icon: const Icon(Icons.open_in_new_rounded, size: 19),
              onPressed: _openInExternalBrowser,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: fgOnAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Done & Sync',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_progress > 0 && _progress < 1)
              LinearProgressIndicator(
                value: _progress,
                minHeight: 2.5,
                color: accent,
                backgroundColor: context.appSurface,
              ),
            if (_showTipBanner)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                color: accent.withValues(alpha: 0.12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 16, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Upload your new Avatar or Banner on AniList below, then tap Done & Sync.',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.appTextPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: context.appTextSecondary,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                      onPressed: () => setState(() => _showTipBanner = false),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _errorMessage != null
                  ? ErrorView(
                      message: _errorMessage!,
                      onRetry: () {
                        setState(() => _errorMessage = null);
                        _controller.reload();
                      },
                    )
                  : WebViewWidget(controller: _controller),
            ),
          ],
        ),
      ),
    );
  }
}
