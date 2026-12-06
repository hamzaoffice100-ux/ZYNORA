import '../../domain/services/ai_provider.dart';
import 'local_llm_datasource.dart';

class LocalLLMProvider implements AIProvider {
  LocalLLMProvider(this._datasource);

  final LocalLLMDatasource _datasource;

  @override
  String get id => 'local';

  @override
  String get name => 'Local Offline AI';

  @override
  bool get isConfigured => _datasource.isConfigured;

  @override
  Future<String> sendMessage(String message) {
    return _datasource.sendMessage(message);
  }

  @override
  void resetConversation() {
    _datasource.resetConversation();
  }
}
