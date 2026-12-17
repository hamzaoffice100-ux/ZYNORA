import 'dart:convert';

import 'package:http/http.dart' as http;

/// Anthropic Claude API datasource for ZYNORA.
class ClaudeDatasource {
  ClaudeDatasource({
    required String apiKey,
    this.model = 'claude-3-5-haiku-latest',
    http.Client? client,
  })  : _apiKey = apiKey.trim(),
        _client = client ?? http.Client();

  static const String endpoint =
      'https://api.anthropic.com/v1/messages';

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
      throw StateError('Claude API key is not configured.');
    }

    final response = await _client.post(
      Uri.parse(endpoint),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': _apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': model,
        'max_tokens': 1024,
        'messages': [..._history, {'role': 'user', 'content': message}],
      }),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      final body = response.body.length > 200 ? response.body.substring(0, 200) : response.body;
      throw Exception('Claude request failed (${response.statusCode}): $body');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>?;

    if (content == null || content.isEmpty) {
      throw Exception('Claude returned an empty response.');
    }

    final textBlocks = content
        .whereType<Map<String, dynamic>>()
        .where((block) => block['type'] == 'text')
        .map((block) => block['text'] as String? ?? '')
        .where((text) => text.trim().isNotEmpty)
        .toList();

    if (textBlocks.isEmpty) {
      throw Exception('Claude returned no message text.');
    }

    final reply = textBlocks.join('\n').trim();
    _history.add({'role': 'user', 'content': message});
    _history.add({'role': 'assistant', 'content': reply});
    if (_history.length > 20) _history.removeRange(0, _history.length - 20);
    return reply;
  }

  void dispose() {
    _client.close();
  }
}
