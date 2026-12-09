import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injector.dart';
import '../../data/services/module_diagnostic_service.dart';

class SelfEvolutionScreen extends StatefulWidget {
  const SelfEvolutionScreen({super.key});

  @override
  State<SelfEvolutionScreen> createState() => _SelfEvolutionScreenState();
}

class _SelfEvolutionScreenState extends State<SelfEvolutionScreen> {
  final TextEditingController _learningController = TextEditingController();
  List<Map<String, dynamic>> _approvedMemories = [];
  bool _learningBusy = false;

  @override
  void initState() {
    super.initState();
    _refreshApprovedKnowledge();
  }

  @override
  void dispose() {
    _learningController.dispose();
    super.dispose();
  }

  Future<void> _refreshApprovedKnowledge() async {
    try {
      final memories = await Injector.memoryDatasource.getMemories();
      if (!mounted) return;
      setState(() => _approvedMemories = memories);
    } catch (_) {
      if (!mounted) return;
      setState(() => _activity = 'Could not load approved knowledge.');
    }
  }

  Future<void> _syncLearningContext() async {
    final memories = await Injector.memoryDatasource.getMemories();
    final context = memories
        .map((memory) => memory['content'])
        .whereType<String>()
        .where((content) => content.trim().isNotEmpty)
        .join('\n');
    Injector.aiRouter.setSharedContext(context);
    if (!mounted) return;
    setState(() => _approvedMemories = memories);
  }

  Future<void> _saveApprovedKnowledge() async {
    final content = _learningController.text.trim();
    if (content.isEmpty || _learningBusy) return;

    setState(() => _learningBusy = true);
    try {
      await Injector.memoryDatasource.saveMemory(content);
      await _syncLearningContext();
      if (!mounted) return;
      _learningController.clear();
      setState(() {
        _activity = 'Learning Agent saved approved knowledge.';
        _agents[2].status = 'Knowledge saved';
        _agents[2].lastTask = 'Saved an approved knowledge entry';
        _agents[2].running = false;
        _completedTasks++;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Approved knowledge saved.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save knowledge.')),
      );
    } finally {
      if (mounted) setState(() => _learningBusy = false);
    }
  }

  Future<void> _deleteApprovedKnowledge(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete saved knowledge?'),
        content: const Text('This entry will be removed from approved memory.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await Injector.memoryDatasource.deleteMemory(id);
      await _syncLearningContext();
      if (!mounted) return;
      setState(() => _activity = 'Learning Agent removed an approved memory.');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete knowledge.')),
      );
    }
  }

