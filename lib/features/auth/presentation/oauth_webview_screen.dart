import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/feedback/error_view.dart';
import '../data/auth_callback_service.dart';

class OAuthWebViewScreen extends StatefulWidget {
  final Function(String token) onTokenReceived;

  const OAuthWebViewScreen({
    super.key,
    required this.onTokenReceived,
  });

  @override
  State<OAuthWebViewScreen> createState() => _OAuthWebViewScreenState();
}

class _OAuthWebViewScreenState extends State<OAuthWebViewScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  String? _errorMessage;
  bool _hasHandledToken = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int p) {
            if (mounted) {
              setState(() => _progress = (p / 100.0).clamp(0.0, 1.0));
            }
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() => _errorMessage = null);
            }
            _checkUrlForToken(url);
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() => _progress = 1.0);
            }
            _checkUrlForToken(url);
          },
          onWebResourceError: (WebResourceError error) {
            if (!_hasHandledToken && (error.isForMainFrame ?? true) && mounted) {
              final url = error.url ?? '';
              if (url.startsWith(ApiConstants.anilistRedirectUri)) return;
              setState(() => _errorMessage = error.description.isNotEmpty
                  ? error.description
                  : 'Failed to load AniList login page.');
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (_checkUrlForToken(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(ApiConstants.anilistAuthUrl));
  }

  bool _checkUrlForToken(String url) {
    if (_hasHandledToken) return true;

    final parsed = AuthCallbackService.parseCallbackUri(url);
    if (parsed.isSuccess) {
      _hasHandledToken = true;
      // Safely pop this screen before notifying callback to prevent Navigator assertion crash
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      widget.onTokenReceived(parsed.accessToken!);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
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
            'Login to AniList',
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
          ],
        ),
        body: Column(
          children: [
            if (_progress > 0 && _progress < 1)
              LinearProgressIndicator(
                value: _progress,
                minHeight: 2.5,
                color: context.appAccent,
                backgroundColor: context.appSurface,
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
