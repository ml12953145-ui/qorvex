import 'dart:math';
import 'package:flutter/material.dart';

/// The opening wordmark: Q emblem, QORVEX, LAUNCHER, CREATIVITY.
class Brand extends StatelessWidget {
  const Brand({super.key});

  static const colors = [Color(0xFFFFFFFF), Color(0xFFB794FF), Color(0xFF6EA8FF)];

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 30 * (1 - t)), child: child)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(children: [
            SizedBox(
              width: 150,
              height: 150,
              child: CustomPaint(painter: _Emblem()),
            ),
            const SizedBox(height: 28),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => const LinearGradient(colors: colors).createShader(r),
              child: const Text('QORVEX',
                  style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, letterSpacing: 8)),
            ),
            const Text('LAUNCHER',
                style: TextStyle(fontSize: 18, letterSpacing: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 16),
            Container(width: 60, height: 2, color: const Color(0x66FFFFFF)),
            const SizedBox(height: 16),
            const Text('C R E A T I V I T Y',
                style: TextStyle(fontSize: 13, color: Color(0xFFB794FF))),
          ]),
        ),
      );
}

/// A Q drawn as one ring with a cut tail and a dot in the middle.
class _Emblem extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width * .38;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .11
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB794FF), Color(0xFF7B3FF2), Color(0xFF1D5BFF)],
      ).createShader(rect);

    // The ring, open at the bottom right where the tail leaves.
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius),
        pi * .28, pi * 1.72, false, paint);

    // The tail of the Q.
    final tail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .11
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF1D5BFF);
    canvas.drawLine(center + Offset(radius * .45, radius * .45),
        center + Offset(radius * 1.05, radius * 1.05), tail);

    // The dot in the middle.
    canvas.drawCircle(
        center,
        size.width * .07,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFF6EA8FF)],
          ).createShader(rect));
  }

  @override
  bool shouldRepaint(_Emblem old) => false;
}
