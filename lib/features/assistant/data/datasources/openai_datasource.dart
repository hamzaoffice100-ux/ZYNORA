import 'dart:convert';

import 'package:http/http.dart' as http;

/// OpenAI API datasource for ZYNORA.
class OpenAIDatasource {
  OpenAIDatasource({
    required String apiKey,
    this.model = 'gpt-4o-mini',
    http.Client? client,
  })  : _apiKey = apiKey.trim(),
        _client = client ?? http.Client();

  static const String endpoint =
      'https://api.openai.com/v1/chat/completions';

  String _apiKey;
  final String model;
  final http.Client _client;

  bool get isConfigured => _apiKey.isNotEmpty;

  void updateApiKey(String key) {
    _apiKey = key.trim();
  }

  Future<String> sendMessage(String message) async {
    if (!isConfigured) {
      throw StateError('OpenAI API key is not configured.');
    }

    final response = await _client.post(
      Uri.parse(endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': model,
        'messages': [
          {'role': 'user', 'content': message},
        ],
      }),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'OpenAI request failed (${response.statusCode}).',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;

    if (choices == null || choices.isEmpty) {
      throw Exception('OpenAI returned an empty response.');
    }

    final firstChoice = choices.first as Map<String, dynamic>;
    final messageData = firstChoice['message'] as Map<String, dynamic>?;
    final content = messageData?['content'] as String?;

    if (content == null || content.trim().isEmpty) {
      throw Exception('OpenAI returned no message text.');
    }

    return content.trim();
  }

  void dispose() {
    _client.close();
  }
}
