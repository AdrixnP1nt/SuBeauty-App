import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AnimatedBackground extends StatefulWidget {
  final Widget child;
  const AnimatedBackground({super.key, required this.child});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bgDeep,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(
              painter: _AmbientSalonPainter(progress: _ctrl.value),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AmbientSalonPainter extends CustomPainter {
  final double progress;
  const _AmbientSalonPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final angle = progress * pi * 2;
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF191512),
          Color(0xFF14110F),
          Color(0xFF1B1612),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    final glowA = Offset(
      size.width * (0.22 + 0.18 * sin(angle)),
      size.height * (0.18 + 0.12 * cos(angle * 0.85)),
    );
    _drawOrb(
      canvas,
      glowA,
      size.shortestSide * 0.95,
      const Color(0xFFB8925A).withAlpha(38),
      const Color(0xFF5A4228).withAlpha(14),
    );

    final glowB = Offset(
      size.width * (0.82 + 0.14 * cos(angle + 1.4)),
      size.height * (0.72 + 0.14 * sin(angle * 0.9 + 0.6)),
    );
    _drawOrb(
      canvas,
      glowB,
      size.shortestSide * 1.05,
      const Color(0xFF8C693D).withAlpha(34),
      const Color(0xFF2D241C).withAlpha(10),
    );

    final glowC = Offset(
      size.width * (0.52 + 0.22 * sin(angle * 0.5 + 2.4)),
      size.height * (0.48 + 0.16 * cos(angle * 0.6 + 1.2)),
    );
    _drawOrb(
      canvas,
      glowC,
      size.shortestSide * 0.72,
      const Color(0xFF3E332A).withAlpha(45),
      Colors.transparent,
    );

    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFFB8925A).withAlpha(18);

    for (var i = 0; i < 3; i++) {
      final path = Path();
      final baseY = size.height * (0.26 + i * 0.24);
      final amp = 18.0 + i * 8.0;
      final phase = angle + i * 1.7;
      path.moveTo(0, baseY);
      for (var x = 0.0; x <= size.width; x += size.width / 16) {
        final norm = x / size.width;
        final y = baseY + sin(norm * pi * 2 + phase) * amp;
        path.lineTo(x, y);
      }
      canvas.drawPath(path, wavePaint);
    }
  }

  void _drawOrb(
    Canvas canvas,
    Offset center,
    double radius,
    Color inner,
    Color mid,
  ) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [inner, mid, Colors.transparent],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientSalonPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
