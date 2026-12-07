import '../../domain/services/ai_provider.dart';
import 'deepseek_datasource.dart';

class DeepSeekProvider implements AIProvider {
  DeepSeekProvider(this._datasource);

  final DeepSeekDatasource _datasource;
  String _sharedContext = '';

  @override
  void setSharedContext(String context) {
    _sharedContext = context.trim();
  }

  @override
  String get id => 'deepseek';

  @override
  String get name => 'DeepSeek';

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
    // DeepSeek datasource currently has no persistent session.
  }
}
