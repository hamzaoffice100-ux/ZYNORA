import 'package:equatable/equatable.dart';

enum TaskStatus {
  pending,
  running,
  completed,
  failed,
  cancelled,
}

class TaskStep extends Equatable {
  const TaskStep({
    required this.id,
    required this.title,
    required this.toolId,
    this.arguments = const {},
    this.status = TaskStatus.pending,
    this.result,
    this.error,
    this.requiresApproval = false,
  });

  final String id;
  final String title;
  final String toolId;
  final Map<String, String> arguments;
  final TaskStatus status;
  final String? result;
  final String? error;
  final bool requiresApproval;

  TaskStep copyWith({
    Map<String, String>? arguments,
    TaskStatus? status,
    String? result,
    String? error,
  }) {
    return TaskStep(
      id: id,
      title: title,
      toolId: toolId,
      arguments: arguments ?? this.arguments,
      status: status ?? this.status,
      result: result ?? this.result,
      error: error ?? this.error,
      requiresApproval: requiresApproval,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        toolId,
        arguments,
        status,
        result,
        error,
        requiresApproval,
      ];
}

class TaskPlan extends Equatable {
  const TaskPlan({
    required this.id,
    required this.originalCommand,
    required this.steps,
    this.status = TaskStatus.pending,
  });

  final String id;
  final String originalCommand;
  final List<TaskStep> steps;
  final TaskStatus status;

  TaskPlan copyWith({
    List<TaskStep>? steps,
    TaskStatus? status,
  }) {
    return TaskPlan(
      id: id,
      originalCommand: originalCommand,
      steps: steps ?? this.steps,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [id, originalCommand, steps, status];
}
