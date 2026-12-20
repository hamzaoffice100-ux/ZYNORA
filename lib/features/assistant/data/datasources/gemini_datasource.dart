import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

/// Exception thrown when the Gemini backend fails.
class GeminiException implements Exception {
  GeminiException(this.message);
  final String message;

  @override
  String toString() => 'GeminiException: $message';
}

/// Remote datasource wrapping the Google Generative AI SDK.
///
/// Maintains a multi-turn chat session with the SFC Jarvis system persona.
class GeminiDatasource {
  GeminiDatasource({required String apiKey, required String model})
      : _apiKey = apiKey,
        _model = model {
    // NOTE: intentionally does NOT throw when the key is missing —
    // the app must still start so the user can enter a key in-app.
    // Callers check [isConfigured] before making network calls.
    _chat = _createChatSession();
  }

  static const String placeholderKeys = 'your_gemini_api_key_here';

  /// SharedPreferences key under which user-entered keys are stored.
  static const String prefKeyName = 'gemini_api_key';

  /// Stable default model for the google_generative_ai SDK.
  static const String fallbackModel = 'gemini-2.5-flash';

  /// Whether a usable API key has been provided.
  bool get isConfigured =>
      _apiKey.trim().isNotEmpty && _apiKey.trim() != placeholderKeys;

  /// Hot-swaps the API key at runtime (from the in-app settings dialog)
  /// and rebuilds the conversation session synchronously.
  void setSharedContext(String context) {
    final normalized = context.trim();
    if (_sharedContext == normalized) return;
    _sharedContext = normalized;
    _chat = _createChatSession();
    _sessionKey = _apiKey;
  }

  void updateApiKey(String apiKey) {
    _apiKey = apiKey.trim();
    _chat = _createChatSession();
    _sessionKey = _apiKey;
  }

  static const String _systemPersona =
      'You are ZYNORA, an intelligent, futuristic personal AI assistant. '
      'Your personality is confident, calm, helpful and professional. '
      'Communicate naturally in the user\'s preferred language, including '
      'Urdu, Roman Urdu and English. Keep spoken answers concise and clear. '
      'Understand the user\'s intent before responding. Be honest about '
      'your abilities and never claim an action was completed unless it was. '
      'Help with technology, learning, research and everyday tasks.';

  String _apiKey;
  final String _model;
  String _sharedContext = '';
  late ChatSession _chat;

  /// The credential the current [_chat] session was built with.
  String? _sessionKey;

  void _ensureConfigured() {
    if (!isConfigured) {
      throw GeminiException(
        'Gemini API key is not configured. Tap the gear icon to set your key.',
      );
    }
  }

  /// Returns the credential loaded by Injector from secure storage.
  Future<String> _latestApiKey() async => _apiKey;

  /// Rebuilds the chat session whenever the active key has changed,
  /// picking up new credentials while preserving multi-turn behavior.
  void _ensureSession(String key) {
    if (_sessionKey != key) {
      debugPrint('[SFC Jarvis] API key changed — rebuilding chat session.');
      _apiKey = key;
      _chat = _createChatSession();
      _sessionKey = key;
    }
  }

  ChatSession _createChatSession() {
    final generativeModel = GenerativeModel(
      model: _model,
      apiKey: _apiKey,
      systemInstruction: Content.system(
        _sharedContext.isEmpty
            ? _systemPersona
            : '$_systemPersona\n\n'
                'User-approved memory context:\n'
                '$_sharedContext\n\n'
                'Use this context when relevant to the user request.',
      ),
      generationConfig: GenerationConfig(
        temperature: 0.7,
        maxOutputTokens: 512,
      ),
    );
    return generativeModel.startChat();
  }

  /// Maps SDK/network failures to safe, actionable messages.
  String _explain(Object error) {
    final message = error is GenerativeAIException
        ? error.message.toLowerCase()
        : error.toString().toLowerCase();

    if (message.contains('api key') ||
        message.contains('api_key') ||
        message.contains('permission denied') ||
        message.contains('unauthenticated') ||
        message.contains('401') ||
        message.contains('403')) {
      return 'Gemini authentication failed. Check the API key in Provider Settings.';
    }

    if (message.contains('quota') ||
        message.contains('resource_exhausted') ||
        message.contains('429')) {
      return 'Gemini quota or rate limit reached. Check your provider usage.';
    }

    if (message.contains('404') || message.contains('not found')) {
      return 'The configured Gemini model is unavailable.';
    }

    if (message.contains('500') ||
        message.contains('503') ||
        message.contains('unavailable')) {
      return 'Gemini service is temporarily unavailable. Please try again later.';
    }

    if (message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('connection') ||
        message.contains('network')) {
      return 'Network error reaching Gemini. Check your internet connection.';
    }

    if (message.contains('timeout') || message.contains('timed out')) {
      return 'Gemini request timed out. Please try again.';
    }

    return 'Gemini request failed. Please check Provider Settings and try again.';
  }

  /// Sends [prompt] to Gemini with full conversational context.
  /// Returns Jarvis's textual reply.
  Future<String> sendMessage(String prompt) async {
    _ensureConfigured();
    final key = await _latestApiKey();
    _ensureSession(key);
    try {
      final response = await _chat.sendMessage(Content.text(prompt)).timeout(const Duration(seconds: 30));
      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw GeminiException('Empty response from $_model');
      }
      return text.trim();
    } on GeminiException {
      rethrow;
    } on GenerativeAIException catch (e) {
      throw GeminiException(_explain(e));
    } catch (e) {
      throw GeminiException(_explain(e));
    }
  }

  /// One-shot synthesis call (used by web search summarization).
  Future<String> synthesize(String prompt) async {
    _ensureConfigured();
    final key = await _latestApiKey();
    try {
      final model = GenerativeModel(
        model: _model,
        apiKey: key,
        systemInstruction: Content.system(
          'You are SFC Jarvis. Summarize the provided search context into a '
          'concise, natural spoken answer (2-4 sentences). No markdown.',
        ),
      );
      final response = await model.generateContent([Content.text(prompt)]).timeout(const Duration(seconds: 30));
      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw GeminiException('Empty synthesis response');
      }
      return text.trim();
    } on GeminiException {
      rethrow;
    } on GenerativeAIException catch (e) {
      throw GeminiException(_explain(e));
    } catch (e) {
      throw GeminiException(_explain(e));
    }
  }

  /// Resets conversation context (new session).
  void resetSession() => _chat = _createChatSession();
}