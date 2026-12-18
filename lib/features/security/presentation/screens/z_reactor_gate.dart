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
    final center = Offset(size.width / 2, size.height / 2);
    final rings = [
      (radius: 137.0, width: 2.5, opacity: 0.75),
      (radius: 119.0, width: 4.0, opacity: 0.55),
      (radius: 99.0, width: 2.0, opacity: 0.85),
    ];

    for (var i = 0; i < rings.length; i++) {
      final ring = rings[i];
      final rect = Rect.fromCircle(center: center, radius: ring.radius);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring.width
        ..strokeCap = StrokeCap.round
        ..color = JarvisColors.neonCyan.withValues(alpha: ring.opacity);

      canvas.drawArc(
        rect,
        progress * 2 * math.pi + i * 1.2,
        math.pi * 1.55,
        false,
        paint,
      );

      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring.width + 7
        ..color = JarvisColors.neonBlue.withValues(alpha: 0.07);

      canvas.drawArc(
        rect,
        progress * 2 * math.pi + i * 1.2,
        math.pi * 1.55,
        false,
        glow,
      );
    }

    final centerGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = JarvisColors.neonCyan.withValues(alpha: 0.2);

    canvas.drawCircle(center, 82, centerGlow);
  }

  @override
  bool shouldRepaint(covariant _ReactorPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
