import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'art.dart';
import 'config.dart';
import 'home_options.dart';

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

Widget wallPreview(int w) =>
    CustomPaint(painter: _StudioWall(w), size: Size.infinite);

class _StudioWall extends CustomPainter {
  _StudioWall(this.w);
  final int w;

  void city(Canvas canvas, Size size, Color sky, Color far, Color near, Color light) {
    canvas.drawRect(Offset.zero & size, Paint()..color = sky);
    for (var i = 0; i < 60; i++) {
      canvas.drawCircle(
          Offset((i * 73 % 100) / 100 * size.width,
              (i * 37 % 45) / 100 * size.height),
          1.1, Paint()..color = Colors.white.withAlpha(140));
    }
    canvas.drawCircle(Offset(size.width * .78, size.height * .16),
        size.width * .07, Paint()..color = Colors.white.withAlpha(220));
    void row(double base, double maxH, Color col, int seed) {
      var x = -10.0;
      var i = seed;
      while (x < size.width) {
        final bw = size.width * (.07 + (i * 29 % 10) / 130);
        final bh = size.height * maxH * (.45 + (i * 41 % 55) / 100);
        canvas.drawRect(Rect.fromLTWH(x, base - bh, bw, bh), Paint()..color = col);
        for (var wy = base - bh + 8; wy < base - 10; wy += 13) {
          for (var wx = x + 5; wx < x + bw - 5; wx += 10) {
            if ((wx.toInt() * 7 + wy.toInt() * 13 + i) % 4 == 0) {
              canvas.drawRect(Rect.fromLTWH(wx, wy, 3.5, 5),
                  Paint()..color = light.withAlpha(200));
            }
          }
        }
        x += bw + 3;
        i++;
      }
    }
    row(size.height * .82, .42, far, 3);
    row(size.height, .55, near, 11);
  }

  void dunes(Canvas canvas, Size size, Color top, Color mid, Color low) {
    canvas.drawRect(Offset.zero & size,
        Paint()..shader = LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [top, Colors.black]).createShader(Offset.zero & size));
    void dune(double y, double amp, Color col, double phase) {
      final p = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 8) {
        p.lineTo(x, size.height * y + sin(x / size.width * pi * 1.6 + phase) * size.height * amp);
      }
      p.lineTo(size.width, size.height);
      p.close();
      canvas.drawPath(p, Paint()..color = col);
    }
    dune(.52, .07, mid.withAlpha(120), 0);
    dune(.66, .08, mid, 2);
    dune(.82, .06, low, 4);
  }

  void abstract(Canvas canvas, Size size, Color a, Color b) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(size.width * .85, size.height * .18),
        size.width * .55, Paint()..color = a);
    canvas.drawCircle(Offset(size.width * .1, size.height * .55),
        size.width * .42, Paint()..color = b);
    final p = Path()
      ..moveTo(0, size.height * .78)
      ..quadraticBezierTo(size.width * .5, size.height * .55,
          size.width, size.height * .85)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = a.withAlpha(180));
    canvas.drawCircle(Offset(size.width * .68, size.height * .62),
        size.width * .16, Paint()..color = Colors.black);
  }

  void arch(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black);
    final colors = [0xFF7C3AED, 0xFF2563EB, 0xFF06B6D4, 0xFF22C55E, 0xFFFACC15, 0xFFF97316, 0xFFEF4444];
    final center = Offset(size.width / 2, size.height * .62);
    for (var i = 0; i < colors.length; i++) {
      canvas.drawArc(
          Rect.fromCircle(center: center, radius: size.width * (.52 - i * .055)),
          pi, pi, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .05
            ..color = Color(colors[i]));
    }
    canvas.drawRect(Rect.fromLTWH(0, size.height * .62, size.width, size.height * .38),
        Paint()..color = Colors.black);
  }

  @override
  void paint(Canvas canvas, Size size) {
    switch (w) {
      case 100:
        city(canvas, size, Colors.black, const Color(0xFF1A1A22),
            Colors.black, const Color(0xFFFFD98A));
      case 101:
        dunes(canvas, size, const Color(0xFF2A2A30),
            const Color(0xFF17171C), Colors.black);
      case 102:
        abstract(canvas, size, const Color(0xFFD90429), const Color(0xFF6A040F));
      case 103:
        arch(canvas, size);
      case 104:
        dunes(canvas, size, const Color(0xFF3B1D6E),
            const Color(0xFF241047), const Color(0xFF0B0618));
      case 105:
        city(canvas, size, const Color(0xFF0B1026), const Color(0xFF1E2A52),
            const Color(0xFF05070F), const Color(0xFF9AD1FF));
      case 106:
        abstract(canvas, size, const Color(0xFF7C3AED), const Color(0xFF2563EB));
      case 107:
        dunes(canvas, size, const Color(0xFF7A3B12),
            const Color(0xFF4A2208), const Color(0xFF170B02));
      case 108:
        city(canvas, size, const Color(0xFF160A2E), const Color(0xFF2E1A52),
            const Color(0xFF08040F), const Color(0xFFFF9AD5));
      case 109:
        abstract(canvas, size, const Color(0xFF06B6D4), const Color(0xFF22C55E));
      case 110:
        dunes(canvas, size, const Color(0xFF0F3D3E),
            const Color(0xFF082426), const Color(0xFF020A0A));
      default:
        abstract(canvas, size, const Color(0xFFF97316), const Color(0xFFEC4899));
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

class WallpaperSettingsPage extends StatelessWidget {
  const WallpaperSettingsPage({super.key});

  Widget tile(int w, Widget preview) {
    final selected = launcher.wallpaper == w;
    return InkWell(
      onTap: () => launcher.change(() => launcher.wallpaper = w),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: selected ? Colors.white : Colors.white24,
              width: selected ? 3 : 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(fit: StackFit.expand, children: [
            preview,
            if (selected)
              const Align(
                alignment: Alignment.bottomCenter,
                child: Icon(Icons.check_circle, color: Colors.white),
              ),
          ]),
        ),
      ),
    );
  }

  Widget title(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      );

  Widget grid(List<Widget> children) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .55,
        children: children,
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الخلفية')),
        body: ListenableBuilder(
          listenable: launcher,
          builder: (context, _) => SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                title('خلفيات مرسومة'),
                grid([
                  for (var w = 100; w <= 111; w++) tile(w, wallPreview(w)),
                ]),
                title('تدرجات'),
                grid([
                  tile(0, const ColoredBox(color: Colors.black)),
                  for (final (i, colors) in gradients.indexed)
                    tile(i + 1,
                        DecoratedBox(decoration: BoxDecoration(gradient: gradientOf(colors)))),
                ]),
                title('حركة الخلفية'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final (i, label) in wallAnims.indexed)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: launcher.wallAnim == i,
                          onSelected: (_) =>
                              launcher.change(() => launcher.wallAnim = i),
                        ),
                      ),
                  ]),
                ),
                title('سرعة الحركة'),
                Slider(
                  value: launcher.wallSpeed,
                  min: .2,
                  max: 2,
                  onChanged: (v) => launcher.change(() => launcher.wallSpeed = v),
                ),
                title('تعتيم الخلفية'),
                Slider(
                  value: launcher.dim,
                  min: 0,
                  max: .8,
                  onChanged: (v) => launcher.change(() => launcher.dim = v),
                ),
                if (launcher.wallpaper == -1) ...[
                  title('تمويه صورتك'),
                  Slider(
                    value: launcher.blur,
                    min: 0,
                    max: 15,
                    onChanged: (v) => launcher.change(() => launcher.blur = v),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}
