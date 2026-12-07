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
      _activeProviderId == null
          ? null
          : _providers[_activeProviderId];

  bool selectProvider(String providerId) {
    final provider = _providers[providerId];

    if (provider == null || !provider.isConfigured) {
      return false;
    }

    _activeProviderId = providerId;
    return true;
  }

  Future<String> sendMessage(String message) async {
    final provider = activeProvider;

    if (provider == null || !provider.isConfigured) {
      throw StateError('No configured AI provider is selected.');
    }

    return provider.sendMessage(message);
  }

  void resetConversation() {
    activeProvider?.resetConversation();
  }
}
