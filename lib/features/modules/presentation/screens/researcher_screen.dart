import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';

class ResearcherScreen extends StatefulWidget {
  const ResearcherScreen({super.key});

  @override
  State<ResearcherScreen> createState() => _ResearcherScreenState();
}

class _ResearcherScreenState extends State<ResearcherScreen> {
  final TextEditingController _controller = TextEditingController();
  String _result = '';
  String _error = '';
  List<SearchSource> _sources = [];
  bool _loading = false;

  Future<void> _research() async {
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
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openSource(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid source link.')),
      );
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this source.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this source.')),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ZYNORA RESEARCHER')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(
              Icons.travel_explore_rounded,
              color: JarvisColors.neonCyan,
              size: 58,
            ),
            const SizedBox(height: 12),
            const Text(
              'Research Workspace',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JarvisColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter a topic. ZYNORA will search available web information and prepare an AI summary.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JarvisColors.textSecondary),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(color: JarvisColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Enter your research topic...',
                filled: true,
                fillColor: JarvisColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onSubmitted: (_) => _research(),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _loading ? null : _research,
              icon: const Icon(Icons.search),
              label: Text(_loading ? 'Researching...' : 'Start Research'),
            ),
            if (_loading) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 10),
              const Text(
                'ZYNORA is working...',
                textAlign: TextAlign.center,
                style: TextStyle(color: JarvisColors.neonCyan),
              ),
            ],
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                _error,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ],
            if (_result.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                'RESEARCH RESULT',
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
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Injector.ttsService.speak(_result),
                icon: const Icon(Icons.volume_up),
                label: const Text('Read Result Aloud'),
              ),
              if (_sources.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'SOURCES',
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
                        Icons.open_in_new,
                        color: JarvisColors.neonCyan,
                      ),
                      title: Text(
                        source.title,
                        style: const TextStyle(
                          color: JarvisColors.textPrimary,
                        ),
                      ),
                      subtitle: const Text(
                        'Wikipedia article',
                        style: TextStyle(
                          color: JarvisColors.textSecondary,
                        ),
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
