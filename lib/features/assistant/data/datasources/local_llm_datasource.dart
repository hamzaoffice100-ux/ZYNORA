/// Local offline language model datasource for ZYNORA.
class LocalLLMDatasource {
  LocalLLMDatasource({
    this.modelPath = '',
  });

  String modelPath;

  bool _isInitialized = false;

  bool get isConfigured =>
      _isInitialized && modelPath.trim().isNotEmpty;

  bool get isInitialized => _isInitialized;

  /// Sets the local model path.
  void setModelPath(String path) {
    modelPath = path.trim();
    _isInitialized = false;
  }

  /// Marks the model as initialized by a native inference engine.
  ///
  /// Actual model loading will be implemented through Android native
  /// inference integration in a later step.
  void markInitialized() {
    if (modelPath.trim().isEmpty) {
      throw StateError('Local LLM model path is not configured.');
    }

    _isInitialized = true;
  }

  /// Sends a prompt to the local inference engine.
  ///
  /// Native inference is not connected yet.
  Future<String> sendMessage(String message) async {
    if (!isConfigured) {
      throw StateError('Local LLM is not initialized.');
    }

    throw UnsupportedError(
      'Local inference engine has not been connected yet.',
    );
  }

  void resetConversation() {
    // Conversation memory integration will be added later.
  }
}
