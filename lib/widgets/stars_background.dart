import 'dart:math';

// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class StarsBackground extends StatefulWidget {
  final Widget child;

  const StarsBackground({super.key, required this.child});

  @override
  State<StarsBackground> createState() => _StarsBackgroundState();
}

class _StarsBackgroundState extends State<StarsBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Star> _stars;
  final Random _random = Random(42);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _stars = List.generate(60, (i) {
      return Star(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        size: _random.nextDouble() * 2.5 + 0.5,
        opacity: _random.nextDouble() * 0.6 + 0.2,
        twinkleOffset: _random.nextDouble(),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: StarsPainter(
                stars: _stars,
                animValue: _controller.value,
              ),
              size: Size.infinite,
            );
          },
        ),
        widget.child,
      ],
    );
  }
}

class Star {
  final double x, y, size, opacity, twinkleOffset;
  const Star({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
    required this.twinkleOffset,
  });
}

class StarsPainter extends CustomPainter {
  final List<Star> stars;
  final double animValue;

  const StarsPainter({required this.stars, required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    for (final star in stars) {
      final twinkle = (sin((animValue + star.twinkleOffset) * pi) * 0.4 + 0.6);
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: star.opacity * twinkle)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(StarsPainter old) => old.animValue != animValue;
}
