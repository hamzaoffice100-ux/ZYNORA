import '../entities/assistant_entities.dart';
import '../entities/task_entities.dart';
import '../../../search/web_search_service.dart';

class TaskExecutionResult {
  const TaskExecutionResult({
    required this.plan,
    required this.report,
    this.searchResult,
  });

  final TaskPlan plan;
  final String report;
  final SearchResult? searchResult;
}

class TaskExecutor {
  TaskExecutor({required WebSearchService searchService})
      : _searchService = searchService;

  final WebSearchService _searchService;

  Future<TaskExecutionResult> execute(
    TaskPlan plan, {
    void Function(TaskPlan plan)? onProgress,
  }) async {
    if (plan.status != TaskStatus.pending ||
        plan.id.trim().isEmpty ||
        plan.originalCommand.trim().isEmpty ||
        plan.steps.length != 2 ||
        plan.steps.any((step) =>
            step.status != TaskStatus.pending ||
            step.id.trim().isEmpty ||
            step.title.trim().isEmpty ||
            step.toolId.trim().isEmpty) ||
        plan.steps.map((step) => step.id).toSet().length !=
            plan.steps.length) {
      throw StateError('Task plan is invalid or has already started.');
    }

    if (plan.steps[0].toolId != 'wikipedia_search' ||
        plan.steps[1].toolId != 'compose_report') {
      throw StateError('Task plan does not match the approved workflow.');
    }

    final searchArguments = plan.steps[0].arguments;
    final reportArguments = plan.steps[1].arguments;

    if (searchArguments.length != 1 ||
        reportArguments.length != 1 ||
        !searchArguments.containsKey('query') ||
        !reportArguments.containsKey('query')) {
      throw StateError('Task plan contains unsupported arguments.');
    }

    final query = searchArguments['query']?.trim() ?? '';
    final reportQuery = reportArguments['query']?.trim() ?? '';
    if (query.isEmpty || query.length > 200 || query != reportQuery) {
      throw StateError('Task plan contains an invalid research query.');
    }

    var updatedSteps = List<TaskStep>.from(plan.steps);
    SearchResult? searchResult;
    String report = '';
    if (plan.steps.any((step) => step.requiresApproval)) {
      final cancelledSteps = plan.steps
          .map((step) => step.copyWith(
                status: TaskStatus.cancelled,
                error: 'User approval is required.',
              ))
          .toList();
      final cancelledPlan = plan.copyWith(
        steps: cancelledSteps,
        status: TaskStatus.cancelled,
      );
      onProgress?.call(cancelledPlan);
      return TaskExecutionResult(
        plan: cancelledPlan,
        report: 'This task needs your approval before continuing.',
        searchResult: null,
      );
    }


    for (var index = 0; index < updatedSteps.length; index++) {
      final step = updatedSteps[index];

      updatedSteps[index] = step.copyWith(status: TaskStatus.running);
      onProgress?.call(plan.copyWith(
        steps: updatedSteps,
        status: TaskStatus.running,
      ));

      try {
        switch (step.toolId) {
          case 'wikipedia_search':
            final searchQuery = step.arguments['query']?.trim() ?? '';
            if (searchQuery.isEmpty || searchQuery.length > 200) {
              throw ArgumentError('Research query is missing or too long.');
            }
            searchResult = await _searchService.search(searchQuery).timeout(
              const Duration(seconds: 60),
            );
            updatedSteps[index] = step.copyWith(
              status: TaskStatus.completed,
              result: searchResult.summary,
            );
            onProgress?.call(plan.copyWith(
              steps: updatedSteps,
              status: TaskStatus.running,
            ));
            break;

          case 'compose_report':
            if (searchResult == null) {
              throw StateError('Research must complete before report writing.');
            }
            report = _composeReport(searchResult);
            updatedSteps[index] = step.copyWith(
              status: TaskStatus.completed,
              result: report,
            );
            onProgress?.call(plan.copyWith(
              steps: updatedSteps,
              status: TaskStatus.running,
            ));
            break;

          default:
            throw UnsupportedError('Tool is not registered: ${step.toolId}');
        }
      } catch (error) {
        updatedSteps[index] = step.copyWith(
          status: TaskStatus.failed,
          error: error.toString(),
        );

        for (var remaining = index + 1;
            remaining < updatedSteps.length;
            remaining++) {
          updatedSteps[remaining] = updatedSteps[remaining].copyWith(
            status: TaskStatus.cancelled,
            error: 'Not run because an earlier step failed.',
          );
        }

        final failedPlan = plan.copyWith(
          steps: updatedSteps,
          status: TaskStatus.failed,
        );

        onProgress?.call(failedPlan);
        return TaskExecutionResult(
          plan: failedPlan,
          report: 'Task failed: $error',
          searchResult: searchResult,
        );
      }
    }

    final completedPlan = plan.copyWith(
      steps: updatedSteps,
      status: TaskStatus.completed,
    );

    onProgress?.call(completedPlan);
    return TaskExecutionResult(
      plan: completedPlan,
      report: report,
      searchResult: searchResult,
    );
  }

  String _composeReport(SearchResult result) {
    final buffer = StringBuffer()
      ..writeln('Research Report: ${result.query}')
      ..writeln()
      ..writeln('Summary')
      ..writeln(result.summary)
      ..writeln()
      ..writeln('Sources');

    if (result.sources.isEmpty) {
      buffer.writeln(result.sourceUrl ?? 'No source URL available.');
    } else {
      for (final source in result.sources) {
        buffer.writeln('- ${source.title}: ${source.url}');
      }
    }

    return buffer.toString().trim();
  }
}
