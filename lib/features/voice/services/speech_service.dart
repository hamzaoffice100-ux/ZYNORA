import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

typedef SpeechResultCallback = void Function(String text, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);
typedef SpeechStatusCallback = void Function(bool listening);

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _initialized = false;
  bool _listening = false;
  Future<bool>? _initializationFuture;

  String _localeId = 'en_US';

  SpeechErrorCallback? _onError;
  SpeechStatusCallback? _onStatus;

  bool get isAvailable => _initialized && _speech.isAvailable;
  bool get isListening => _listening;
  String get currentLocale => _localeId;

  Future<bool> initialize() {
    if (_initialized && _speech.isAvailable) {
      return Future<bool>.value(true);
    }

    final pending = _initializationFuture;
    if (pending != null) return pending;

    final future = _initializeOnce();
    _initializationFuture = future;

    return future.whenComplete(() {
      if (identical(_initializationFuture, future)) {
        _initializationFuture = null;
      }
    });
  }

  Future<bool> _initializeOnce() async {
    try {
      var permission = await Permission.microphone.status;

      if (!permission.isGranted) {
        permission = await Permission.microphone.request();
      }

      if (!permission.isGranted) {
        _onError?.call('Microphone permission denied.');
        return false;
      }

      _initialized = await _speech.initialize(
        onError: (error) {
          _listening = false;
          _onError?.call(error.errorMsg);
          _onStatus?.call(false);
        },
        onStatus: (status) {
          _listening = status == 'listening';
          _onStatus?.call(_listening);
        },
      );

      return _initialized && _speech.isAvailable;
    } catch (error) {
      _initialized = false;
      _listening = false;
      _onError?.call('Speech initialization failed: $error');
      return false;
    }
  }

  Future<List<stt.LocaleName>> getAvailableLocales() async {
    if (!await initialize()) return [];

    try {
      return await _speech.locales();
    } catch (_) {
      return [];
    }
  }

  Future<bool> setLanguage(String localeId) async {
    if (!await initialize()) return false;

    try {
      final locales = await _speech.locales();
      final available = locales.any(
        (locale) => locale.localeId == localeId,
      );

      if (!available) return false;

      _localeId = localeId;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> listen({
    required SpeechResultCallback onResult,
    required SpeechErrorCallback onError,
    required SpeechStatusCallback onStatus,
    bool partialResults = true,
  }) async {
    _onError = onError;
    _onStatus = onStatus;

    if (_listening) return;

    if (!await initialize()) {
      onError(
        'Speech recognition unavailable. Check microphone permission and speech services.',
      );
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) {
          final text = result.recognizedWords.trim();

          if (text.isNotEmpty) {
            onResult(text, result.finalResult);
          }
        },
        localeId: _localeId,
        listenOptions: stt.SpeechListenOptions(
          partialResults: partialResults,
          cancelOnError: true,
          listenMode: stt.ListenMode.confirmation,
        ),
      );
    } catch (error) {
      _listening = false;
      onError('Could not start listening: $error');
      onStatus(false);
    }
  }

  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {
      // Recognition may already be stopped.
    }

    _listening = false;
    _onStatus?.call(false);
  }

  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {
      // Nothing to cancel.
    }

    _listening = false;
    _onStatus?.call(false);
  }

  void dispose() {
    _speech.cancel();
    _listening = false;
    _initialized = false;
  }
}
