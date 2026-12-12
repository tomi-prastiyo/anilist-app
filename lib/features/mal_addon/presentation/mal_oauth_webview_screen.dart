import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/feedback/error_view.dart';
import '../data/mal_api_client.dart';

/// In-app OAuth 2.0 PKCE (`plain`) WebView flow for MyAnimeList.
class MalOAuthWebViewScreen extends StatefulWidget {
  final void Function(String code, String codeVerifier) onCodeReceived;
  final void Function(String error)? onError;

  const MalOAuthWebViewScreen({
    super.key,
    required this.onCodeReceived,
    this.onError,
  });

  @override
  State<MalOAuthWebViewScreen> createState() => _MalOAuthWebViewScreenState();
}

class _MalOAuthWebViewScreenState extends State<MalOAuthWebViewScreen> {
  late final WebViewController _controller;
  late final String _codeVerifier;
  late final String _state;
  double _progress = 0;
  String? _errorMessage;
  bool _hasHandledCallback = false;

  @override
  void initState() {
    super.initState();
    _codeVerifier = MalApiClient.generateCodeVerifier();
    _state = MalApiClient.generateState();
    final authUri = MalApiClient.buildAuthorizationUri(
      codeVerifier: _codeVerifier,
      state: _state,
    );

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
            if (mounted) setState(() => _errorMessage = null);
            _checkCallbackUrl(url);
          },
          onPageFinished: (String url) {
            if (mounted) setState(() => _progress = 1.0);
            _checkCallbackUrl(url);
          },
          onWebResourceError: (WebResourceError error) {
            if (!_hasHandledCallback &&
                (error.isForMainFrame ?? true) &&
                mounted) {
              final url = error.url ?? '';
              if (url.startsWith(ApiConstants.malRedirectUri)) return;
              setState(() => _errorMessage = error.description.isNotEmpty
                  ? error.description
                  : 'Failed to load MyAnimeList login page.');
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (_checkCallbackUrl(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(authUri);
  }

  bool _checkCallbackUrl(String url) {
    if (_hasHandledCallback) return true;
    if (!url.startsWith(ApiConstants.malRedirectUri)) return false;

    _hasHandledCallback = true;
    final uri = Uri.tryParse(url);
    final code = uri?.queryParameters['code'];
    final returnedState = uri?.queryParameters['state'];
    final err = uri?.queryParameters['error'];

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    if (err != null && err.isNotEmpty) {
      widget.onError?.call('MyAnimeList authorization failed: $err');
      return true;
    }
    if (returnedState != null && returnedState != _state) {
      widget.onError?.call('MyAnimeList state verification failed.');
      return true;
    }
    if (code != null && code.isNotEmpty) {
      widget.onCodeReceived(code, _codeVerifier);
    } else {
      widget.onError?.call('MyAnimeList did not return an authorization code.');
    }
    return true;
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
            'Connect MyAnimeList',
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
