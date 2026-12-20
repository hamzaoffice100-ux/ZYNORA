import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../assistant/presentation/bloc/assistant_bloc.dart';

class ReactorWidget extends StatefulWidget {
  final AssistantPhase phase;
  final VoidCallback onTap;
  final double size;
  final int themeIndex;

  const ReactorWidget({
    super.key,
    required this.phase,
    required this.onTap,
    this.size = 220,
    this.themeIndex = 0,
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
    _syncMotion();
  }

  void _syncMotion() {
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
              return CustomPaint(
                size: Size.square(diameter),
                painter: _HudPainter(
                  progress: _controller.value,
                  color: _phaseColor,
                  phase: widget.phase,
                  themeIndex: widget.themeIndex.clamp(0, 9).toInt(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HudPainter extends CustomPainter {
  final double progress;
  final Color color;
  final AssistantPhase phase;
  final int themeIndex;

  const _HudPainter({
    required this.progress,
    required this.color,
    required this.phase,
    required this.themeIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.47;
    final angle = progress * math.pi * 2;

    final intensity = switch (phase) {
      AssistantPhase.idle => 0.48,
      AssistantPhase.listening => 0.95,
      AssistantPhase.processing => 0.72,
      AssistantPhase.speaking => 1.0,
      AssistantPhase.error => 0.65,
    };

    final pulse = 0.92 + 0.08 * math.sin(angle * 2);

    canvas.drawCircle(
      c,
      r * 0.40 * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.19 * intensity),
            color.withValues(alpha: 0.045 * intensity),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.42)),
    );

    switch (themeIndex) {
      case 0:
        _arcReactor(canvas, c, r, angle, intensity);
      case 1:
        _classic(canvas, c, r, angle, intensity);
      case 2:
        _cyberpunk(canvas, c, r, angle, intensity);
      case 3:
        _holographic(canvas, c, r, angle, intensity);
      case 4:
        _scanner(canvas, c, r, angle, intensity);
      case 5:
        _tactical(canvas, c, r, angle, intensity);
      case 6:
        _glass(canvas, c, r, angle, intensity);
      case 7:
        _orbital(canvas, c, r, angle, intensity);
      case 8:
        _neural(canvas, c, r, angle, intensity);
      case 9:
        _stark(canvas, c, r, angle, intensity);
    }

    // Shared phase indicator at the center.
    canvas.drawCircle(
      c,
      r * 0.105 * pulse,
      Paint()..color = color.withValues(alpha: 0.13 * intensity),
    );
    canvas.drawCircle(
      c,
      r * 0.055,
      Paint()
        ..color = color.withValues(alpha: intensity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawCircle(
      c,
      r * 0.027,
      Paint()..color = color,
    );
  }

  void _arcReactor(Canvas canvas, Offset c, double r, double a, double k) {
    // Deep outer energy halo.
    canvas.drawCircle(
      c,
      r * 0.405,
      Paint()
        ..color = color.withValues(alpha: 0.12 * k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Metallic outer shell with a subtle illuminated bevel.
    final shellRect = Rect.fromCircle(center: c, radius: r * 0.445);
    canvas.drawCircle(
      c,
      r * 0.445,
      Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(a * 0.12),
          colors: [
            Colors.white.withValues(alpha: 0.55 * k),
            color.withValues(alpha: 0.75 * k),
            const Color(0xFF102B43),
            Colors.white.withValues(alpha: 0.18 * k),
            color.withValues(alpha: 0.8 * k),
          ],
        ).createShader(shellRect),
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.026,
    );

    canvas.drawCircle(
      c,
      r * 0.405,
      Paint()
        ..color = const Color(0xFF061322).withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.025,
    );

    // Seven concentric machined energy rings.
    for (var i = 0; i < 7; i++) {
      final radius = r * (0.17 + i * 0.045);
      final rect = Rect.fromCircle(center: c, radius: radius);

      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i.isEven ? 5 : 3,
      );

      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = SweepGradient(
            transform: GradientRotation(-a * (i.isEven ? 1 : -1)),
            colors: [
              color.withValues(alpha: 0.12 * k),
              Colors.white.withValues(alpha: 0.9 * k),
              color.withValues(alpha: 0.65 * k),
              const Color(0xFF102B43),
              color.withValues(alpha: 0.2 * k),
            ],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i.isEven ? 2.8 : 1.4,
      );
    }

    // Counter-rotating segmented energy arcs.
    for (var i = 0; i < 8; i++) {
      final radius = r * (0.285 + (i % 3) * 0.047);
      final rect = Rect.fromCircle(center: c, radius: radius);
      final start = a * (i.isEven ? 1 : -1) + i * math.pi / 4;

      canvas.drawArc(
        rect,
        start,
        math.pi * 0.19,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.95 * k)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.018
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );

      canvas.drawArc(
        rect,
        start,
        math.pi * 0.19,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7 * k)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.1,
      );
    }

    // Floating radial energy markers.
    _ticks(canvas, c, r, a, k, 72);
    _nodes(canvas, c, r * 0.43, a, 6, k);

    // Inner chamber: dark metallic housing and luminous core.
    canvas.drawCircle(
      c,
      r * 0.145,
      Paint()
        ..color = const Color(0xFF06101D)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r * 0.145,
      Paint()
        ..color = color.withValues(alpha: 0.9 * k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.012
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      c,
      r * 0.105,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.95 * k),
            color.withValues(alpha: 0.85 * k),
            color.withValues(alpha: 0.12 * k),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.105)),
    );
  }

  void _classic(Canvas canvas, Offset c, double r, double a, double k) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.65 * k)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    canvas.drawCircle(c, r * 0.39, p);
    canvas.drawCircle(c, r * 0.29, p);
    canvas.drawLine(Offset(c.dx - r * 0.48, c.dy),
        Offset(c.dx + r * 0.48, c.dy), p);
    canvas.drawLine(Offset(c.dx, c.dy - r * 0.48),
        Offset(c.dx, c.dy + r * 0.48), p);

    for (var i = 0; i < 4; i++) {
      final t = a + i * math.pi / 2;
      final point = Offset(c.dx + math.cos(t) * r * 0.39,
          c.dy + math.sin(t) * r * 0.39);
      canvas.drawCircle(point, 4, Paint()..color = color);
    }
    _ticks(canvas, c, r, -a * 0.2, k, 48);
  }

