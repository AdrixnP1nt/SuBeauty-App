import 'dart:math';
import 'package:flutter/material.dart';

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
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = _ctrl.value;
        // Centro del gradiente se mueve en un arco
        final cx = sin(t * pi * 2) * 0.6;
        final cy = cos(t * pi * 2) * 0.5;
        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(cx, cy),
              radius: 1.2,
              colors: const [
                Color(0xFFD4A66A), // dorado cálido
                Color(0xFFF7F3EE), // cream
                Color(0xFFE8DDD0), // cream oscuro
                Color(0xFF2A2521), // carbon
              ],
              stops: const [0.0, 0.35, 0.65, 1.0],
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
