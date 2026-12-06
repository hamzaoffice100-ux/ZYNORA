import 'dart:convert';

import 'package:http/http.dart' as http;

import '../assistant/domain/entities/assistant_entities.dart';
import '../assistant/domain/repositories/assistant_repository.dart';

class WebSearchService {
  WebSearchService({required AssistantRepository repository})
      : _repository = repository;

  final AssistantRepository _repository;
  final http.Client _client = http.Client();

  Future<SearchResult> search(String query) async {
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty) {
      throw ArgumentError('Please enter a research topic.');
    }

    final articles = await _fetchWikipediaArticles(cleanQuery);

    if (articles.isEmpty) {
      throw Exception(
        'No matching Wikipedia articles found. Check your internet connection or try another topic.',
      );
    }

    final context = articles.map((article) {
      return 'Title: ${article['title']}\n'
          'URL: ${article['url']}\n'
          'Information: ${article['extract']}';
    }).join('\n\n');

    var summary = articles.first['extract']!;

    try {
      final aiSummary = await _repository.synthesizeAnswer(
        cleanQuery,
        'Use only the following retrieved Wikipedia information for factual '
        'claims. If information is insufficient, clearly say so. '
        'Do not invent sources or facts.\n\n$context',
      );

      if (aiSummary.trim().isNotEmpty) {
        summary = aiSummary;
      }
    } catch (_) {
      // Keep the original Wikipedia extract if AI synthesis is unavailable.
    }

    return SearchResult(
      query: cleanQuery,
      summary: summary,
      sourceUrl: articles.first['url'] as String,
      sources: articles.map((article) {
        return SearchSource(
          title: article['title']!,
          url: article['url']!,
        );
      }).toList(),
    );
  }

  Future<List<Map<String, String>>> _fetchWikipediaArticles(
    String query,
  ) async {
    try {
      final uri = Uri.https(
        'en.wikipedia.org',
        '/w/api.php',
        {
          'action': 'query',
          'generator': 'search',
          'gsrsearch': query,
          'gsrlimit': '3',
          'prop': 'extracts',
          'exintro': '1',
          'explaintext': '1',
          'format': 'json',
        },
      );

      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent': 'ZYNORA/1.0 (research assistant)',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Wikipedia returned HTTP ${response.statusCode}.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final pages = data['query']?['pages'];

      if (pages is! Map<String, dynamic>) return [];

      final articles = <Map<String, String>>[];

      for (final value in pages.values) {
        if (value is! Map<String, dynamic>) continue;

        final title = value['title']?.toString() ?? '';
        final extract = value['extract']?.toString() ?? '';
        final pageId = value['pageid']?.toString() ?? '';

        if (title.isEmpty || extract.isEmpty || pageId.isEmpty) continue;

        articles.add({
          'title': title,
          'extract': extract,
          'url': 'https://en.wikipedia.org/?curid=$pageId',
        });
      }

      return articles;
    } catch (error) {
      if (error is Exception) rethrow;
      throw Exception('Could not read Wikipedia results: $error');
    }
  }

  void dispose() => _client.close();
}
