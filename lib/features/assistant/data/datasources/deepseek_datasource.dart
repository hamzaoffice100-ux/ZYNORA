import 'dart:convert';

import 'package:http/http.dart' as http;

/// DeepSeek API datasource for ZYNORA.
class DeepSeekDatasource {
  DeepSeekDatasource({
    required String apiKey,
    this.model = 'deepseek-chat',
    http.Client? client,
  })  : _apiKey = apiKey.trim(),
        _client = client ?? http.Client();

  static const String endpoint =
      'https://api.deepseek.com/chat/completions';

  String _apiKey;
  final String model;
  final http.Client _client;
  final List<Map<String, dynamic>> _history = [];

  bool get isConfigured => _apiKey.isNotEmpty;

  void updateApiKey(String key) {
    _apiKey = key.trim();
    _history.clear();
  }

  void resetSession() => _history.clear();

  Future<String> sendMessage(String message) async {
    if (!isConfigured) {
      throw StateError('DeepSeek API key is not configured.');
    }

    final response = await _client.post(
      Uri.parse(endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': model,
        'messages': [..._history, {'role': 'user', 'content': message}],
        'stream': false,
      }),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      final body = response.body.length > 200 ? response.body.substring(0, 200) : response.body;
      throw Exception('DeepSeek request failed (${response.statusCode}): $body');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;

    if (choices == null || choices.isEmpty) {
      throw Exception('DeepSeek returned an empty response.');
    }

    final firstChoice = choices.first as Map<String, dynamic>;
    final messageData = firstChoice['message'] as Map<String, dynamic>?;
    final content = messageData?['content'] as String?;

    if (content == null || content.trim().isEmpty) {
      throw Exception('DeepSeek returned no message text.');
    }

    _history.add({'role': 'user', 'content': message});
    _history.add({'role': 'assistant', 'content': content.trim()});
    if (_history.length > 20) _history.removeRange(0, _history.length - 20);
    return content.trim();
  }

  void dispose() {
    _client.close();
  }
}
