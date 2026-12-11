import 'package:flutter_test/flutter_test.dart';
import 'package:sfc_jarvis/features/assistant/domain/entities/assistant_entities.dart';
import 'package:sfc_jarvis/features/assistant/domain/entities/task_entities.dart';
import 'package:sfc_jarvis/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:sfc_jarvis/features/assistant/domain/services/task_executor.dart';
import 'package:sfc_jarvis/features/search/web_search_service.dart';

class FakeRepository implements AssistantRepository {
  @override
  Future<String> sendMessage(String message) async => 'Reply';

  @override
  Future<String> synthesizeAnswer(String query, String context) async =>
      'Summary';

  @override
  void resetConversation() {}
}

class FakeSearchService extends WebSearchService {
  FakeSearchService() : super(repository: FakeRepository());

  int calls = 0;
  bool shouldFail = false;

  @override
  Future<SearchResult> search(String query) async {
    calls++;
    if (shouldFail) throw Exception('Search unavailable');

    return SearchResult(
      query: query,
      summary: 'Test research summary',
      sourceUrl: 'https://example.com',
      sources: const [
        SearchSource(title: 'Test source', url: 'https://example.com'),
      ],
    );
  }
}

TaskPlan createPlan({
  bool requiresApproval = false,
  String firstTool = 'wikipedia_search',
  String reportQuery = 'robotics',
}) {
  return TaskPlan(
    id: 'test-task',
    originalCommand: 'Research robotics',
    steps: [
      TaskStep(
        id: 'step-1',
        title: 'Search topic',
        toolId: firstTool,
        arguments: const {'query': 'robotics'},
        requiresApproval: requiresApproval,
      ),
      TaskStep(
        id: 'step-2',
        title: 'Compose report',
        toolId: 'compose_report',
        arguments: {'query': reportQuery},
      ),
    ],
  );
}

void main() {
  group('TaskExecutor', () {
    late FakeSearchService search;
    late TaskExecutor executor;

    setUp(() {
      search = FakeSearchService();
      executor = TaskExecutor(searchService: search);
    });

    tearDown(() {
      search.dispose();
    });

    test('completes research and creates a report', () async {
      final result = await executor.execute(createPlan());

      expect(result.plan.status, TaskStatus.completed);
      expect(result.plan.steps.every(
        (step) => step.status == TaskStatus.completed,
      ), isTrue);
      expect(result.report, contains('Test research summary'));
      expect(result.report, contains('Test source'));
      expect(search.calls, 1);
      expect(result.searchResult, isNotNull);
      expect(result.searchResult!.query, 'robotics');
      expect(result.searchResult!.sources, hasLength(1));
      expect(result.searchResult!.sources.first.title, 'Test source');
    });

    test('blocks execution when approval is required', () async {
      final result = await executor.execute(
        createPlan(requiresApproval: true),
      );

      expect(result.plan.status, TaskStatus.cancelled);
      expect(result.plan.steps.every(
        (step) => step.status == TaskStatus.cancelled,
      ), isTrue);
      expect(search.calls, 0);
    });

    test('marks the task failed when research fails', () async {
      search.shouldFail = true;

      final result = await executor.execute(createPlan());

      expect(result.plan.status, TaskStatus.failed);
      expect(result.plan.steps.first.status, TaskStatus.failed);
      expect(result.plan.steps.last.status, TaskStatus.cancelled);
      expect(
        result.plan.steps.last.error,
        'Not run because an earlier step failed.',
      );
      expect(result.report, contains('Task failed:'));
    });

    test('reports task progress through the callback', () async {
      final progressUpdates = <TaskPlan>[];

      final result = await executor.execute(
        createPlan(),
        onProgress: progressUpdates.add,
      );

      expect(progressUpdates, isNotEmpty);
      expect(
        progressUpdates.first.status,
        TaskStatus.running,
      );
      expect(
        progressUpdates.any(
          (plan) => plan.steps.first.status == TaskStatus.completed,
        ),
        isTrue,
      );
      expect(
        progressUpdates.last.status,
        TaskStatus.completed,
      );
      expect(result.plan.status, TaskStatus.completed);
    });

    test('rejects mismatched research and report topics', () async {
      expect(
        () => executor.execute(createPlan(reportQuery: 'astronomy')),
        throwsStateError,
      );
      expect(search.calls, 0);
    });

    test('rejects research topics longer than 200 characters', () async {
      final longTopic = 'a' * 201;
      final basePlan = createPlan();
      final plan = basePlan.copyWith(
        steps: [
          basePlan.steps.first.copyWith(
            arguments: {'query': longTopic},
          ),
          basePlan.steps.last.copyWith(
            arguments: {'query': longTopic},
          ),
        ],
      );

      expect(() => executor.execute(plan), throwsStateError);
      expect(search.calls, 0);
    });

    test('rejects an unregistered workflow', () async {
      expect(
        () => executor.execute(createPlan(firstTool: 'unknown_tool')),
        throwsStateError,
      );
      expect(search.calls, 0);
    });

    test('rejects a plan that has already started', () async {
      final plan = createPlan().copyWith(status: TaskStatus.completed);

      expect(() => executor.execute(plan), throwsStateError);
      expect(search.calls, 0);
    });

    test('rejects a step that is not pending', () async {
      final plan = createPlan();
      final runningPlan = plan.copyWith(
        steps: [
          plan.steps.first.copyWith(status: TaskStatus.running),
          plan.steps.last,
        ],
      );

      expect(() => executor.execute(runningPlan), throwsStateError);
      expect(search.calls, 0);
    });

    test('rejects duplicate step IDs', () async {
      final plan = createPlan();
      final duplicatePlan = plan.copyWith(
        steps: [
          plan.steps.first,
          TaskStep(
            id: plan.steps.first.id,
            title: 'Compose report',
            toolId: 'compose_report',
            arguments: const {'query': 'robotics'},
          ),
        ],
      );

      expect(() => executor.execute(duplicatePlan), throwsStateError);
      expect(search.calls, 0);
    });

    test('rejects unexpected task arguments', () async {
      final plan = createPlan();
      final invalidPlan = plan.copyWith(
        steps: [
          TaskStep(
            id: plan.steps.first.id,
            title: plan.steps.first.title,
            toolId: plan.steps.first.toolId,
            arguments: const {
              'query': 'robotics',
              'command': 'unexpected',
            },
          ),
          plan.steps.last,
        ],
      );

      expect(() => executor.execute(invalidPlan), throwsStateError);
      expect(search.calls, 0);
    });
  });
}
