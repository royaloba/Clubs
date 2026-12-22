import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the app is currently reaching the network.
enum Connectivity {
  /// Normal case: everything is live.
  online,

  /// The device is on a slow or expensive connection. We shrink payloads,
  /// skip video, and show text-first results.
  slow,

  /// No usable connection. Everything must come from the local cache.
  offline,
}

/// Network conditions, and the low-data switch a user can set themselves.
///
/// Nigeria's data is expensive and often metered, so the app treats
/// bandwidth as a first-class input rather than an afterthought. A student
/// on 2GB of data in a term should still be able to learn.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService();

  static const _prefsKey = 'clubes.low_data_mode';
  static const _cacheKey = 'clubes.last_sync';

  SharedPreferences? _prefs;
  bool _userLowData = false;
  Connectivity _state = Connectivity.online;
  DateTime? _lastSync;

  /// Set by the user in Profile → Low data mode. When on, the app never
  /// downloads video, and only loads a club's materials when the student
  /// opens that club.
  bool get userLowData => _userLowData;

  Connectivity get state => _state;

  bool get isOffline => _state == Connectivity.offline;

  bool get isSlow => _state != Connectivity.online;

  /// True when the app should avoid fetching anything big.
  bool get shouldSkipHeavyMedia =>
      _userLowData || _state == Connectivity.slow || _state == Connectivity.offline;

  DateTime? get lastSync => _lastSync;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _userLowData = _prefs?.getBool(_prefsKey) ?? false;
    final stamp = _prefs?.getString(_cacheKey);
    _lastSync = stamp == null ? null : DateTime.tryParse(stamp);
    notifyListeners();
  }

  Future<void> setUserLowData(bool value) async {
    _userLowData = value;
    await _prefs?.setBool(_prefsKey, value);
    notifyListeners();
  }

  /// Called by the real connectivity plugin once wired up.
  void update(Connectivity next) {
    if (_state == next) return;
    _state = next;
    notifyListeners();
  }

  Future<void> markSynced() async {
    _lastSync = DateTime.now();
    await _prefs?.setString(_cacheKey, _lastSync!.toIso8601String());
    notifyListeners();
  }

  /// A human phrase for the offline banner.
  String get statusLabel => switch (_state) {
        Connectivity.online => 'Online',
        Connectivity.slow => 'Saving data',
        Connectivity.offline => 'Offline — your work is saved',
      };
}

/// Small helpers for keeping the app smooth on a 2 GB phone.
class Performance {
  Performance._();

  /// Images are decoded at the size they are drawn, not at full
  /// resolution. A 3000px mentor photo would otherwise cost ~36 MB of
  /// RAM as a bitmap on a device that has 2 GB in total.
  static const int avatarDecodeWidth = 96;

  static const int cardDecodeWidth = 720;

  /// Below this we drop shadows and blur effects, which are the first
  /// thing to cost frames on a low-end GPU.
  static const int lowRamThresholdMb = 3072;

  /// Long lists use this cap so a club with 500 messages does not build
  /// 500 widgets up front.
  static const int listCacheExtent = 250;

  /// Animation durations scale up a little on low-end devices: a fast
  /// animation on a slow GPU is worse than a slightly slower one.
  static Duration scale(Duration d, bool lowEnd) =>
      lowEnd ? d * 1.25 : d;
}

/// A tiny debouncer used for search-as-you-type, so we do not fire a
/// request on every keystroke.
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;
  Timer? _timer;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() => _timer?.cancel();
}
