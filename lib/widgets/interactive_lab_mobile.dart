import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget buildPlatformLabViewport({required Key key, required String html}) {
  return _MobileLabWebView(key: key, html: html);
}

class _MobileLabWebView extends StatefulWidget {
  const _MobileLabWebView({super.key, required this.html});
  final String html;

  @override
  State<_MobileLabWebView> createState() => _MobileLabWebViewState();
}

class _MobileLabWebViewState extends State<_MobileLabWebView> {
  late final WebViewController _controller;

  /// Eagerly claims touch drag & pinch gestures inside the 3D WebView so
  /// parent scroll views never fight orbiting or dragging sliders on mobile.
  static final Set<Factory<OneSequenceGestureRecognizer>> _gestures = {
    Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
  };

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0B0D1D))
      ..loadHtmlString(widget.html);
  }

  @override
  void didUpdateWidget(covariant _MobileLabWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html) {
      _controller.loadHtmlString(widget.html);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(
      controller: _controller,
      gestureRecognizers: _gestures,
    );
  }
}
