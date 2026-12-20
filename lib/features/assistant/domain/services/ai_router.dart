import 'ai_provider.dart';

/// Safe diagnostic information for a failed provider.
class ProviderFailure {
  const ProviderFailure({
    required this.provider,
    required this.category,
  });

  final String provider;
  final String category;

  @override
  String toString() => '$provider: $category';
}

/// Thrown when every configured provider fails.
class AllProvidersFailedException implements Exception {
  const AllProvidersFailedException(this.failures);

  final List<ProviderFailure> failures;

  @override
  String toString() =>
      'All enabled AI providers failed: ${failures.join('; ')}';
}

/// Selects and manages all configured AI providers.
class AIRouter {
  AIRouter(List<AIProvider> providers) {
    for (final provider in providers) {
      _providers[provider.id] = provider;
    }
  }

  final Map<String, AIProvider> _providers = {};
  String? _activeProviderId;
  String _sharedContext = '';

  /// Automatic provider fallback is enabled by default.
  bool fallbackEnabled = true;

  void setSharedContext(String context) {
    _sharedContext = context.trim();

    for (final provider in _providers.values) {
      provider.setSharedContext(_sharedContext);
    }
  }

  String get sharedContext => _sharedContext;

  List<AIProvider> get providers => List.unmodifiable(_providers.values);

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

  /// Uses the active provider first, then configured alternatives.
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
      if (!fallbackEnabled) rethrow;

      final failures = <ProviderFailure>[
        ProviderFailure(
          provider: active.name,
          category: _classifyError(error),
        ),
      ];

      for (final provider in _providers.values) {
        if (provider.id == active.id ||
            provider.id == 'local' ||
            !provider.isConfigured) {
          continue;
        }

        try {
          return await provider.sendMessage(message);
        } catch (fallbackError) {
          failures.add(
            ProviderFailure(
              provider: provider.name,
              category: _classifyError(fallbackError),
            ),
          );
        }
      }

      throw AllProvidersFailedException(
        List.unmodifiable(failures),
      );
    }
  }

  String _classifyError(Object error) {
    final message = error.toString().toLowerCase();

    if (message.contains('401') ||
        message.contains('403') ||
        message.contains('unauthorized') ||
        message.contains('invalid api key') ||
        message.contains('authentication')) {
      return 'authentication';
    }

    if (message.contains('429') ||
        message.contains('quota') ||
        message.contains('rate limit')) {
      return 'quota or rate limit';
    }

    if (message.contains('timeout') ||
        message.contains('timed out')) {
      return 'timeout';
    }

    if (message.contains('socketexception') ||
        message.contains('network') ||
        message.contains('connection')) {
      return 'network';
    }

    if (message.contains('500') ||
        message.contains('502') ||
        message.contains('503') ||
        message.contains('504') ||
        message.contains('server')) {
      return 'server unavailable';
    }

    if (message.contains('404') || message.contains('model')) {
      return 'model unavailable';
    }

    return 'request failed';
  }

  void resetConversation() {
    for (final provider in _providers.values) {
      provider.resetConversation();
    }
  }
}
