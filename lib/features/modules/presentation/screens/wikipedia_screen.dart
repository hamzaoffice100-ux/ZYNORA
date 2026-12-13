import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../assistant/domain/entities/assistant_entities.dart';

class WikipediaScreen extends StatefulWidget {
  const WikipediaScreen({super.key});

  @override
  State<WikipediaScreen> createState() => _WikipediaScreenState();
}

class _WikipediaScreenState extends State<WikipediaScreen> {
  final TextEditingController _controller = TextEditingController();

  String _result = '';
  String _error = '';
  List<SearchSource> _sources = [];
  bool _loading = false;

  Future<void> _search() async {
    final query = _controller.text.trim();

    if (query.isEmpty || _loading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = '';
      _result = '';
      _sources = [];
    });

    try {
      final response = await Injector.webSearchService.search(query);

      if (!mounted) return;

      setState(() {
        _result = response.summary;
        _sources = response.sources;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openSource(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'en.wikipedia.org') {
      _showMessage('Invalid Wikipedia link.');
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showMessage('Could not open Wikipedia article.');
      }
    } catch (_) {
      if (mounted) _showMessage('Could not open Wikipedia article.');
    }
  }

  Future<void> _readAloud() async {
    try {
      await Injector.ttsService.speak(_result);
    } catch (_) {
      if (mounted) {
        _showMessage('Could not read the information aloud.');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ZYNORA WIKIPEDIA'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(
              Icons.public_rounded,
              color: JarvisColors.neonCyan,
              size: 62,
            ),
            const SizedBox(height: 12),
            const Text(
              'Knowledge Explorer',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JarvisColors.textPrimary,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Search Wikipedia articles and explore their information with ZYNORA.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JarvisColors.textSecondary),
            ),
            const SizedBox(height: 25),
            TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 3,
              style: const TextStyle(color: JarvisColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search any topic...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: JarvisColors.neonCyan,
                ),
                filled: true,
                fillColor: JarvisColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _loading ? null : _search,
              icon: const Icon(Icons.travel_explore),
              label: Text(_loading ? 'Searching...' : 'Search Wikipedia'),
            ),
            if (_loading) ...[
              const SizedBox(height: 25),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 12),
              const Text(
                'Finding Wikipedia information...',
                textAlign: TextAlign.center,
                style: TextStyle(color: JarvisColors.neonCyan),
              ),
            ],
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: JarvisColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent),
                ),
                child: Text(
                  _error,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
            if (_result.isNotEmpty) ...[
              const SizedBox(height: 25),
              const Text(
                'ARTICLE INFORMATION',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: JarvisColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: JarvisColors.neonCyan.withValues(alpha: 0.3),
                  ),
                ),
                child: SelectableText(
                  _result,
                  style: const TextStyle(
                    color: JarvisColors.textPrimary,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _readAloud,
                icon: const Icon(Icons.volume_up),
                label: const Text('Read Information Aloud'),
              ),
              if (_sources.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'WIKIPEDIA SOURCES',
                  style: TextStyle(
                    color: JarvisColors.neonCyan,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                ..._sources.map(
                  (source) => Card(
                    color: JarvisColors.card,
                    child: ListTile(
                      leading: const Icon(
                        Icons.menu_book_rounded,
                        color: JarvisColors.neonCyan,
                      ),
                      title: Text(
                        source.title,
                        style: const TextStyle(
                          color: JarvisColors.textPrimary,
                        ),
                      ),
                      subtitle: const Text(
                        'Open original Wikipedia article',
                        style: TextStyle(
                          color: JarvisColors.textSecondary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.open_in_new,
                        color: JarvisColors.neonCyan,
                      ),
                      onTap: () => _openSource(source.url),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
