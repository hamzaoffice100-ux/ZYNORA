import '../../domain/services/ai_provider.dart';
import 'claude_datasource.dart';

class ClaudeProvider implements AIProvider {
  ClaudeProvider(this._datasource);

  final ClaudeDatasource _datasource;
  String _sharedContext = '';

  @override
  void setSharedContext(String context) {
    _sharedContext = context.trim();
  }

  @override
  String get id => 'claude';

  @override
  String get name => 'Anthropic Claude';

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
    // Claude datasource currently has no persistent session.
  }
}
