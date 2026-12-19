import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../modules/presentation/screens/module_hub_screen.dart';

class ZReactorGate extends StatefulWidget {
  const ZReactorGate({super.key});

  @override
  State<ZReactorGate> createState() => _ZReactorGateState();
}

class _ZReactorGateState extends State<ZReactorGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _activateReactor() async {
    if (_busy) return;

    setState(() => _busy = true);

    final protected =
        await Injector.securityPreferences.readBiometricEnabled();

    if (!mounted) return;

    if (protected == null) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Security settings unavailable. ZYNORA remains locked.'),
        ),
      );
      return;
    }

    if (protected) {
      final authenticated =
          await Injector.biometricService.authenticate();

      if (!mounted) return;

      if (!authenticated) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Authentication failed. ZYNORA remains locked.'),
          ),
        );
        return;
      }
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const ModuleHubScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030812),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              const Text(
                'Z Y N O R A',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 8,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'REACTOR CORE',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 35),
              GestureDetector(
                onTap: _busy ? null : _activateReactor,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return SizedBox(
                      width: 290,
                      height: 290,
                      child: CustomPaint(
                        painter: _ReactorPainter(_controller.value),
                        child: Center(
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF071A2B),
                              border: Border.all(
                                color: JarvisColors.neonCyan,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: JarvisColors.neonCyan.withValues(
                                    alpha: 0.45,
                                  ),
                                  blurRadius: 35,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Text(
                                'Z',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 68,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(
                                      color: JarvisColors.neonCyan,
                                      blurRadius: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 38),
              Text(
                _busy ? 'VERIFYING ACCESS...' : 'TOUCH Z TO ACTIVATE',
                style: const TextStyle(
                  color: JarvisColors.neonCyan,
                  fontSize: 12,
                  letterSpacing: 3,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'ZYNORA INTELLIGENCE SYSTEM',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 10,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(bottom: 22),
                child: Text(
                  'SECURE • INTELLIGENT • READY',
                  style: TextStyle(
                    color: Colors.white30,
                    fontSize: 9,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _ReactorPainter extends CustomPainter {
  _ReactorPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final pulse = 0.5 + 0.5 * math.sin(progress * math.pi * 2);
    final cyan = JarvisColors.neonCyan;
    final blue = JarvisColors.neonBlue;

    final glow = Paint()
      ..color = cyan.withValues(alpha: 0.035 + pulse * 0.035)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 32);
    canvas.drawCircle(c, 112 + pulse * 9, glow);

    final rings = [
      (r: 139.0, w: 1.5, a: 0.45, speed: -1.0),
      (r: 126.0, w: 3.0, a: 0.8, speed: 1.0),
      (r: 111.0, w: 1.2, a: 0.55, speed: -0.7),
      (r: 96.0, w: 2.5, a: 0.85, speed: 0.8),
      (r: 82.0, w: 1.2, a: 0.45, speed: -1.2),
      (r: 72.0, w: 2.0, a: 0.65, speed: 1.3),
      (r: 58.0, w: 1.0, a: 0.4, speed: -0.9),
    ];

    for (var i = 0; i < rings.length; i++) {
      final ring = rings[i];
      final rect = Rect.fromCircle(center: c, radius: ring.r);
      final base = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring.w
        ..color = cyan.withValues(alpha: 0.12);
      canvas.drawCircle(c, ring.r, base);

      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = ring.w + (i.isEven ? 1.0 : 0.0)
        ..color = (i.isEven ? cyan : blue).withValues(alpha: ring.a);
      final angle = progress * math.pi * 2 * ring.speed + i * 0.8;
      canvas.drawArc(rect, angle, math.pi * (0.55 + (i % 3) * 0.22), false, arc);
      canvas.drawArc(rect, angle + math.pi, math.pi * 0.16, false, arc);
    }

    final ticks = Paint()
      ..color = cyan.withValues(alpha: 0.55)
      ..strokeWidth = 1.5;
    for (var i = 0; i < 48; i++) {
      final angle = i * math.pi * 2 / 48;
      final inner = 143.0;
      final outer = i % 4 == 0 ? 151.0 : 146.0;
      canvas.drawLine(
        c + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        c + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        ticks,
      );
    }

    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 12; i++) {
      final angle = progress * math.pi * 2 + i * math.pi / 6;
      final radius = 119.0 + 5 * math.sin(progress * math.pi * 4 + i);
      particlePaint.color = cyan.withValues(alpha: 0.45 + pulse * 0.45);
      canvas.drawCircle(
        c + Offset(math.cos(angle) * radius, math.sin(angle) * radius),
        i % 3 == 0 ? 3.0 : 1.8,
        particlePaint,
      );
    }

    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = cyan.withValues(alpha: 0.3 + pulse * 0.3);
    canvas.drawCircle(c, 48 + pulse * 3, core);
    canvas.drawCircle(c, 42, core..color = blue.withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(covariant _ReactorPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
