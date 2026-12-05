import 'package:flutter/material.dart';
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
  bool _loading = false;

  Future<void> _research() async {
    final query = _controller.text.trim();

    if (query.isEmpty || _loading) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = '';
      _result = '';
    });

    try {
      final response = await Injector.webSearchService.search(query);

      if (!mounted) return;
      setState(() {
        _result = response.summary;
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
            ],
          ],
        ),
      ),
    );
  }
}
