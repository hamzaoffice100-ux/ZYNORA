import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class HolographicAvatarWidget extends StatefulWidget {
  final String phase;
  final double size;

  const HolographicAvatarWidget({
    super.key,
    required this.phase,
    this.size = 220,
  });

  @override
  State<HolographicAvatarWidget> createState() =>
      _HolographicAvatarWidgetState();
}

class _HolographicAvatarWidgetState extends State<HolographicAvatarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Color get _color {
    switch (widget.phase.toLowerCase()) {
      case 'listening':
        return const Color(0xFF00E5FF);
      case 'processing':
        return const Color(0xFF448AFF);
      case 'speaking':
        return const Color(0xFF00E676);
      case 'error':
        return const Color(0xFFFF5252);
      default:
        return JarvisColors.neonCyan;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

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
    return SizedBox(
      width: widget.size,
      height: widget.size * 0.98,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          painter: _RealisticFacePainter(
            progress: _controller.value,
            color: _color,
          ),
        ),
      ),
    );
  }
}

class _RealisticFacePainter extends CustomPainter {
  final double progress;
  final Color color;

  _RealisticFacePainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 240, size.height / 235);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    final glow = Paint()
      ..color = color.withValues(alpha: 0.17)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
    canvas.drawCircle(const Offset(0, -5), 91, glow);

    final ringPaint = Paint()
      ..color = color.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(const Offset(0, -5), 108, ringPaint);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, -5), radius: 108),
      progress * math.pi * 2,
      math.pi * 0.65,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, -5), radius: 99),
      -progress * math.pi * 2,
      math.pi * 0.32,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Neck and shoulders
    final shoulders = Path()
      ..moveTo(-75, 103)
      ..quadraticBezierTo(-66, 75, -32, 69)
      ..lineTo(-22, 53)
      ..lineTo(22, 53)
      ..lineTo(32, 69)
      ..quadraticBezierTo(66, 75, 75, 103)
      ..close();

    canvas.drawPath(
      shoulders,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF071522),
            Color(0xFF31536A),
            Color(0xFF091725),
          ],
          stops: [0, 0.48, 1],
        ).createShader(const Rect.fromLTRB(-75, 53, 75, 103)),
    );

    canvas.drawPath(
      shoulders,
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Ears
    for (final side in [-1.0, 1.0]) {
      final ear = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(side * 47, -5),
          width: 15,
          height: 36,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        ear,
        Paint()..color = const Color(0xFF18364B),
      );
      canvas.drawRRect(
        ear,
        Paint()
          ..color = color.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }

    // Three-dimensional face silhouette
    final face = Path()
      ..moveTo(-43, -48)
      ..quadraticBezierTo(-39, -83, 0, -82)
      ..quadraticBezierTo(39, -83, 43, -48)
      ..lineTo(39, 20)
      ..quadraticBezierTo(34, 65, 0, 76)
      ..quadraticBezierTo(-34, 65, -39, 20)
      ..close();

    const faceRect = Rect.fromLTRB(-45, -83, 45, 76);

    canvas.drawPath(
      face,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8BA6B8),
            Color(0xFF29465D),
            Color(0xFF10283D),
            Color(0xFF52758A),
          ],
          stops: [0, 0.28, 0.70, 1],
        ).createShader(faceRect),
    );

    canvas.drawPath(
      face,
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Forehead highlights
    final highlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      const Offset(-20, -66),
      const Offset(18, -66),
      highlight,
    );

    // Brow contours
    final brow = Paint()
      ..color = const Color(0xFF071827)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(const Offset(-30, -30), const Offset(-11, -33), brow);
    canvas.drawLine(const Offset(11, -33), const Offset(30, -30), brow);

    // Glowing eyes
    for (final x in [-20.0, 20.0]) {
      final eyeRect = Rect.fromCenter(
        center: Offset(x, -19),
        width: 19,
        height: 8,
      );

      canvas.drawOval(
        eyeRect.inflate(6),
        Paint()
          ..color = color.withValues(alpha: 0.42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );

      canvas.drawOval(
        eyeRect,
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.white, color, color.withValues(alpha: 0.7)],
          ).createShader(eyeRect),
      );
    }

    // Nose bridge and nose
    final nose = Path()
      ..moveTo(0, -12)
      ..lineTo(-5, 15)
      ..quadraticBezierTo(0, 20, 6, 15);
    canvas.drawPath(
      nose,
      Paint()
        ..color = const Color(0xFFB4D6E5).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Cheek contours
    final contour = Paint()
      ..color = color.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawArc(
      const Rect.fromLTRB(-36, -2, -8, 35),
      0.3,
      1.6,
      false,
      contour,
    );
    canvas.drawArc(
      const Rect.fromLTRB(8, -2, 36, 35),
      1.2,
      1.6,
      false,
      contour,
    );

    // Mouth
    final mouth = Path()
      ..moveTo(-13, 38)
      ..quadraticBezierTo(0, 44, 13, 38);
    canvas.drawPath(
      mouth,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Animated holographic scan
    final scanY = -72 + progress * 142;
    canvas.drawLine(
      Offset(-34, scanY),
      Offset(34, scanY),
      Paint()
        ..color = color.withValues(alpha: 0.72)
        ..strokeWidth = 1.5,
    );

    // Side holographic interface details
    for (final side in [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(side * 57, -42),
        Offset(side * 70, -42),
        ringPaint,
      );
      canvas.drawCircle(
        Offset(side * 72, -42),
        2.5,
        Paint()..color = color,
      );
      canvas.drawLine(
        Offset(side * 57, 30),
        Offset(side * 69, 30),
        ringPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RealisticFacePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
