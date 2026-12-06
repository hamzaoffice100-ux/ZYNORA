import '../../domain/services/ai_provider.dart';
import 'openai_datasource.dart';

class OpenAIProvider implements AIProvider {
  OpenAIProvider(this._datasource);

  final OpenAIDatasource _datasource;

  @override
  String get id => 'openai';

  @override
  String get name => 'OpenAI';

  @override
  bool get isConfigured => _datasource.isConfigured;

  @override
  Future<String> sendMessage(String message) {
    return _datasource.sendMessage(message);
  }

  @override
  void resetConversation() {
    // OpenAI datasource currently has no persistent session.
  }
}
