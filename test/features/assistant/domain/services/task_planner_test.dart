import 'package:flutter_test/flutter_test.dart';
import 'package:sfc_jarvis/features/assistant/domain/services/task_planner.dart';

void main() {
  group('TaskPlanner', () {
    late TaskPlanner planner;

    setUp(() {
      planner = TaskPlanner();
    });

    test('creates a plan for a basic research command', () {
      final plan = planner.plan('Research artificial intelligence');

      expect(plan, isNotNull);
      expect(plan!.steps, hasLength(2));
      expect(plan.steps[0].toolId, 'wikipedia_search');
      expect(plan.steps[1].toolId, 'compose_report');
      expect(plan.steps[0].arguments['query'], 'artificial intelligence');
    });

    test('extracts topic from research on command', () {
      final plan = planner.plan('Research on robotics');

      expect(plan, isNotNull);
      expect(plan!.steps[0].arguments['query'], 'robotics');
    });

    test('extracts topic from research about command', () {
      final plan = planner.plan('Research about space');

      expect(plan, isNotNull);
      expect(plan!.steps[0].arguments['query'], 'space');
    });

    test('supports ZYNORA-prefixed research command', () {
      final plan = planner.plan('ZYNORA, research about technology');

      expect(plan, isNotNull);
      expect(plan!.steps[0].arguments['query'], 'technology');
    });

    test('creates a plan for a report command', () {
      final plan = planner.plan('Prepare a report on robotics');

      expect(plan, isNotNull);
      expect(plan!.originalCommand, 'Prepare a report on robotics');
      expect(plan.steps, hasLength(2));
      expect(plan.steps[0].arguments['query'], 'robotics');
    });

    test('does not plan ordinary conversation containing report', () {
      expect(
        planner.plan('Can you explain what a report means?'),
        isNull,
      );
    });

    test('returns null for an ordinary conversation', () {
      expect(planner.plan('Hello ZYNORA'), isNull);
    });

    test('returns null for an empty command', () {
      expect(planner.plan('   '), isNull);
    });

    test('rejects a topic longer than 200 characters', () {
      final topic = 'a' * 201;

      expect(planner.plan('Research $topic'), isNull);
    });

    test('generates unique IDs for consecutive plans', () {
      final firstPlan = planner.plan('Research robotics');
      final secondPlan = planner.plan('Research astronomy');

      expect(firstPlan, isNotNull);
      expect(secondPlan, isNotNull);
      expect(firstPlan!.id, isNot(secondPlan!.id));
      expect(firstPlan.steps[0].id, isNot(secondPlan.steps[0].id));
    });
  });
}
