import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Widget buildPlatformLabViewport({required Key key, required String html}) {
  return _WebLabIframe(key: key, html: html);
}

class _WebLabIframe extends StatefulWidget {
  const _WebLabIframe({super.key, required this.html});
  final String html;

  @override
  State<_WebLabIframe> createState() => _WebLabIframeState();
}

class _WebLabIframeState extends State<_WebLabIframe> {
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'clubes-lab-${DateTime.now().microsecondsSinceEpoch}-${widget.html.hashCode}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final iframe = web.HTMLIFrameElement()
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..setAttribute('sandbox', 'allow-scripts')
        ..srcdoc = widget.html.toJS;
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
