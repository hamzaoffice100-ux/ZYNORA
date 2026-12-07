import '../../domain/services/ai_provider.dart';
import 'local_llm_datasource.dart';

class LocalLLMProvider implements AIProvider {
  LocalLLMProvider(this._datasource);

  final LocalLLMDatasource _datasource;
  String _sharedContext = '';

  @override
  void setSharedContext(String context) {
    _sharedContext = context.trim();
  }

  @override
  String get id => 'local';

  @override
  String get name => 'Local Offline AI';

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
    _datasource.resetConversation();
  }
}
