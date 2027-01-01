import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'art.dart';
import 'config.dart';
import 'home_options.dart';

/// 0 = none, -1 = the user's picture, 1.. = these gradients.
/// 100..105 = iPhone black walls, 106..111 = Android 18 walls.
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

const _studioHues = [265.0, 210.0, 330.0, 150.0, 25.0, 45.0];

Widget wallPreview(int w) =>
    CustomPaint(painter: _StudioWall(w), size: Size.infinite);

class _StudioWall extends CustomPainter {
  _StudioWall(this.w);
  final int w;
  @override
  void paint(Canvas canvas, Size size) {
    final iphone = w < 106;
    final hue = _studioHues[(w - 100) % 6];
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = iphone
              ? Colors.black
              : HSLColor.fromAHSL(1, hue, .65, .32).toColor());
    void glow(Offset c, double r, double h, double a) {
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              HSLColor.fromAHSL(a, h % 360, .95, .6).toColor(),
              Colors.transparent,
            ]).createShader(Rect.fromCircle(center: c, radius: r)));
    }

    if (iphone) {
      glow(Offset(size.width / 2, size.height * .42), size.width * .75, hue, .95);
      glow(Offset(size.width / 2, size.height * .42), size.width * .38, hue + 40, .8);
    } else {
      glow(Offset(size.width * .2, size.height * .2), size.width * .8, hue, .9);
      glow(Offset(size.width * .85, size.height * .55), size.width * .75, hue + 70, .85);
      glow(Offset(size.width * .35, size.height * .9), size.width * .8, hue + 140, .8);
    }
  }

  @override
  bool shouldRepaint(_StudioWall old) => old.w != w;
}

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

  int get kind {
    if (!opts.b('wallScroll')) return launcher.wallAnim;
    return switch (opts.n('wallMove', 1)) {
      1 => 3,
      2 => 2,
      3 => 1,
      4 => 5,
      _ => 0,
    };
  }

  double get speed => opts.b('wallScroll')
      ? opts.d('wallPower', 1).clamp(0.0, 1.0) * 1.6
      : launcher.wallSpeed;

  Widget moving(Widget back) {
    final k = kind;
    if (k == 0) return back;
    return AnimatedBuilder(
      animation: c,
      builder: (_, child) {
        final t = c.value * 2 * pi;
        final s = sin(t);
        final m = Matrix4.identity();
        switch (k) {
          case 1:
            m.multiply(Matrix4.skewX(s * .06 * speed));
            m.multiply(Matrix4.translationValues(0, s * 14 * speed, 0));
          case 2:
            final z = 1.08 + s * .05 * speed;
            m.multiply(Matrix4.diagonal3Values(z, z, 1));
          case 3:
            m.multiply(
                Matrix4.translationValues(s * 26 * speed, cos(t) * 12, 0));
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
          if (opts.b('wallScroll') && opts.n('wallMove', 1) == 2)
            ColoredBox(
                color: hueColor(260 + 70 * (s + 1) / 2, .8, .45)
                    .withAlpha((46 * speed).round().clamp(0, 90))),
          if (opts.b('wallScroll') && opts.n('wallMove', 1) == 3)
            ColoredBox(
                color: hueColor(c.value * 360, .85, .45)
                    .withAlpha((40 * speed).round().clamp(0, 80))),
          if (k == 4)
            ColoredBox(
                color: Colors.white
                    .withAlpha(((s + 1) / 2 * 26 * speed).round())),
          if (k == 5) CustomPaint(painter: _Stars(c.value)),
        ]);
      },
      child: back,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([launcher, opts]),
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
          } else if (w >= 100) {
            back = wallPreview(w);
          } else if (w >= 12) {
            back = CustomPaint(painter: ArtPainter(w - 12), size: Size.infinite);
          } else {
            final colors = w > 0
                ? gradients[w - 1]
                : widget.fallback ??
                    (opts.b('wallScroll')
                        ? const [Color(0xFF3B1D6E), Color(0xFF0B0B12)]
                        : null);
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
