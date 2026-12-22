import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Runtime performance profile.
///
/// The target device is a Redmi 13C: a Helio G85, 4 GB RAM, a Mali-4xx
/// class GPU and a 1600x720 panel. Flutter will happily run 60 fps on a
/// developer laptop and stutter on that phone, so the app needs to know
/// which class of device it is on and trade visual richness for frames.
///
/// The tradeoffs that matter on a Mali-4xx / 4 GB device:
///  * no shader-based ripples (InkSparkle)
///  * no backdrop blur (there is none in the app, and it must stay that
///    way — BackdropFilter is the single most expensive thing you can put
///    in a Flutter list on that GPU)
///  * images decoded at display size, not source size
///  * shorter list caches, so fewer widgets are alive at once
///  * animations slightly slower, because a fast animation on a slow GPU
///    is worse than a calm one
class PerformanceProfile extends ChangeNotifier {
  PerformanceProfile();

  /// RAM in megabytes, when the platform can tell us.
  int? _deviceMemoryMb;

  /// The device's pixel ratio, used as a proxy for GPU class.
  double _pixelRatio = 3;

  /// The physical panel size in device pixels, when the platform reports it.
  ui.Size? _physicalSize;

  bool _lowEnd = false;

  /// True when the app is running on a device we should treat as low-end.
  bool get isLowEnd => _lowEnd;

  /// The RAM the device reported, for diagnostics.
  int? get deviceMemoryMb => _deviceMemoryMb;

  /// The pixel ratio the device reported.
  double get pixelRatio => _pixelRatio;

  /// The physical panel size the device reported, for diagnostics.
  ui.Size? get physicalSize => _physicalSize;

  /// The decode width for a full-width image.
  int get cardDecodeWidth => _lowEnd ? 480 : 720;

  /// The decode width for an avatar.
  int get avatarDecodeWidth => _lowEnd ? 64 : 96;

  /// How far ahead of the viewport a list keeps its widgets alive.
  double get listCacheExtent => _lowEnd ? 120 : 250;

  /// Multiplier applied to every animation duration.
  double get motionScale => _lowEnd ? 1.25 : 1.0;

  /// Called once at startup with what the platform reports.
  ///
  /// Flutter exposes the display, not the RAM. On Android the panel is a
  /// good enough proxy: the 720x1600 / 2.0x class (Redmi 13C, Tecno Spark,
  /// itel A-series) is exactly the tier that drops frames, while a
  /// 1080x2400 / 3.0x panel has the GPU headroom for full quality. If a
  /// platform later gives us real memory, pass it in and the RAM rule
  /// takes precedence.
  void configure({
    int? deviceMemoryMb,
    double? pixelRatio,
    ui.Size? physicalSize,
  }) {
    final views = ui.PlatformDispatcher.instance.views;
    final view = views.isEmpty ? null : views.first;

    final dpr = pixelRatio ?? view?.devicePixelRatio ?? 3.0;
    final size = physicalSize ?? view?.physicalSize;

    _deviceMemoryMb = deviceMemoryMb;
    _pixelRatio = dpr;
    _physicalSize = size;

    final lowRam = deviceMemoryMb != null && deviceMemoryMb <= 3072;

    // Physical short side, in device pixels. 720p and below is the
    // entry-level tier; 1080p is mid-range and keeps full quality.
    final shortSide = size?.shortestSide;
    final lowRes = shortSide != null && shortSide <= 800;

    // A 720p panel is the entry-level signature, whatever its DPR. A
    // 1080p panel with 3 GB or less is caught by the RAM rule. The DPR
    // check is kept as a diagnostic, not a second gate.
    final newValue = lowRam || lowRes;
    if (newValue != _lowEnd) {
      _lowEnd = newValue;
      notifyListeners();
    }
  }

  /// Lets the user force the profile, which is also how we test the
  /// low-end path on a fast machine.
  void setLowEnd(bool value) {
    if (_lowEnd == value) return;
    _lowEnd = value;
    notifyListeners();
  }

  String get label => _lowEnd ? 'Low-end mode' : 'Full quality';

  String get description => _lowEnd
      ? 'Shorter animations and smaller images so the app stays smooth'
      : 'Full animation and image quality';
}
