import 'package:flutter_tts/flutter_tts.dart';

import '../../../core/constants/app_constants.dart';

typedef SpeakCompletionCallback = void Function();

class TTSService {
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  bool _speaking = false;
  Future<void>? _initFuture;

  List<String> _availableLanguages = [];

  bool get isSpeaking => _speaking;
  List<String> get availableLanguages =>
      List.unmodifiable(_availableLanguages);

  Future<void> initialize() async {
    if (_initialized) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }

    _initFuture = _performInitialize();
    await _initFuture;
  }

  Future<void> _performInitialize() async {
    try {
      _tts.setStartHandler(() {
        _speaking = true;
      });

      _tts.setCompletionHandler(() {
        _speaking = false;
      });

      _tts.setCancelHandler(() {
        _speaking = false;
      });

      _tts.setErrorHandler((dynamic error) {
        _speaking = false;
      });

      await _tts.setPitch(AppConstants.ttsPitch);
      await _tts.setSpeechRate(AppConstants.ttsSpeechRate);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);

      try {
        final languages = await _tts.getLanguages;
        if (languages is List) {
          _availableLanguages = languages
              .map((language) => language.toString())
              .toList();
        }
      } catch (_) {
        _availableLanguages = [];
      }

      _initialized = true;
    } catch (_) {
      _initialized = false;
    } finally {
      _initFuture = null;
    }
  }

  bool _supportsLanguage(String languageCode) {
    if (_availableLanguages.isEmpty) return true;

    return _availableLanguages.any((language) {
      final value = language.toLowerCase().replaceAll('_', '-');
      final requested = languageCode.toLowerCase();

      return value == requested ||
          value.startsWith('$requested-');
    });
  }

  String _detectLanguage(String text) {
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
      return 'ur-PK';
    }

    const romanUrduWords = {
      'hai', 'hain', 'hy', 'aur', 'kya', 'kaise',
      'kaisa', 'kyun', 'nahi', 'nahin', 'haan',
      'acha', 'achha', 'mujhe', 'mera', 'meri',
      'mere', 'apka', 'aap', 'tum', 'karo',
      'kren', 'karna', 'batao', 'btao', 'chahiye',
      'liye', 'mein', 'main', 'krdo', 'kardo',
      'abhi', 'agla', 'pehle', 'phir', 'yeh',
      'yh', 'woh', 'wo', 'theek', 'shukriya',
    };

    final words = text.toLowerCase().split(
      RegExp(r'[^a-z]+'),
    ).where((word) => word.isNotEmpty).toList();

    final matches = words.where(romanUrduWords.contains).length;

    if (words.isNotEmpty && matches >= 2) {
      return 'ur-PK';
    }

    return 'en-US';
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    if (!_initialized) {
      await initialize();
    }

    if (!_initialized) return;

    final clean = text
        .replaceAll(RegExp(r'[*_#`>]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (clean.isEmpty) return;

    final preferredLanguage = _detectLanguage(clean);
    final language = _supportsLanguage(preferredLanguage)
        ? preferredLanguage
        : 'en-US';

    try {
      await _tts.stop();
      await _tts.setLanguage(language);
      _speaking = true;
      await _tts.speak(clean);
    } catch (_) {
      // Ignore TTS playback errors on unsupported devices.
    } finally {
      _speaking = false;
    }
  }

  Future<void> setLanguage(String languageCode) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;

    if (!_supportsLanguage(languageCode)) return;

    try {
      await _tts.setLanguage(languageCode);
    } catch (_) {
      // Requested voice may not be supported by the device.
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Nothing playing.
    }

    _speaking = false;
  }

  void dispose() {
    _speaking = false;
    _tts.stop();
  }
}
