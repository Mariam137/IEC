import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../providers/app_state_provider.dart';

/// Splash screen with an animated logo mark and looping rewind/replay
/// indicator. Navigates to onboarding or home after ~1.5 seconds depending
/// on whether onboarding has already been completed.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    Future.delayed(const Duration(milliseconds: 1500), _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final settings = ref.read(appSettingsProvider);
    if (settings.onboardingCompleted) {
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.onboarding);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _RewindLoopPainter(
                      progress: _controller.value,
                      colors: colors,
                    ),
                    child: child,
                  );
                },
                child: Center(
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      gradient: colors.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: colors.primaryAccent.withValues(alpha: 0.5),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text('StageLoop', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Train the moment that breaks your confidence.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: colors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RewindLoopPainter extends CustomPainter {
  _RewindLoopPainter({required this.progress, required this.colors});

  final double progress;
  final dynamic colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 4;

    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = (colors.border as Color);
    canvas.drawCircle(center, radius, basePaint);

    final sweep = 2 * 3.14159265 * 0.65;
    final startAngle = -3.14159265 / 2 + (progress * 2 * 3.14159265);

    final gradientPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = (colors.primaryGradient as LinearGradient).createShader(
        Rect.fromCircle(center: center, radius: radius),
      );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweep,
      false,
      gradientPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RewindLoopPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
