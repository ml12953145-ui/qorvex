import 'package:flutter/material.dart';

/// The opening wordmark: emblem, QORVEX, LAUNCHER, CREATIVITY.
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
            Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7B3FF2), Color(0xFF1D5BFF)]),
                boxShadow: const [BoxShadow(color: Color(0x887B3FF2), blurRadius: 40)],
              ),
              child: const Text('Q',
                  style: TextStyle(fontSize: 76, fontWeight: FontWeight.w900)),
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
