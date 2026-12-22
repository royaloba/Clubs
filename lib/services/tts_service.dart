import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// One text-to-speech engine for the whole app.
///
/// A speaker button is the cheapest accessibility win in the product: it
/// serves a 10-year-old still learning to read, a student on a shared phone
/// who cannot play audio out loud, and an adult revising on a bus. The OS
/// engine is already on the device, so it adds no model weight and works
/// offline.
///
/// The service is deliberately a single instance: two buttons speaking at
/// once is a bug, and the second should stop the first.
class TtsService extends ChangeNotifier {
  TtsService();

  final FlutterTts _tts = FlutterTts();

  bool _ready = false;
  bool _available = true;
  String? _speakingId;
  String? _currentWord;
  int _startOffset = 0;
  int _endOffset = 0;

  /// True while a passage is being read.
  bool get isSpeaking => _speakingId != null;

  /// The id of the passage currently being read, if any.
  String? get speakingId => _speakingId;

  /// The word the OS engine is speaking right now. Not every platform
  /// reports progress; when it does not, this stays null and the UI shows
  /// a quieter "reading" state.
  String? get currentWord => _currentWord;

  int get startOffset => _startOffset;
  int get endOffset => _endOffset;

  /// False when the platform has no TTS engine. The button hides rather than
  /// failing in front of a child.
  bool get isAvailable => _available;

  Future<void> _init() async {
    if (_ready) return;
    try {
      // en-NG is the right voice when the engine has it; en-GB is the
      // fallback on devices that only ship a generic English voice.
      final languages = await _tts.getLanguages;
      final hasNg = languages is List &&
          languages.any((l) => l.toString().toLowerCase() == 'en-ng');
      await _tts.setLanguage(hasNg ? 'en-NG' : 'en-GB');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(false);
      _tts.setCompletionHandler(_clear);
      _tts.setCancelHandler(_clear);
      _tts.setErrorHandler((_) => _clear());
      _tts.setProgressHandler((text, start, end, word) {
        _startOffset = start;
        _endOffset = end;
        _currentWord = word.trim().isEmpty ? null : word.trim();
        notifyListeners();
      });
      _ready = true;
    } catch (_) {
      // A device with no engine should not crash a lesson.
      _available = false;
      _ready = true;
      notifyListeners();
    }
  }

  void _clear() {
    if (_speakingId == null && _currentWord == null) return;
    _speakingId = null;
    _currentWord = null;
    _startOffset = 0;
    _endOffset = 0;
    notifyListeners();
  }

  /// Reads [text] for [id]. Tapping the same id again stops it.
  Future<void> toggle({required String id, required String text}) async {
    if (text.trim().isEmpty) return;
    if (_speakingId == id) {
      await stop();
      return;
    }

    await _init();
    if (!_available) return;

    try {
      await _tts.stop();
      _speakingId = id;
      _currentWord = null;
      _startOffset = 0;
      _endOffset = 0;
      notifyListeners();
      await _tts.speak(text);
    } catch (_) {
      _clear();
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Nothing to stop.
    }
    _clear();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