  void _cyberpunk(Canvas canvas, Offset c, double r, double a, double k) {
    for (var ring = 0; ring < 3; ring++) {
      final path = Path();
      final rr = r * (0.25 + ring * 0.105);
      for (var i = 0; i < 6; i++) {
        final t = a * (ring.isEven ? 1 : -1) + i * math.pi / 3;
        final point = Offset(c.dx + math.cos(t) * rr,
            c.dy + math.sin(t) * rr);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: k)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    _nodes(canvas, c, r * 0.43, a, 6, k);
  }

  void _holographic(Canvas canvas, Offset c, double r, double a, double k) {
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a * (i.isEven ? 1 : -1) + i * 0.3);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: r * (0.55 + i * 0.06),
          height: r * (0.23 + i * 0.025),
        ),
        Paint()
          ..color = color.withValues(alpha: k * 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, r * 0.37, Paint()
      ..color = color.withValues(alpha: 0.4 * k)
      ..style = PaintingStyle.stroke);
  }

  void _scanner(Canvas canvas, Offset c, double r, double a, double k) {
    final p = Paint()
      ..color = color.withValues(alpha: k)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final rr = r * 0.42;
    for (var i = 0; i < 4; i++) {
      final t = i * math.pi / 2;
      canvas.save();
      canvas.translate(c.dx + math.cos(t) * rr,
          c.dy + math.sin(t) * rr);
      canvas.rotate(t + math.pi / 2);
      canvas.drawLine(Offset(-r * 0.12, 0), Offset(r * 0.12, 0), p);
      canvas.drawLine(Offset(-r * 0.12, 0), Offset(-r * 0.12, r * 0.1), p);
      canvas.restore();
    }
    final scanY = c.dy + math.sin(a) * r * 0.3;
    canvas.drawLine(Offset(c.dx - r * 0.34, scanY),
        Offset(c.dx + r * 0.34, scanY),
        Paint()..color = color.withValues(alpha: k * 0.75)..strokeWidth = 2);
    canvas.drawCircle(c, r * 0.3, p);
  }

  void _tactical(Canvas canvas, Offset c, double r, double a, double k) {
    _ticks(canvas, c, r, a, k, 36);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * (0.22 + i * 0.09)),
        a * (i.isEven ? 1 : -1) + i,
        math.pi * 0.75,
        false,
        Paint()
          ..color = color.withValues(alpha: k)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0 - i,
      );
    }
    _nodes(canvas, c, r * 0.43, -a, 4, k);
  }

  void _glass(Canvas canvas, Offset c, double r, double a, double k) {
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        c,
        r * (0.17 + i * 0.09),
        Paint()
          ..color = color.withValues(alpha: k * (0.25 + i * 0.12))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.43),
      a,
      math.pi * 1.4,
      false,
      Paint()
        ..color = color.withValues(alpha: k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  void _orbital(Canvas canvas, Offset c, double r, double a, double k) {
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a * (i.isEven ? 1 : -1) + i * math.pi / 3);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 0.88,
          height: r * (0.25 + i * 0.08),
        ),
        Paint()
          ..color = color.withValues(alpha: k * 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
      canvas.restore();
    }
    _nodes(canvas, c, r * 0.43, a, 3, k);
  }

  void _neural(Canvas canvas, Offset c, double r, double a, double k) {
    final points = <Offset>[];
    for (var i = 0; i < 12; i++) {
      final t = a + i * math.pi / 6;
      points.add(Offset(c.dx + math.cos(t) * r * 0.38,
          c.dy + math.sin(t) * r * 0.38));
    }
    final p = Paint()
      ..color = color.withValues(alpha: 0.5 * k)
      ..strokeWidth = 1.3;
    for (var i = 0; i < points.length; i++) {
      canvas.drawLine(points[i], points[(i + 3) % points.length], p);
      canvas.drawCircle(points[i], 3, Paint()..color = color);
    }
    canvas.drawCircle(c, r * 0.23, Paint()
      ..color = color.withValues(alpha: 0.5 * k)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  void _stark(Canvas canvas, Offset c, double r, double a, double k) {
    final p = Paint()
      ..color = color.withValues(alpha: k)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(c, r * 0.42, p);
    canvas.drawCircle(c, r * 0.34, p..strokeWidth = 1);
    for (var i = 0; i < 8; i++) {
      final t = a + i * math.pi / 4;
      final start = Offset(c.dx + math.cos(t) * r * 0.25,
          c.dy + math.sin(t) * r * 0.25);
      final end = Offset(c.dx + math.cos(t) * r * 0.44,
          c.dy + math.sin(t) * r * 0.44);
      canvas.drawLine(start, end, p);
    }
    _ticks(canvas, c, r, -a, k, 64);
  }

  void _ticks(Canvas canvas, Offset c, double r, double a,
      double k, int count) {
    for (var i = 0; i < count; i++) {
      final t = i * math.pi * 2 / count + a;
      final major = i % 6 == 0;
      final inner = r * (major ? 0.39 : 0.415);
      final outer = r * 0.45;
      canvas.drawLine(
        Offset(c.dx + math.cos(t) * inner, c.dy + math.sin(t) * inner),
        Offset(c.dx + math.cos(t) * outer, c.dy + math.sin(t) * outer),
        Paint()
          ..color = color.withValues(
              alpha: (major ? 0.85 : 0.3) * k)
          ..strokeWidth = major ? 2 : 0.8,
      );
    }
  }

  void _nodes(Canvas canvas, Offset c, double radius,
      double a, int count, double k) {
    for (var i = 0; i < count; i++) {
      final t = a + i * math.pi * 2 / count;
      final point = Offset(c.dx + math.cos(t) * radius,
          c.dy + math.sin(t) * radius);
      canvas.drawCircle(point, 5, Paint()
        ..color = color.withValues(alpha: 0.25 * k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(point, 2.2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _HudPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.phase != phase ||
        oldDelegate.themeIndex != themeIndex;
  }
}
