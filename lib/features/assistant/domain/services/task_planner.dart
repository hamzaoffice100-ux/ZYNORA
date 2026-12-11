import '../entities/task_entities.dart';

/// Creates bounded plans for supported ZYNORA tasks.
/// This first version plans tasks only; it never executes tools.
class TaskPlanner {
  static const int maxSteps = 5;
  int _taskCounter = 0;

  static final List<RegExp> _researchPatterns = [
    RegExp(
      r'^(?:(?:zynora|jarvis)[,\s]*)?(?:please\s+)?research(?:\s+(?:on|about|into))?\s+(.+)$',
      caseSensitive: false,
    ),
    RegExp(
      r'^(?:(?:zynora|jarvis)[,\s]*)?(?:please\s+)?(?:prepare|write|make|create)\s+(?:a\s+)?report\s+(?:on|about|for)\s+(.+)$',
      caseSensitive: false,
    ),
    RegExp(
      r'^(?:(?:zynora|jarvis)[,\s]*)?(?:please\s+)?report\s+(?:on|about)\s+(.+)$',
      caseSensitive: false,
    ),
  ];

  TaskPlan? plan(String command) {
    final cleanCommand = command.trim();
    if (cleanCommand.isEmpty) return null;

    final topic = _extractTopic(cleanCommand);
    if (topic.isEmpty || topic.length > 200) return null;

    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final taskId = '${timestamp}_${_taskCounter++}';

    final steps = <TaskStep>[
      TaskStep(
        id: '${taskId}_1',
        title: 'Search Wikipedia for the requested topic',
        toolId: 'wikipedia_search',
        arguments: {'query': topic},
      ),
      TaskStep(
        id: '${taskId}_2',
        title: 'Compose a report from retrieved information',
        toolId: 'compose_report',
        arguments: {'query': topic},
      ),
    ];

    if (steps.length > maxSteps) return null;

    return TaskPlan(
      id: taskId,
      originalCommand: cleanCommand,
      steps: steps,
    );
  }

  String _extractTopic(String command) {
    for (final pattern in _researchPatterns) {
      final match = pattern.firstMatch(command.trim());
      if (match != null) {
        return match.group(1)!
            .replaceAll(RegExp(r'[.!?؟]+$'), '')
            .trim();
      }
    }

    return '';
  }
}
