import '../../domain/services/ai_provider.dart';
import 'deepseek_datasource.dart';

class DeepSeekProvider implements AIProvider {
  DeepSeekProvider(this._datasource);

  final DeepSeekDatasource _datasource;

  @override
  String get id => 'deepseek';

  @override
  String get name => 'DeepSeek';

  @override
  bool get isConfigured => _datasource.isConfigured;

  @override
  Future<String> sendMessage(String message) {
    return _datasource.sendMessage(message);
  }

  @override
  void resetConversation() {
    // DeepSeek datasource currently has no persistent session.
  }
}
