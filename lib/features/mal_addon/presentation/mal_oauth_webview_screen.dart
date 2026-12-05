import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/constants/api_constants.dart';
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
  static const Color _malBlue = Color(0xFF2E51A2);

  late final WebViewController _controller;
  late final String _codeVerifier;
  late final String _state;
  bool _isLoading = true;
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
          onPageStarted: (String url) {
            if (mounted) setState(() => _isLoading = true);
            _checkCallbackUrl(url);
          },
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
            _checkCallbackUrl(url);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect MyAnimeList'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _controller.reload(),
          ),
        ],
        bottom: _isLoading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  color: _malBlue,
                ),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
