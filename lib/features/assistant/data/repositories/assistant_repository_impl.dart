import '../../domain/repositories/assistant_repository.dart';
import '../datasources/gemini_datasource.dart';
import '../../domain/services/ai_router.dart';

/// Production implementation using the active AI provider for chat.
class AssistantRepositoryImpl implements AssistantRepository {
  AssistantRepositoryImpl(this._router, this._datasource);

  final AIRouter _router;
  final GeminiDatasource _datasource;

  @override
  Future<String> sendMessage(String message) =>
      _router.sendMessage(message);

  @override
  Future<String> synthesizeAnswer(String query, String searchContext) {
    final prompt =
        'User query: "$query"\n\n'
        'Search context:\n$searchContext\n\n'
        'Answer the user query using this context in 2-4 concise spoken sentences (no markdown). '
        'If the context is insufficient, answer from your own knowledge and note the limitation.';
    final active = _router.activeProvider;
    if (active != null && active.isConfigured && active.id != 'gemini') {
      return _router.sendMessage(prompt);
    }
    if (!_datasource.isConfigured && active != null && active.isConfigured) {
      return _router.sendMessage(prompt);
    }
    return _datasource.synthesize(prompt);
  }

  @override
  void resetConversation() => _router.resetConversation();
}