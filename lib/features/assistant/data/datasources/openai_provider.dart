import '../../domain/services/ai_provider.dart';
import 'openai_datasource.dart';

class OpenAIProvider implements AIProvider {
  OpenAIProvider(this._datasource);

  final OpenAIDatasource _datasource;
  String _sharedContext = '';

  @override
  void setSharedContext(String context) {
    _sharedContext = context.trim();
  }

  @override
  String get id => 'openai';

  @override
  String get name => 'OpenAI';

  @override
  bool get isConfigured => _datasource.isConfigured;

  @override
  Future<String> sendMessage(String message) {
    final prompt = _sharedContext.isEmpty
        ? message
        : 'User-approved memory context:\n'
            '$_sharedContext\n\n'
            'Current user message:\n$message';

    return _datasource.sendMessage(prompt);
  }

  @override
  void resetConversation() {
    // OpenAI datasource currently has no persistent session.
  }
}
