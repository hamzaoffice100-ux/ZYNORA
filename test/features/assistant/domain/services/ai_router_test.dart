import 'package:flutter_test/flutter_test.dart';
import 'package:sfc_jarvis/features/assistant/domain/services/ai_provider.dart';
import 'package:sfc_jarvis/features/assistant/domain/services/ai_router.dart';

class FakeProvider implements AIProvider {
  FakeProvider({
    required this.id,
    required this.name,
    this.isConfigured = true,
    this.response = 'OK',
    this.shouldFail = false,
  });

  @override
  final String id;

  @override
  final String name;

  @override
  bool isConfigured;

  final String response;
  bool shouldFail;
  int calls = 0;

  @override
  Future<String> sendMessage(String message) async {
    calls++;
    if (shouldFail) throw Exception('Provider failed');
    return response;
  }

  @override
  void resetConversation() {}

  @override
  void setSharedContext(String context) {}
}

void main() {
  group('AIRouter fallback policy', () {
    late FakeProvider active;
    late FakeProvider fallback;
    late AIRouter router;

    setUp(() {
      active = FakeProvider(id: 'gemini', name: 'Gemini');
      fallback = FakeProvider(
        id: 'openai',
        name: 'OpenAI',
        response: 'Fallback response',
      );
      router = AIRouter([active, fallback]);
      router.selectProvider('gemini');
    });

    test('fallback is enabled by default', () {
      expect(router.fallbackEnabled, isTrue);
    });

    test('sends normal request only to active provider', () async {
      final result = await router.sendMessage('Hello');

      expect(result, 'OK');
      expect(active.calls, 1);
      expect(fallback.calls, 0);
    });

    test('automatically falls back when active provider fails', () async {
      active.shouldFail = true;

      final result = await router.sendMessage('Hello');

      expect(result, 'Fallback response');
      expect(active.calls, 1);
      expect(fallback.calls, 1);
    });

    test('does not fallback when fallback is disabled', () async {
      router.fallbackEnabled = false;
      active.shouldFail = true;

      await expectLater(
        router.sendMessage('Hello'),
        throwsA(isA<Exception>()),
      );

      expect(active.calls, 1);
      expect(fallback.calls, 0);
    });

    test('reports all failed providers with safe categories', () async {
      active.shouldFail = true;
      fallback.shouldFail = true;

      await expectLater(
        router.sendMessage('Hello'),
        throwsA(
          isA<AllProvidersFailedException>()
              .having(
                (error) => error.failures.length,
                'failure count',
                2,
              )
              .having(
                (error) => error.failures[0].provider,
                'first provider',
                'Gemini',
              )
              .having(
                (error) => error.failures[1].provider,
                'second provider',
                'OpenAI',
              )
              .having(
                (error) => error.failures[0].category,
                'safe category',
                'request failed',
              ),
        ),
      );

      expect(active.calls, 1);
      expect(fallback.calls, 1);
    });

    test('active-provider-only request never uses fallback', () async {
      router.fallbackEnabled = true;
      active.shouldFail = true;

      await expectLater(
        router.sendMessageUsingActiveProvider('Review this code'),
        throwsA(isA<Exception>()),
      );

      expect(active.calls, 1);
      expect(fallback.calls, 0);
    });

    test('rejects request when no active provider is selected', () async {
      final emptyRouter = AIRouter([active]);

      await expectLater(
        emptyRouter.sendMessage('Hello'),
        throwsA(isA<StateError>()),
      );

      expect(active.calls, 0);
    });

    test('rejects an unconfigured active provider', () async {
      active.isConfigured = false;

      await expectLater(
        router.sendMessage('Hello'),
        throwsA(isA<StateError>()),
      );

      expect(active.calls, 0);
      expect(fallback.calls, 0);
    });
  });
}
