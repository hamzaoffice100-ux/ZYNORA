import 'package:flutter_tts/flutter_tts.dart';

import '../../../core/constants/app_constants.dart';

class TTSService {
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  bool _speaking = false;
  Future<void>? _initFuture;

  String? _lastError;
  List<String> _availableLanguages = [];

  bool get isSpeaking => _speaking;
  String? get lastError => _lastError;
  List<String> get availableLanguages =>
      List.unmodifiable(_availableLanguages);

  Future<void> initialize() async {
    if (_initialized) return;

    final pending = _initFuture;
    if (pending != null) {
      await pending;
      return;
    }

    final future = _performInitialize();
    _initFuture = future;

    try {
      await future;
    } finally {
      if (identical(_initFuture, future)) {
        _initFuture = null;
      }
    }
  }

  Future<void> _performInitialize() async {
    _lastError = null;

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
        _lastError = 'Text-to-speech playback error: $error';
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
    } catch (error) {
      _initialized = false;
      _speaking = false;
      _lastError = 'Text-to-speech initialization failed: $error';
    }
  }

  bool _supportsLanguage(String languageCode) {
    if (_availableLanguages.isEmpty) return true;

    final requested = languageCode.toLowerCase().replaceAll('_', '-');

    return _availableLanguages.any((language) {
      final value = language.toLowerCase().replaceAll('_', '-');
      return value == requested || value.startsWith('$requested-');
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

    final words = text.toLowerCase()
        .split(RegExp(r'[^a-z]+'))
        .where((word) => word.isNotEmpty)
        .toList();

    final matches = words.where(romanUrduWords.contains).length;

    if (words.isNotEmpty && matches >= 2) {
      return 'ur-PK';
    }

    return 'en-US';
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    _lastError = null;

    await initialize();

    if (!_initialized) {
      _lastError ??= 'Text-to-speech is not available on this device.';
      return;
    }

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
      final result = await _tts.speak(clean);

      if (result == 0) {
        throw Exception('The Android TTS engine rejected the speech request.');
      }
    } catch (error) {
      _speaking = false;
      _lastError = 'Could not speak the response: $error';
    } finally {
      _speaking = false;
    }
  }

  Future<void> setLanguage(String languageCode) async {
    await initialize();
    if (!_initialized || !_supportsLanguage(languageCode)) return;

    try {
      await _tts.setLanguage(languageCode);
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not select voice language: $error';
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (error) {
      _lastError = 'Could not stop speech: $error';
    }

    _speaking = false;
  }

  void dispose() {
    _speaking = false;
    _tts.stop();
  }
}
