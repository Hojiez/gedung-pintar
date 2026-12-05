import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/constants/app_strings.dart';

/// Shows the Midtrans payment page inside the app (mobile only).
///
/// Closes by itself when the page goes to [finishUrl], or when the user
/// closes it. Either way the caller then asks the server how the payment
/// stands; what the page says is never trusted.
class PaymentWebViewScreen extends StatefulWidget {
  const PaymentWebViewScreen({
    super.key,
    required this.paymentUrl,
    required this.finishUrl,
  });

  final String paymentUrl;
  final String finishUrl;

  /// Opens the payment page and waits until it is closed.
  static Future<void> open(
    BuildContext context, {
    required String paymentUrl,
    required String finishUrl,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) =>
          PaymentWebViewScreen(paymentUrl: paymentUrl, finishUrl: finishUrl),
    ),
  );

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p / 100);
          },
          onNavigationRequest: (request) => _onNavigation(request.url),
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  NavigationDecision _onNavigation(String url) {
    if (url.startsWith(widget.finishUrl)) {
      _close();
      return NavigationDecision.prevent;
    }
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme != 'http' && uri.scheme != 'https') {
      // E-wallet and bank apps (gojek://, shopeeid://, intent://...).
      _openOutside(uri);
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  Future<void> _openOutside(Uri uri) async {
    var opened = await _launch(uri);
    if (!opened && uri.scheme == 'intent') {
      // Android intent links carry a web fallback.
      final fallback = RegExp(r'S\.browser_fallback_url=([^;]+)')
          .firstMatch(uri.toString())
          ?.group(1);
      if (fallback != null) {
        opened = await _launch(Uri.parse(Uri.decodeComponent(fallback)));
      }
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.paymentAppMissing)),
      );
    }
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.paymentTitle),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: _close,
        ),
        bottom: _progress < 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
