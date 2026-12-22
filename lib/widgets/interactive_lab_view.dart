import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/production_models.dart';
import '../services/performance_profile.dart';
import 'interactive_lab_stub.dart'
    if (dart.library.js_interop) 'interactive_lab_web.dart'
    if (dart.library.io) 'interactive_lab_mobile.dart';

/// Cross-platform sandboxed interactive viewport for Imagine 3D/2D scenes.
///
/// Injects bundled offline `assets/web/three.min.js` when `scene.is3d` is true,
/// sets `window.CLUBES_LOW_END` from [PerformanceProfile] for Redmi 13C /
/// Mali-4xx safety, claims touch/pinch gestures on mobile, and supports
/// one-tap fullscreen expansion on both Web and Mobile.
class InteractiveLabView extends StatefulWidget {
  const InteractiveLabView({
    super.key,
    required this.scene,
    this.height = 460,
    this.expandable = true,
    this.borderRadius,
  });

  final ImagineScene scene;

  /// When null, fills all available vertical space (used in fullscreen studio).
  final double? height;
  final bool expandable;
  final BorderRadius? borderRadius;

  @override
  State<InteractiveLabView> createState() => _InteractiveLabViewState();
}

class _InteractiveLabViewState extends State<InteractiveLabView> {
  static String? _cachedThreeJs;
  String? _fullHtml;

  @override
  void initState() {
    super.initState();
    _prepareHtml();
  }

  @override
  void didUpdateWidget(covariant InteractiveLabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene.id != widget.scene.id ||
        oldWidget.scene.htmlCode != widget.scene.htmlCode) {
      _prepareHtml();
    }
  }

  Future<void> _prepareHtml() async {
    String threeScript = '';
    if (widget.scene.is3d) {
      if (_cachedThreeJs == null) {
        try {
          _cachedThreeJs = await rootBundle.loadString('assets/web/three.min.js');
        } catch (_) {
          _cachedThreeJs = '';
        }
      }
      if (_cachedThreeJs != null && _cachedThreeJs!.isNotEmpty) {
        threeScript = '<script>$_cachedThreeJs</script>';
      }
    }

    var lowEnd = false;
    if (mounted) {
      try {
        lowEnd = Provider.of<PerformanceProfile>(context, listen: false).isLowEnd;
      } catch (_) {}
    }

    final html = '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
<style>
  * { box-sizing: border-box; }
  html, body {
    margin: 0;
    padding: 0;
    width: 100%;
    height: 100%;
    overflow: hidden;
    background: #0B0D1D;
    color: #EEF0FF;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    -webkit-user-select: none;
    user-select: none;
  }
  canvas { display: block; touch-action: none; }
</style>
<script>
  window.CLUBES_LOW_END = ${lowEnd ? 'true' : 'false'};
</script>
$threeScript
</head>
<body>
${widget.scene.htmlCode}
</body>
</html>
''';

    if (mounted) {
      setState(() => _fullHtml = html);
    }
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FullscreenLabScreen(scene: widget.scene),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final html = _fullHtml;
    final viewport = Container(
      height: widget.height,
      width: double.infinity,
      color: const Color(0xFF0B0D1D),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (html == null)
            const Center(child: PulsingDots(color: Colors.white))
          else
            buildPlatformLabViewport(
              key: ValueKey('${widget.scene.id}_${widget.scene.htmlCode.hashCode}'),
              html: html,
            ),
          if (widget.expandable)
            Positioned(
              right: 10,
              bottom: 62,
              child: Material(
                color: const Color(0xD912152E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                  side: const BorderSide(color: Color(0x44FFFFFF)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _openFullscreen,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fullscreen_rounded, size: 16, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Full 3D',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final radius = widget.borderRadius ?? C.leaf(C.rLg, soft: 1);
    if (radius == BorderRadius.zero) return viewport;
    return ClipRRect(borderRadius: radius, child: viewport);
  }
}

/// Full-bleed interactive 3D studio for comfortable touch & mouse exploration.
class FullscreenLabScreen extends StatelessWidget {
  const FullscreenLabScreen({super.key, required this.scene});

  final ImagineScene scene;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0D1D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0D1D),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          scene.title,
          style: C.label.copyWith(color: Colors.white, fontSize: 15),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          tooltip: 'Exit Full 3D',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: InteractiveLabView(
          scene: scene,
          height: null,
          expandable: false,
          borderRadius: BorderRadius.zero,
        ),
      ),
    );
  }
}
