
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../commands/command_parser.dart';
import '../../../commands/device_action_service.dart';
import '../../../search/web_search_service.dart';
import '../../../voice/services/speech_service.dart';
import '../../../voice/services/tts_service.dart';
import '../../data/models/chat_message.dart';
import '../../domain/entities/assistant_entities.dart';
import '../../domain/entities/task_entities.dart';
import '../../domain/services/task_planner.dart';
import '../../domain/services/task_executor.dart';
import '../../domain/services/ai_router.dart';
import '../../domain/repositories/assistant_repository.dart';

// ============================== EVENTS ==============================

abstract class AssistantEvent extends Equatable {
  const AssistantEvent();

  @override
  List<Object?> get props => [];
}

/// Toggle hands-free wake/listening mode on or off.
class AssistantToggleHandsFree extends AssistantEvent {
  const AssistantToggleHandsFree(this.enabled);
  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Start a single listening session (orb tap).
class AssistantStartListening extends AssistantEvent {
  const AssistantStartListening();
}

/// Stop the current listening session.
class AssistantStopListening extends AssistantEvent {
  const AssistantStopListening();
}

/// A voice transcript was recognized (interim or final).
class AssistantTranscriptReceived extends AssistantEvent {
  const AssistantTranscriptReceived(this.text, {this.isFinal = false});
  final String text;
  final bool isFinal;

  @override
  List<Object?> get props => [text, isFinal];
}

/// A speech recognition error was reported.
class AssistantSpeechError extends AssistantEvent {
  const AssistantSpeechError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Process a finalized user command.
class AssistantProcessCommand extends AssistantEvent {
  const AssistantProcessCommand(this.command);
  final String command;

  @override
  List<Object?> get props => [command];
}

/// TTS finished speaking; resume listening if hands-free is active.
class AssistantSpeechCompleted extends AssistantEvent {
  const AssistantSpeechCompleted();
}

/// Clear conversation history.
class AssistantResetConversation extends AssistantEvent {
  const AssistantResetConversation();
}

/// Fired after AI provider configuration changes so the UI
/// can drop stale error state immediately.
class AssistantConfigRefreshed extends AssistantEvent {
  const AssistantConfigRefreshed();
}

// ============================== STATES ==============================

enum AssistantPhase { idle, listening, processing, speaking, error }

abstract class AssistantState extends Equatable {
  const AssistantState({
    this.phase = AssistantPhase.idle,
    this.messages = const [],
    this.interimTranscript = '',
    this.handsFree = false,
    this.errorMessage,
    this.taskPlan,
  });

  final AssistantPhase phase;
  final List<ChatMessage> messages;
  final String interimTranscript;
  final bool handsFree;
  final String? errorMessage;
  final TaskPlan? taskPlan;

  @override
  List<Object?> get props =>
      [phase, messages, interimTranscript, handsFree, errorMessage, taskPlan];
}

class AssistantInitial extends AssistantState {}

class AssistantUpdated extends AssistantState {
  const AssistantUpdated({
    required super.phase,
    required super.messages,
    super.interimTranscript = '',
    super.handsFree = false,
    super.errorMessage,
    super.taskPlan,
  });
}

// =============================== BLOC ===============================

/// Orchestrates the full hands-free loop:
/// listen -> parse -> route (LLM / search / device action) -> speak -> repeat.
class AssistantBloc extends Bloc<AssistantEvent, AssistantState> {
  AssistantBloc({
    required SpeechService speechService,
    required TTSService ttsService,
    required AssistantRepository repository,
    required WebSearchService webSearchService,
    required DeviceActionService deviceActionService,
    required TaskPlanner taskPlanner,
    required TaskExecutor taskExecutor,
  })  : _speech = speechService,
        _tts = ttsService,
        _repository = repository,
        _search = webSearchService,
        _actions = deviceActionService,
        _taskPlanner = taskPlanner,
        _taskExecutor = taskExecutor,
        super(AssistantInitial()) {
    on<AssistantToggleHandsFree>(_onToggleHandsFree);
    on<AssistantStartListening>(_onStartListening);
    on<AssistantStopListening>(_onStopListening);
    on<AssistantTranscriptReceived>(_onTranscriptReceived);
    on<AssistantSpeechError>(_onSpeechError);
    on<AssistantProcessCommand>(_onProcessCommand);
    on<AssistantSpeechCompleted>(_onSpeechCompleted);
    on<AssistantResetConversation>(_onResetConversation);
    on<AssistantConfigRefreshed>(_onConfigRefreshed);
  }

  final SpeechService _speech;
  final TTSService _tts;
  final AssistantRepository _repository;
  final WebSearchService _search;
  final DeviceActionService _actions;
  final TaskPlanner _taskPlanner;
  final TaskExecutor _taskExecutor;
  final CommandParser _parser = CommandParser();

  // ============================ HANDLERS ============================

