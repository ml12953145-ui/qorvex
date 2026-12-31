import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'art.dart';
import 'config.dart';

/// 0 = none, -1 = the user's picture, 1.. = these gradients.
const gradients = <List<Color>>[
  [Color(0xFF2B0A57), Color(0xFF07051A)],
  [Color(0xFF0B3D91), Color(0xFF020617)],
  [Color(0xFF7A5200), Color(0xFF120B02)],
  [Color(0xFFB0306A), Color(0xFF1B1040)],
  [Color(0xFF00695C), Color(0xFF021B1A)],
  [Color(0xFFFF7A45), Color(0xFF3B1053)],
  [Color(0xFF06283D), Color(0xFF000000)],
  [Color(0xFF5C6B8A), Color(0xFF1A2233)],
  [Color(0xFF2E2E36), Color(0xFF0B0B0E)],
  [Color(0xFF1A0F3D), Color(0xFF000008)],
  [Color(0xFF9AA2B1), Color(0xFF596070)],
];

LinearGradient gradientOf(List<Color> colors) => LinearGradient(
    begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors);

const wallAnims = [
  'بدون حركة', 'الموجة الحية', 'التنفس', 'الانجراف',
  'نبض الضوء', 'النجوم المتساقطة', 'الدوران الحالم',
];

class Wallpaper extends StatefulWidget {
  const Wallpaper({super.key, required this.child, this.fallback});
  final Widget child;
  final List<Color>? fallback;
  @override
  State<Wallpaper> createState() => _WallpaperState();
}

class _WallpaperState extends State<Wallpaper>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(seconds: 8))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Widget moving(Widget back) {
    final kind = launcher.wallAnim;
    if (kind == 0) return back;
    return AnimatedBuilder(
      animation: c,
      builder: (_, child) {
        final t = c.value * 2 * pi;
        final s = sin(t), speed = launcher.wallSpeed;
        final m = Matrix4.identity();
        switch (kind) {
          case 1:
            m.multiply(Matrix4.skewX(s * .06 * speed));
            m.multiply(Matrix4.translationValues(0, s * 14 * speed, 0));
          case 2:
            final z = 1.08 + s * .05 * speed;
            m.multiply(Matrix4.diagonal3Values(z, z, 1));
          case 3:
            m.multiply(Matrix4.translationValues(s * 26 * speed, cos(t) * 12, 0));
          case 6:
            m.rotateZ(s * .035 * speed);
          default:
            break;
        }
        return Stack(fit: StackFit.expand, children: [
          Transform(
            alignment: Alignment.center,
            transform: m,
            child: Transform.scale(scale: 1.18, child: child),
          ),
          if (kind == 4)
            ColoredBox(
                color: Colors.white
                    .withAlpha(((s + 1) / 2 * 26 * speed).round())),
          if (kind == 5) CustomPaint(painter: _Stars(c.value)),
        ]);
      },
      child: back,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: launcher,
        builder: (_, __) {
          final w = launcher.wallpaper;
          Widget back = const SizedBox();
          if (w == -1) {
            back = Image.file(File(launcher.wallPath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox());
            if (launcher.blur > 0) {
              back = ImageFiltered(
                  imageFilter: ImageFilter.blur(
                      sigmaX: launcher.blur,
                      sigmaY: launcher.blur,
                      tileMode: TileMode.clamp),
                  child: back);
            }
          } else if (w >= 12) {
            back = CustomPaint(painter: ArtPainter(w - 12), size: Size.infinite);
          } else {
            final colors = w > 0 ? gradients[w - 1] : widget.fallback;
            if (colors != null) {
              back = DecoratedBox(
                  decoration: BoxDecoration(gradient: gradientOf(colors)));
            }
          }
          return Stack(fit: StackFit.expand, children: [
            moving(back),
            if (w != 0)
              ColoredBox(
                  color: Colors.black.withAlpha((launcher.dim * 255).round())),
            widget.child,
          ]);
        },
      );
}

class _Stars extends CustomPainter {
  _Stars(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white70;
    for (var i = 0; i < 42; i++) {
      final x = (i * 97 % 100) / 100 * size.width;
      final y = ((i * 57 % 100) / 100 + t * (0.4 + i % 5 * .18)) % 1 * size.height;
      canvas.drawCircle(Offset(x, y), 1 + i % 3 * .7, paint);
    }
  }

  @override
  bool shouldRepaint(_Stars old) => old.t != t;
}
