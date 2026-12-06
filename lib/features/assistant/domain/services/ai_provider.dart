/// Common contract for all ZYNORA AI providers.
abstract class AIProvider {
  /// Unique provider identifier, for example: gemini, openai or local.
  String get id;

  /// Display name shown in the provider selector.
  String get name;

  /// Whether this provider is configured and ready.
  bool get isConfigured;

  /// Supplies user-approved shared memory context.
  void setSharedContext(String context) {}

  /// Sends a message and returns the AI response.
  Future<String> sendMessage(String message);

  /// Clears the provider's conversation session.
  void resetConversation();
}
