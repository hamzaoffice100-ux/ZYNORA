import '../../domain/services/ai_provider.dart';
import 'gemini_datasource.dart';

class GeminiProvider implements AIProvider {
  GeminiProvider(this._datasource);

  final GeminiDatasource _datasource;
  @override
  void setSharedContext(String context) {
    _datasource.setSharedContext(context);
  }

  @override
  String get id => 'gemini';

  @override
  String get name => 'Google Gemini';

  @override
  bool get isConfigured => _datasource.isConfigured;

  @override
  Future<String> sendMessage(String message) {
    return _datasource.sendMessage(message);
  }

  @override
  void resetConversation() {
    _datasource.resetSession();
  }
}
