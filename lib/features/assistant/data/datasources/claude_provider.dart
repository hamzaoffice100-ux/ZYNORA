import '../../domain/services/ai_provider.dart';
import 'claude_datasource.dart';

class ClaudeProvider implements AIProvider {
  ClaudeProvider(this._datasource);

  final ClaudeDatasource _datasource;

  @override
  String get id => 'claude';

  @override
  String get name => 'Anthropic Claude';

  @override
  bool get isConfigured => _datasource.isConfigured;

  @override
  Future<String> sendMessage(String message) {
    return _datasource.sendMessage(message);
  }

  @override
  void resetConversation() {
    // Claude datasource currently has no persistent session.
  }
}
