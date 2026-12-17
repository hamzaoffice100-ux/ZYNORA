import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../assistant/presentation/bloc/assistant_bloc.dart';
import 'holographic_avatar_widget.dart';

/// Unified animated ZYNORA reactor with a holographic face.
class ReactorWidget extends StatefulWidget {
  final AssistantPhase phase;
  final VoidCallback onTap;
  final double size;

  const ReactorWidget({
    super.key,
    required this.phase,
    required this.onTap,
    this.size = 220,
  });

  @override
  State<ReactorWidget> createState() => _ReactorWidgetState();
}

class _ReactorWidgetState extends State<ReactorWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Color get _phaseColor {
    switch (widget.phase) {
      case AssistantPhase.idle:
        return JarvisColors.neonCyan;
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

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotionPreference();
  }

  void _syncMotionPreference() {
    if (!mounted) return;

    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diameter = widget.size * 1.45;

    return Semantics(
      button: true,
      label: 'ZYNORA voice reactor. ${widget.phase.name}. Tap to control voice.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      size: Size.square(diameter),
                      painter: _ReactorPainter(
                        progress: _controller.value,
                        color: _phaseColor,
                        phase: widget.phase,
                      ),
                    ),
                  ),
                  child!,
                ],
              );
            },
            child: IgnorePointer(
              child: HolographicAvatarWidget(
                phase: widget.phase.name,
                size: widget.size * 0.70,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReactorPainter extends CustomPainter {
  final double progress;
  final Color color;
  final AssistantPhase phase;

  const _ReactorPainter({
    required this.progress,
    required this.color,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rotation = progress * math.pi * 2;

    final intensity = switch (phase) {
      AssistantPhase.idle => 0.48,
      AssistantPhase.listening => 0.95,
      AssistantPhase.processing => 0.72,
      AssistantPhase.speaking => 1.0,
      AssistantPhase.error => 0.65,
    };

    final pulse = 0.92 + 0.08 * math.sin(rotation * 2);

    // Soft energy field behind the holographic face.
    canvas.drawCircle(
      center,
      radius * 0.39 * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.18 * intensity),
            color.withValues(alpha: 0.055 * intensity),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: radius * 0.39),
        ),
    );

    // Outer reactor boundary.
    canvas.drawCircle(
      center,
      radius * 0.475,
      Paint()
        ..color = color.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Fine rotating calibration ticks.
    for (var i = 0; i < 72; i++) {
      final angle = (i / 72) * math.pi * 2 + rotation * 0.12;
      final major = i % 6 == 0;
      final innerRadius = radius * (major ? 0.435 : 0.452);
      final outerRadius = radius * 0.475;

      final start = Offset(
        center.dx + math.cos(angle) * innerRadius,
        center.dy + math.sin(angle) * innerRadius,
      );
      final end = Offset(
        center.dx + math.cos(angle) * outerRadius,
        center.dy + math.sin(angle) * outerRadius,
      );

      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = color.withValues(
            alpha: major ? 0.85 * intensity : 0.32 * intensity,
          )
          ..strokeWidth = major ? 2.0 : 0.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // Seven segmented outer energy arcs.
    final outerRect = Rect.fromCircle(
      center: center,
      radius: radius * 0.405,
    );

    for (var i = 0; i < 7; i++) {
      final start = rotation * -0.55 + i * (math.pi * 2 / 7);
      canvas.drawArc(
        outerRect,
        start,
        math.pi * 0.19,
        false,
        Paint()
          ..color = color.withValues(
            alpha: (i % 2 == 0 ? 0.95 : 0.48) * intensity,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = i % 2 == 0 ? 3.0 : 1.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // Inner counter-rotating energy arcs.
    final innerRect = Rect.fromCircle(
      center: center,
      radius: radius * 0.355,
    );

    for (var i = 0; i < 4; i++) {
      canvas.drawArc(
        innerRect,
        -rotation + i * math.pi / 2,
        math.pi * 0.30,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.48 * intensity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Four luminous reactor nodes.
    for (var i = 0; i < 4; i++) {
      final angle = rotation * 0.25 + i * math.pi / 2;
      final point = Offset(
        center.dx + math.cos(angle) * radius * 0.455,
        center.dy + math.sin(angle) * radius * 0.455,
      );

      canvas.drawCircle(
        point,
        5,
        Paint()
          ..color = color.withValues(alpha: 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );

      canvas.drawCircle(
        point,
        2.2,
        Paint()..color = color.withValues(alpha: intensity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ReactorPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.phase != phase;
  }
}