  Future<void> _onToggleHandsFree(
    AssistantToggleHandsFree event,
    Emitter<AssistantState> emit,
  ) async {
    if (event.enabled) {
      emit(_copyWith(handsFree: true));
      add(const AssistantStartListening());
    } else {
      _taskGeneration++;
      _listenGeneration++;
      await _speech.stop();
      await _tts.stop();
      emit(_copyWith(
        handsFree: false,
        phase: AssistantPhase.idle,
      ));
    }
  }

  bool _finalTranscriptQueued = false;
  int _taskGeneration = 0;
  bool _startingListening = false;
  int _listenGeneration = 0;

  Future<void> _onStartListening(
    AssistantStartListening event,
    Emitter<AssistantState> emit,
  ) async {
    if (_startingListening || _tts.isSpeaking || _speech.isListening) {
      return;
    }

    _startingListening = true;
    final generation = ++_listenGeneration;
    _finalTranscriptQueued = false;

    emit(_copyWith(
      phase: AssistantPhase.listening,
      interimTranscript: '',
      errorMessage: null,
    ));

    try {
      await _speech.listen(
        onResult: (text, isFinal) {
          if (generation == _listenGeneration) {
            add(AssistantTranscriptReceived(text, isFinal: isFinal));
          }
        },
        onError: (error) {
          if (generation == _listenGeneration) {
            add(AssistantSpeechError(error));
          }
        },
        onStatus: (_) {},
      );

      if (generation != _listenGeneration) {
        await _speech.stop();
      }
    } finally {
      _startingListening = false;
    }
  }

  Future<void> _onSpeechError(
    AssistantSpeechError event,
    Emitter<AssistantState> emit,
  ) async {
    _taskGeneration++;
    _listenGeneration++;
    await _speech.stop();
    emit(_copyWith(
      phase: AssistantPhase.error,
      handsFree: false,
      interimTranscript: '',
      errorMessage: event.message,
    ));
  }

  Future<void> _onStopListening(
    AssistantStopListening event,
    Emitter<AssistantState> emit,
  ) async {
    _taskGeneration++;
    _listenGeneration++;
    await _speech.stop();
    emit(_copyWith(
      phase: AssistantPhase.idle,
      handsFree: false,
      interimTranscript: '',
    ));
  }

  void _onTranscriptReceived(
    AssistantTranscriptReceived event,
    Emitter<AssistantState> emit,
  ) {
    emit(_copyWith(interimTranscript: event.text));

    if (!event.isFinal || _finalTranscriptQueued) return;

    final text = event.text.trim();
    if (text.isEmpty) return;

    _finalTranscriptQueued = true;
    add(AssistantProcessCommand(text));
  }


  Future<void> _onProcessCommand(
    AssistantProcessCommand event,
    Emitter<AssistantState> emit,
  ) async {
    final command = event.command.trim();
    final taskGeneration = ++_taskGeneration;

    // Empty command (e.g., recognition error): recover gracefully.
    if (command.isEmpty) {
      await _speakAndContinue('I did not catch that, Sir.', emit);
      return;
    }

    _listenGeneration++;
    await _speech.stop();
    emit(_copyWith(
      phase: AssistantPhase.processing,
      messages: [...state.messages, ChatMessage.user(command)],
      interimTranscript: '',
      clearTaskPlan: true,
    ));

    try {
      final taskPlan = _taskPlanner.plan(command);

      if (taskPlan != null) {
        emit(_copyWith(taskPlan: taskPlan));
        final result = await _taskExecutor.execute(
          taskPlan,
          onProgress: (progressPlan) {
            if (!emit.isDone && _taskGeneration == taskGeneration) {
              emit(_copyWith(taskPlan: progressPlan));
            }
          },
        );
        if (emit.isDone || _taskGeneration != taskGeneration) return;
        await _respond(
          result.report,
          emit,
          isError: result.plan.status == TaskStatus.failed,
        );
        return;
      }

      final parsed = _parser.parse(command);

      switch (parsed.type) {
        case IntentType.deviceAction:
          final result = await _actions.execute(parsed.payload);
          if (emit.isDone || _taskGeneration != taskGeneration) return;
          await _respond(result.spokenReply, emit);
          break;

        case IntentType.webSearch:
          final result = await _search.search(parsed.payload);
          if (emit.isDone || _taskGeneration != taskGeneration) return;
          await _respond(result.summary, emit);
          break;

        case IntentType.conversation:
        case IntentType.unknown:
          final reply = await _repository.sendMessage(parsed.payload);
          if (emit.isDone || _taskGeneration != taskGeneration) return;
          await _respond(reply, emit);
          break;
      }
    } catch (e) {
      if (emit.isDone || _taskGeneration != taskGeneration) return;
      await _respond(
        'Apologies Sir, I encountered an error: ${_friendlyError(e)}',
        emit,
        isError: true,
      );
    }
  }

  Future<void> _onSpeechCompleted(
    AssistantSpeechCompleted event,
    Emitter<AssistantState> emit,
  ) async {
    if (state.handsFree && !_tts.isSpeaking) {
      add(const AssistantStartListening());
      return;
    }

    if (!_speech.isListening) {
      emit(_copyWith(
        phase: AssistantPhase.idle,
        interimTranscript: '',
      ));
    }
  }

