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

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

class FakeTTSService extends TTSService {
  int stopCalls = 0;

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

class FakeSearchService extends WebSearchService {
  FakeSearchService({required super.repository});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AssistantBloc reset', () {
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
  });
}
