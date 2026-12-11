import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../widgets/message_bubble.dart';
import '../../../widgets/orb_widget.dart';
import '../../domain/entities/task_entities.dart';
import '../bloc/assistant_bloc.dart';
import 'provider_settings_screen.dart';

/// Main HUD screen: orb, status readout, live transcript and controls.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'AI Provider Settings',
            icon: Icon(
              Icons.settings_rounded,
              color: Injector.isConfigured
                  ? JarvisColors.neonCyan
                  : JarvisColors.danger,
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProviderSettingsScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Reset conversation',
            icon: const Icon(Icons.restart_alt_rounded,
                color: JarvisColors.neonCyan),
            onPressed: () =>
                context.read<AssistantBloc>().add(const AssistantResetConversation()),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.4,
            colors: [
              JarvisColors.neonBlue.withValues(alpha: 0.08),
              JarvisColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Hands-free toggle
              const _HandsFreeToggle(),
              // Live status + transcript
              Expanded(child: _TranscriptPanel()),
              // Autonomous task progress
              const _TaskProgressPanel(),
              // Smart prompt suggestions
              const _SuggestionPanel(),
              // Orb
              _OrbSection(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ========================= HANDS-FREE TOGGLE =========================

class _HandsFreeToggle extends StatelessWidget {
  const _HandsFreeToggle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: BlocBuilder<AssistantBloc, AssistantState>(
        builder: (context, state) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: JarvisColors.card,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: JarvisColors.neonCyan.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.sensors_rounded,
                      size: 18,
                      color: state.handsFree
                          ? JarvisColors.success
                          : JarvisColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'HANDS-FREE MODE',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w600,
                        color: state.handsFree
                            ? JarvisColors.textPrimary
                            : JarvisColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: state.handsFree,
                  onChanged: (value) {
                    if (value && !Injector.isConfigured) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ProviderSettingsScreen(),
                        ),
                      );
                      return;
                    }

                    context.read<AssistantBloc>().add(
                      AssistantToggleHandsFree(value),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// =========================== TRANSCRIPT PANEL ===========================

class _TranscriptPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AssistantBloc, AssistantState>(
      builder: (context, state) {
        final messages = state.messages;
        return ListView.builder(
          reverse: false,
          padding: const EdgeInsets.only(top: 8),
          itemCount:
              messages.length + (state.interimTranscript.isNotEmpty ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == messages.length) {
              // Live interim transcript while listening.
              return Align(
                alignment: Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  decoration: BoxDecoration(
                    color: JarvisColors.card.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: JarvisColors.neonCyan.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: JarvisColors.neonCyan,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          state.interimTranscript,
                          style: TextStyle(
                            color: JarvisColors.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return MessageBubble(message: messages[index]);
          },
        );
      },
    );
  }
}


// ========================= SMART SUGGESTIONS =========================

class _SuggestionPanel extends StatelessWidget {
  const _SuggestionPanel();

  static const List<String> _suggestions = [
    'Research a topic',
    'Explain something simply',
    'Help me write code',
    'Summarize information',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'QUICK SUGGESTIONS',
            style: TextStyle(
              color: JarvisColors.neonCyan,
              fontSize: 10,
              letterSpacing: 1.8,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _suggestions.map((prompt) {
              return ActionChip(
                label: Text(prompt),
                labelStyle: const TextStyle(
                  color: JarvisColors.textPrimary,
                  fontSize: 11,
                ),
                backgroundColor: JarvisColors.card,
                side: BorderSide(
                  color: JarvisColors.neonCyan.withValues(alpha: 0.3),
                ),
                onPressed: () {
                  context.read<AssistantBloc>().add(
                    AssistantProcessCommand(prompt),
                  );
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}


// ======================== AUTONOMOUS TASK PROGRESS ========================

class _TaskProgressPanel extends StatelessWidget {
  const _TaskProgressPanel();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AssistantBloc, AssistantState>(
      builder: (context, state) {
        final plan = state.taskPlan;
        if (plan == null) return const SizedBox.shrink();

        final finished = plan.steps.where((step) {
          return step.status == TaskStatus.completed ||
              step.status == TaskStatus.failed ||
              step.status == TaskStatus.cancelled;
        }).length;
        final running = plan.steps.any(
          (step) => step.status == TaskStatus.running,
        );
        final progress = plan.steps.isEmpty
            ? 0.0
            : (finished + (running ? 0.5 : 0)) / plan.steps.length;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: JarvisColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: JarvisColors.neonCyan.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.account_tree_rounded,
                    size: 17,
                    color: JarvisColors.neonCyan,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'AUTONOMOUS TASK',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        color: JarvisColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    _taskStatusLabel(plan.status),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _taskStatusColor(plan.status),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor:
                      JarvisColors.textSecondary.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    JarvisColors.neonCyan,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ...plan.steps.map((step) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _stepStatusIcon(step.status),
                        size: 15,
                        color: _taskStatusColor(step.status),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.title,
                              style: const TextStyle(
                                fontSize: 11,
                                color: JarvisColors.textPrimary,
                              ),
                            ),
                            if (step.error != null)
                              Text(
                                step.error!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: JarvisColors.danger,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _taskStatusLabel(step.status),
                        style: TextStyle(
                          fontSize: 9,
                          color: _taskStatusColor(step.status),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  String _taskStatusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return 'PENDING';
      case TaskStatus.running:
        return 'RUNNING';
      case TaskStatus.completed:
        return 'COMPLETED';
      case TaskStatus.failed:
        return 'FAILED';
      case TaskStatus.cancelled:
        return 'CANCELLED';
    }
  }

  Color _taskStatusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return JarvisColors.textSecondary;
      case TaskStatus.running:
        return JarvisColors.neonBlue;
      case TaskStatus.completed:
        return JarvisColors.success;
      case TaskStatus.failed:
      case TaskStatus.cancelled:
        return JarvisColors.danger;
    }
  }

  IconData _stepStatusIcon(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return Icons.hourglass_empty_rounded;
      case TaskStatus.running:
        return Icons.sync_rounded;
      case TaskStatus.completed:
        return Icons.check_circle_rounded;
      case TaskStatus.failed:
        return Icons.error_rounded;
      case TaskStatus.cancelled:
        return Icons.block_rounded;
    }
  }
}

// ============================== ORB SECTION ==============================

class _OrbSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AssistantBloc, AssistantState>(
      builder: (context, state) {
        return Column(
          children: [
            OrbWidget(
              phase: state.phase,
              onTap: () {
                // Gate on API key before starting the voice loop.
                if (!Injector.isConfigured) {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ProviderSettingsScreen(),
                    ),
                  );
                  return;
                }
                if (state.phase == AssistantPhase.listening) {
                  context
                      .read<AssistantBloc>()
                      .add(const AssistantStopListening());
                } else {
                  context
                      .read<AssistantBloc>()
                      .add(const AssistantStartListening());
                }
              },
            ),
            const SizedBox(height: 4),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _statusText(state.phase),
                key: ValueKey(state.phase),
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 2,
                  color: _statusColor(state.phase),
                ),
              ),
            ),
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 32, right: 32),
                child: Text(
                  state.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    color: JarvisColors.danger,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _statusText(AssistantPhase phase) {
    switch (phase) {
      case AssistantPhase.idle:
        return AppConstants.idleHint.toUpperCase();
      case AssistantPhase.listening:
        return AppConstants.listeningHint.toUpperCase();
      case AssistantPhase.processing:
        return AppConstants.processingHint.toUpperCase();
      case AssistantPhase.speaking:
        return AppConstants.speakingHint.toUpperCase();
      case AssistantPhase.error:
        return 'SYSTEM FAULT — TAP ORB TO RETRY'.toUpperCase();
    }
  }

  Color _statusColor(AssistantPhase phase) {
    switch (phase) {
      case AssistantPhase.idle:
        return JarvisColors.textSecondary;
      case AssistantPhase.listening:
        return JarvisColors.neonCyan;
      case AssistantPhase.processing:
        return JarvisColors.neonBlue;
      case AssistantPhase.speaking:
        return JarvisColors.success;
      case AssistantPhase.error:
        return JarvisColors.danger;
    }
  }
}
