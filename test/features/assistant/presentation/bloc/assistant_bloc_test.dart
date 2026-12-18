import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sfc_jarvis/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:sfc_jarvis/features/assistant/domain/services/task_planner.dart';
import 'package:sfc_jarvis/features/assistant/domain/services/task_executor.dart';
import 'package:sfc_jarvis/features/assistant/presentation/bloc/assistant_bloc.dart';
import 'package:sfc_jarvis/features/commands/device_action_service.dart';
import 'package:sfc_jarvis/features/search/web_search_service.dart';
import 'package:sfc_jarvis/features/voice/services/speech_service.dart';
import 'package:sfc_jarvis/features/voice/services/tts_service.dart';

class FakeRepository implements AssistantRepository {
  int resetCalls = 0;

  @override
  Future<String> sendMessage(String message) async => 'Test reply';

  @override
  Future<String> synthesizeAnswer(String query, String context) async =>
      'Test summary';

  @override
  void resetConversation() {
    resetCalls++;
  }
}

class FakeSpeechService extends SpeechService {
  int stopCalls = 0;
  int listenCalls = 0;
  final Completer<void> listenStarted = Completer<void>();

  @override
  Future<void> listen({
    required SpeechResultCallback onResult,
    required SpeechErrorCallback onError,
    required SpeechStatusCallback onStatus,
    bool partialResults = true,
  }) async {
    listenCalls++;
    if (!listenStarted.isCompleted) listenStarted.complete();
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

class FakeTTSService extends TTSService {
  int stopCalls = 0;
  bool speaking = false;
  final Completer<void> speakStarted = Completer<void>();
  final Completer<void> speakCompletion = Completer<void>();

  @override
  bool get isSpeaking => speaking;

  @override
  String? get lastError => null;

  @override
  Future<void> speak(String text) async {
    speaking = true;
    if (!speakStarted.isCompleted) speakStarted.complete();
    await speakCompletion.future;
    speaking = false;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    speaking = false;
    if (!speakCompletion.isCompleted) speakCompletion.complete();
  }

  @override
  void dispose() {
    speaking = false;
  }
}

class FakeSearchService extends WebSearchService {
  FakeSearchService({required super.repository});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AssistantBloc', () {
    late FakeRepository repository;
    late FakeSpeechService speech;
    late FakeTTSService tts;
    late FakeSearchService search;
    late AssistantBloc bloc;

    setUp(() {
      repository = FakeRepository();
      speech = FakeSpeechService();
      tts = FakeTTSService();
      search = FakeSearchService(repository: repository);

      bloc = AssistantBloc(
        speechService: speech,
        ttsService: tts,
        repository: repository,
        webSearchService: search,
        deviceActionService: DeviceActionService(),
        taskPlanner: TaskPlanner(),
        taskExecutor: TaskExecutor(searchService: search),
      );
    });

    tearDown(() async {
      await bloc.close();
      search.dispose();
    });

    test('stops voice services and resets conversation state', () async {
      final stateFuture = bloc.stream.first;
      bloc.add(const AssistantResetConversation());
      await stateFuture;

      expect(speech.stopCalls, 1);
      expect(tts.stopCalls, 1);
      expect(repository.resetCalls, 1);
      expect(bloc.state.phase, AssistantPhase.idle);
      expect(bloc.state.handsFree, isFalse);
      expect(bloc.state.interimTranscript, isEmpty);
      expect(bloc.state.messages, isEmpty);
      expect(bloc.state.taskPlan, isNull);
    });

    test('does not resume listening after hands-free is turned off during speech',
        () async {
      final handsFreeEnabled = bloc.stream.firstWhere(
        (state) => state.handsFree,
      );

      bloc.add(const AssistantToggleHandsFree(true));
      await handsFreeEnabled;
      await speech.listenStarted.future;

      bloc.add(const AssistantProcessCommand('hello'));
      await tts.speakStarted.future;

      final handsFreeDisabled = bloc.stream.firstWhere(
        (state) =>
            !state.handsFree && state.phase == AssistantPhase.idle,
      );

      bloc.add(const AssistantToggleHandsFree(false));
      await handsFreeDisabled;

      await Future<void>.delayed(Duration.zero);

      expect(tts.stopCalls, 1);
      expect(speech.listenCalls, 1);
      expect(bloc.state.handsFree, isFalse);
      expect(bloc.state.phase, AssistantPhase.idle);
    });
  });
}
