import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../assistant/domain/entities/assistant_entities.dart';
import '../../../assistant/domain/entities/task_entities.dart';
import '../../../assistant/domain/services/task_planner.dart';
import '../../../assistant/domain/services/task_executor.dart';

class ResearcherScreen extends StatefulWidget {
  const ResearcherScreen({super.key});

  @override
  State<ResearcherScreen> createState() => _ResearcherScreenState();
}

class _ResearcherScreenState extends State<ResearcherScreen> {
  final TextEditingController _controller = TextEditingController();
  final TaskPlanner _planner = TaskPlanner();

  String _result = '';
  String _error = '';
  List<SearchSource> _sources = [];
  TaskPlan? _taskPlan;
  bool _loading = false;

  Future<void> _research() async {
    final query = _controller.text.trim();

    if (query.isEmpty || _loading) return;

    if (query.length > 200) {
      setState(() => _error = 'Research topic must be 200 characters or less.');
      return;
    }

    FocusScope.of(context).unfocus();

    final plan = _planner.plan('Research about $query');

    if (plan == null) {
      setState(() => _error = 'Could not create a research task for this topic.');
      return;
    }

    setState(() {
      _loading = true;
      _error = '';
      _result = '';
      _sources = [];
      _taskPlan = plan;
    });

    try {
      final executor = TaskExecutor(
        searchService: Injector.webSearchService,
      );

      final execution = await executor.execute(
        plan,
        onProgress: (progressPlan) {
          if (!mounted) return;
          setState(() => _taskPlan = progressPlan);
        },
      );

      if (!mounted) return;

      setState(() {
        _taskPlan = execution.plan;
        _result = execution.report;
        _sources = execution.searchResult?.sources ?? [];
        if (execution.plan.status == TaskStatus.failed) {
          _error = execution.report;
        }
      });
    } catch (e) {
      if (!mounted) return;

      final currentPlan = _taskPlan ?? plan;
      var failureRecorded = false;
      final failedSteps = currentPlan.steps.map((step) {
        if (step.status == TaskStatus.running ||
            (!failureRecorded && step.status == TaskStatus.pending)) {
          failureRecorded = true;
          return step.copyWith(
            status: TaskStatus.failed,
            error: e.toString(),
          );
        }
        if (step.status == TaskStatus.pending) {
          return step.copyWith(
            status: TaskStatus.cancelled,
            error: 'Not run because an earlier step failed.',
          );
        }
        return step;
      }).toList();

      setState(() {
        _taskPlan = currentPlan.copyWith(
          steps: failedSteps,
          status: TaskStatus.failed,
        );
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
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty) {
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

  String _statusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return 'PENDING';
      case TaskStatus.running:
        return 'RUNNING';
      case TaskStatus.completed:
        return 'COMPLETED';
      case TaskStatus.failed:
        return 'FAILED';
      case TaskStatus.cancelled:
        return 'CANCELLED';
    }
  }

  IconData _statusIcon(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return Icons.hourglass_empty_rounded;
      case TaskStatus.running:
        return Icons.sync_rounded;
      case TaskStatus.completed:
        return Icons.check_circle_rounded;
      case TaskStatus.failed:
        return Icons.error_rounded;
      case TaskStatus.cancelled:
        return Icons.block_rounded;
    }
  }

  Color _statusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return JarvisColors.textSecondary;
      case TaskStatus.running:
        return JarvisColors.neonCyan;
      case TaskStatus.completed:
        return JarvisColors.success;
      case TaskStatus.failed:
      case TaskStatus.cancelled:
        return JarvisColors.danger;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = _taskPlan;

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
              'Enter a topic. ZYNORA will execute a research workflow and prepare a report.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JarvisColors.textSecondary),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              maxLength: 200,
              enabled: !_loading,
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
            if (plan != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: JarvisColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: JarvisColors.neonCyan.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AUTONOMOUS TASK PROGRESS',
                      style: TextStyle(
                        color: JarvisColors.neonCyan,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'TASK: ${_statusLabel(plan.status)}',
                      style: TextStyle(
                        color: _statusColor(plan.status),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...plan.steps.map(
                      (step) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          _statusIcon(step.status),
                          color: _statusColor(step.status),
                        ),
                        title: Text(
                          step.title,
                          style: const TextStyle(
                            color: JarvisColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          _statusLabel(step.status),
                          style: TextStyle(
                            color: _statusColor(step.status),
                          ),
                        ),
                      ),
                    ),
                    if (_loading) const LinearProgressIndicator(),
                  ],
                ),
              ),
            ],
            if (_loading) ...[
              const SizedBox(height: 18),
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
            if (_result.isNotEmpty &&
                plan?.status == TaskStatus.completed) ...[
              const SizedBox(height: 24),
              const Text(
                'RESEARCH REPORT',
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