  Widget _learningKnowledgePanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: JarvisColors.neonCyan.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'APPROVED KNOWLEDGE',
            style: TextStyle(
              color: JarvisColors.neonCyan,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_approvedMemories.length} saved entries • Only saves when you approve',
            style: const TextStyle(
              color: JarvisColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _learningController,
            minLines: 2,
            maxLines: 5,
            maxLength: 1000,
            style: const TextStyle(color: JarvisColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Enter knowledge you want ZYNORA to remember...',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _learningBusy ? null : _saveApprovedKnowledge,
              icon: _learningBusy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: const Text('SAVE APPROVED KNOWLEDGE'),
            ),
          ),
          const SizedBox(height: 12),
          if (_approvedMemories.isEmpty)
            const Text(
              'No approved knowledge saved yet.',
              style: TextStyle(color: JarvisColors.textSecondary),
            )
          else
            ..._approvedMemories.map((memory) {
              final id = memory['id'] as String? ?? '';
              final content = memory['content'] as String? ?? '';
              return Card(
                color: JarvisColors.background,
                child: ListTile(
                  dense: true,
                  title: Text(
                    content,
                    style: const TextStyle(
                      color: JarvisColors.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete saved knowledge',
                    onPressed: id.isEmpty
                        ? null
                        : () => _deleteApprovedKnowledge(id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.amberAccent,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
  final List<_Agent> _agents = [
    _Agent('System Guardian', 'Monitors app health and diagnostic tasks',
        Icons.health_and_safety_rounded),
    _Agent('Self Repair', 'Finds issues and prepares repair plans',
        Icons.build_circle_rounded),
    _Agent('Learning Agent', 'Organizes approved knowledge and feedback',
        Icons.psychology_rounded),
    _Agent('Evolution Planner', 'Creates improvement plans and tasks',
        Icons.auto_awesome_rounded),
    _Agent('Agent Coordinator', 'Coordinates agent tasks and activity',
        Icons.hub_rounded),
  ];

  String _activity = 'All agents are ready.';
  String _diagnostic = 'No diagnostic session has been run.';
  List<ModuleDiagnosticResult> _diagnosticResults = [];
  String _repairPlan = 'No repair plan is awaiting approval.';
  int _completedTasks = 0;

  void _runAgent(int index) {
    if (index == 2) {
      _runLearningAgent();
      return;
    }

    setState(() {
      final agent = _agents[index];
      agent.running = true;
      agent.status = 'Working';
      agent.lastTask = _taskFor(index);
      _activity = '${agent.name} started: ${agent.lastTask}';
      _completedTasks++;
    });
  }

  Future<void> _runLearningAgent() async {
    setState(() {
      _agents[2].running = true;
      _agents[2].status = 'Synchronizing';
      _activity = 'Learning Agent is loading approved knowledge.';
    });

    try {
      await _syncLearningContext();
      if (!mounted) return;
      setState(() {
        _agents[2].running = false;
        _agents[2].status = 'Memory synchronized';
        _agents[2].lastTask =
            'Loaded ${_approvedMemories.length} approved knowledge entries';
        _activity = 'Learning Agent synchronized approved memory with AI providers.';
        _completedTasks++;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _agents[2].running = false;
        _agents[2].status = 'Sync failed';
        _activity = 'Learning Agent could not synchronize memory.';
      });
    }
  }

  String _taskFor(int index) {
    switch (index) {
      case 0:
        _diagnostic =
            'Local dashboard check completed. App permissions, logs and runtime health require device-level integration.';
        return 'Prepared local system health checklist';
      case 1:
        _repairPlan =
            'Suggested action: review the reported issue, inspect affected files and approve a specific patch before applying it.';
        return 'Prepared a repair proposal for review';
      case 2:
        return 'Organized an approved learning session';
      case 3:
        return 'Prepared a software improvement roadmap';
      default:
        return 'Coordinated the available agent tasks';
    }
  }

  void _pauseAgent(int index) {
    setState(() {
      _agents[index].running = false;
      _agents[index].status = 'Paused';
      _activity = '${_agents[index].name} paused.';
    });
  }

  void _runDiagnostics() {
    final results = ModuleDiagnosticService.runAudit();
    final dedicatedCount =
        results.where((item) => item.screenType == 'Dedicated Screen').length;
    final genericCount = results.length - dedicatedCount;

    setState(() {
      _diagnosticResults = results;
      _diagnostic =
          'Audit complete: ${results.length} modules. '
          '$dedicatedCount dedicated screens and $genericCount generic screens. '
          'This is a registry check, not a runtime health test.';

      _agents[0].running = false;
      _agents[0].status = 'Audit complete';
      _agents[0].lastTask =
          'Audited ${results.length} modules: $dedicatedCount dedicated, $genericCount generic';
      _activity = 'System Guardian completed the module registry audit.';
      _completedTasks++;
    });
  }

  void _approveRepairPlan() {
    setState(() {
      _repairPlan =
          'Plan approved for the next development step. No files or system settings were changed.';
      _activity = 'Repair plan approved. Implementation still requires a reviewed patch.';
    });
  }

  void _pauseAll() {
    setState(() {
      for (final agent in _agents) {
        agent.running = false;
        agent.status = 'Paused';
      }
      _activity = 'All agents paused.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _agents.where((agent) => agent.running).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SELF REPAIR & EVOLUTION'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Pause all agents',
            onPressed: _pauseAll,
            icon: const Icon(Icons.pause_circle_outline_rounded),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.4,
            colors: [
              JarvisColors.neonBlue.withValues(alpha: 0.16),
              JarvisColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _header(activeCount),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: _metric('AGENTS', '${_agents.length}', Icons.hub_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: _metric('ACTIVE', '$activeCount', Icons.bolt_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: _metric('TASKS', '$_completedTasks', Icons.task_alt_rounded)),
                ],
              ),
              const SizedBox(height: 22),
              _sectionTitle('AUTONOMOUS AGENTS'),
              const SizedBox(height: 8),
              _infoPanel(
                Icons.science_outlined,
                'SIMULATION MODE',
                'Agent controls currently update local dashboard states and prepare task proposals. Real background agents are not integrated yet.',
              ),
              const SizedBox(height: 10),
              ...List.generate(_agents.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _agentCard(index),
                );
              }),
              const SizedBox(height: 12),
              _sectionTitle('LEARNING AGENT MEMORY'),
              const SizedBox(height: 10),
              _learningKnowledgePanel(),
              const SizedBox(height: 22),
              _sectionTitle('SYSTEM DIAGNOSTICS'),
              const SizedBox(height: 10),
              _infoPanel(
                Icons.monitor_heart_rounded,
                'Diagnostic report',
                _diagnostic,
              ),
              if (_diagnosticResults.isNotEmpty) ...[
                const SizedBox(height: 10),
                _diagnosticResultsPanel(),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _runDiagnostics,
                  icon: const Icon(Icons.manage_search_rounded),
                  label: const Text('RUN LOCAL CHECKS'),
                ),
              ),
              const SizedBox(height: 22),
              _sectionTitle('REPAIR APPROVAL CENTER'),
              const SizedBox(height: 10),
              _infoPanel(Icons.build_circle_rounded, 'Repair proposal', _repairPlan),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _approveRepairPlan,
                icon: const Icon(Icons.verified_outlined),
                label: const Text('APPROVE PROPOSAL FOR DEVELOPMENT'),
              ),
              const SizedBox(height: 22),
              _sectionTitle('LIVE ACTIVITY'),
              const SizedBox(height: 10),
              _infoPanel(Icons.bolt_rounded, 'Agent activity', _activity),
              const SizedBox(height: 24),
              const Text(
                'SAFETY: Agents currently manage in-app tasks and proposals. '
                'They do not modify source code, device settings or install updates automatically.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: JarvisColors.textSecondary,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(int activeCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: JarvisColors.neonCyan.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.auto_awesome, size: 48, color: JarvisColors.neonCyan),
          const SizedBox(height: 12),
          const Text(
            'ZYNORA EVOLUTION CORE',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JarvisColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$activeCount agents currently active',
            style: const TextStyle(color: JarvisColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: JarvisColors.neonBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: JarvisColors.neonCyan, size: 21),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(
              color: JarvisColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: JarvisColors.textSecondary,
              fontSize: 9,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: JarvisColors.neonCyan,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 2,
      ),
    );
  }

  Widget _agentCard(int index) {
    final agent = _agents[index];
    final color = agent.running
        ? JarvisColors.success
        : JarvisColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: JarvisColors.neonCyan.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(agent.icon, color: JarvisColors.neonCyan, size: 29),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      agent.name,
                      style: const TextStyle(
                        color: JarvisColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      agent.description,
                      style: const TextStyle(
                        color: JarvisColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                agent.status.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (agent.lastTask.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Last task: ${agent.lastTask}',
                style: const TextStyle(
                  color: JarvisColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: agent.running ? null : () => _runAgent(index),
                  child: const Text('START TASK'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: agent.running ? () => _pauseAgent(index) : null,
                  child: const Text('PAUSE'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _diagnosticResultsPanel() {
    final dedicatedCount = _diagnosticResults
        .where((item) => item.screenType == 'Dedicated Screen')
        .length;

    return Container(
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: JarvisColors.neonBlue.withValues(alpha: 0.3),
        ),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        iconColor: JarvisColors.neonCyan,
        collapsedIconColor: JarvisColors.neonCyan,
        title: const Text(
          'MODULE REGISTRY DETAILS',
          style: TextStyle(
            color: JarvisColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          '$dedicatedCount dedicated • '
          '${_diagnosticResults.length - dedicatedCount} generic',
          style: const TextStyle(
            color: JarvisColors.textSecondary,
            fontSize: 11,
          ),
        ),
        children: _diagnosticResults.map((item) {
          final dedicated = item.screenType == 'Dedicated Screen';

          return ListTile(
            dense: true,
            leading: Icon(
              dedicated
                  ? Icons.check_circle_outline_rounded
                  : Icons.dashboard_outlined,
              color: dedicated ? JarvisColors.neonCyan : Colors.amberAccent,
            ),
            title: Text(
              item.moduleName,
              style: const TextStyle(
                color: JarvisColors.textPrimary,
                fontSize: 12,
              ),
            ),
            subtitle: Text(
              item.status,
              style: const TextStyle(
                color: JarvisColors.textSecondary,
                fontSize: 10,
              ),
            ),
            trailing: Text(
              dedicated ? 'DEDICATED' : 'GENERIC',
              style: TextStyle(
                color: dedicated ? JarvisColors.neonCyan : Colors.amberAccent,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _infoPanel(IconData icon, String title, String content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: JarvisColors.neonBlue.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: JarvisColors.neonCyan),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: JarvisColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: const TextStyle(
                    color: JarvisColors.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Agent {
  final String name;
  final String description;
  final IconData icon;
  bool running = false;
  String status = 'Ready';
  String lastTask = '';

  _Agent(this.name, this.description, this.icon);
}