  Future<void> _onResetConversation(
    AssistantResetConversation event,
    Emitter<AssistantState> emit,
  ) async {
    _taskGeneration++;
    _listenGeneration++;
    await _speech.stop();
    await _tts.stop();
    _repository.resetConversation();
    emit(_copyWith(
      messages: [],
      phase: AssistantPhase.idle,
      handsFree: false,
      interimTranscript: '',
      clearTaskPlan: true,
    ));
  }

  /// Fired after provider configuration changes — clears any
  /// stale configuration error from the UI without wiping transcript.
  void _onConfigRefreshed(
    AssistantConfigRefreshed event,
    Emitter<AssistantState> emit,
  ) {
    emit(_copyWith(
      phase: Injector.isConfigured ? AssistantPhase.idle : state.phase,
      errorMessage: null,
    ));
  }

  // ============================= HELPERS =============================

  /// Speaks [reply], appends it to the transcript, then continues the loop.
  Future<void> _respond(
    String reply,
    Emitter<AssistantState> emit, {
    bool isError = false,
  }) async {
    final generation = _taskGeneration;
    if (emit.isDone) return;
    emit(_copyWith(
      phase: AssistantPhase.speaking,
      messages: [...state.messages, ChatMessage.jarvis(reply)],
      errorMessage: isError ? reply : null,
    ));
    await _tts.speak(reply);
    if (emit.isDone || _taskGeneration != generation) return;

    final speechError = _tts.lastError;
    if (speechError != null) {
      emit(_copyWith(
        phase: AssistantPhase.error,
        handsFree: false,
        errorMessage: speechError,
      ));
      return;
    }

    add(const AssistantSpeechCompleted());
  }

  /// Short-circuit helper for immediate spoken feedback.
  Future<void> _speakAndContinue(
    String text,
    Emitter<AssistantState> emit,
  ) async {
    final generation = _taskGeneration;
    if (emit.isDone) return;
    emit(_copyWith(
      phase: AssistantPhase.speaking,
      messages: [...state.messages, ChatMessage.jarvis(text)],
    ));
    await _tts.speak(text);
    if (emit.isDone || _taskGeneration != generation) return;

    final speechError = _tts.lastError;
    if (speechError != null) {
      emit(_copyWith(
        phase: AssistantPhase.error,
        handsFree: false,
        errorMessage: speechError,
      ));
      return;
    }

    add(const AssistantSpeechCompleted());
  }

  AssistantUpdated _copyWith({
    AssistantPhase? phase,
    List<ChatMessage>? messages,
    String? interimTranscript,
    bool? handsFree,
    String? errorMessage,
    TaskPlan? taskPlan,
    bool clearTaskPlan = false,
  }) {
    return AssistantUpdated(
      phase: phase ?? state.phase,
      messages: messages ?? state.messages,
      interimTranscript: interimTranscript ?? state.interimTranscript,
      handsFree: handsFree ?? state.handsFree,
      errorMessage: errorMessage,
      taskPlan: clearTaskPlan ? null : taskPlan ?? state.taskPlan,
    );
  }

  String _friendlyError(Object e) {
    if (e is AllProvidersFailedException) {
      final details = e.failures.map((failure) {
        return '${failure.provider} (${failure.category})';
      }).join(', ');

      return 'I could not get a response from any configured AI provider. '
          'Provider status: $details. Check Provider Settings, API keys, '
          'and your network connection.';
    }

    final msg = e.toString().toLowerCase();

    if (msg.contains('api_key') ||
        msg.contains('api key') ||
        msg.contains('not configured')) {
      return 'the active AI provider is not configured. '
          'Open Provider Settings to add its API key.';
    }

    if (msg.contains('401') ||
        msg.contains('403') ||
        msg.contains('unauthorized') ||
        msg.contains('invalid api key') ||
        msg.contains('authentication')) {
      return 'the AI provider rejected its credentials. '
          'Check the API key in Provider Settings.';
    }

    if (msg.contains('429') ||
        msg.contains('quota') ||
        msg.contains('rate limit')) {
      return 'the AI provider quota or rate limit has been reached. '
          'Check your provider usage and billing limits.';
    }

    if (msg.contains('timeout') || msg.contains('timed out')) {
      return 'the AI provider took too long to respond. Please try again.';
    }

    if (msg.contains('socketexception') ||
        msg.contains('network') ||
        msg.contains('connection')) {
      return 'I cannot reach the network right now.';
    }

    if (msg.contains('500') ||
        msg.contains('502') ||
        msg.contains('503') ||
        msg.contains('504') ||
        msg.contains('server')) {
      return 'the AI provider service is temporarily unavailable. '
          'Please try again later.';
    }

    if (msg.contains('404') || msg.contains('model')) {
      return 'the selected AI model is unavailable. '
          'Check the provider model configuration.';
    }

    return 'an unexpected fault occurred.';
  }

  @override
  Future<void> close() async {
    _speech.dispose();
    _tts.dispose();
    await super.close();
  }
}