import 'ai_provider.dart';

/// Selects and manages the active AI provider.
class AIRouter {
  AIRouter(List<AIProvider> providers) {
    for (final provider in providers) {
      _providers[provider.id] = provider;
    }
  }

  final Map<String, AIProvider> _providers = {};
  String? _activeProviderId;
  String _sharedContext = '';

  /// Automatic provider fallback is disabled unless explicitly enabled.
  bool fallbackEnabled = false;

  void setSharedContext(String context) {
    _sharedContext = context.trim();

    for (final provider in _providers.values) {
      provider.setSharedContext(_sharedContext);
    }
  }

  String get sharedContext => _sharedContext;

  List<AIProvider> get providers =>
      List.unmodifiable(_providers.values);

  String? get activeProviderId => _activeProviderId;

  AIProvider? get activeProvider =>
      _activeProviderId == null ? null : _providers[_activeProviderId];

  bool selectProvider(String providerId) {
    final provider = _providers[providerId];

    if (provider == null || !provider.isConfigured) {
      return false;
    }

    _activeProviderId = providerId;
    return true;
  }

  /// Sends only to the selected provider, without fallback.
  Future<String> sendMessageUsingActiveProvider(String message) async {
    final provider = activeProvider;

    if (provider == null || !provider.isConfigured) {
      throw StateError(
        'No configured active AI provider. Open Provider Settings first.',
      );
    }

    return provider.sendMessage(message);
  }

  /// Uses the active provider. Other providers are tried only after
  /// the user explicitly enables fallback in settings.
  Future<String> sendMessage(String message) async {
    final active = activeProvider;

    if (active == null || !active.isConfigured) {
      throw StateError(
        'No configured active AI provider. Open Provider Settings first.',
      );
    }

    try {
      return await active.sendMessage(message);
    } catch (error) {
      if (!fallbackEnabled) {
        rethrow;
      }

      Object lastError = error;

      for (final provider in _providers.values) {
        if (provider.id == active.id ||
            provider.id == 'local' ||
            !provider.isConfigured) {
          continue;
        }

        try {
          return await provider.sendMessage(message);
        } catch (fallbackError) {
          lastError = fallbackError;
        }
      }

      throw Exception('All enabled AI providers failed. Last error: $lastError');
    }
  }

  void resetConversation() {
    for (final provider in _providers.values) {
      provider.resetConversation();
    }
  }
}
