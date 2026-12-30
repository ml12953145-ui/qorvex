import 'dart:math';
import 'package:flutter/material.dart';
import 'config.dart';

/// Original painted wallpapers (indexes 12 and up). The first four are glossy
/// orbs, the last four are soft flowing waves.
const arts = <(String, List<Color>)>[
  ('تيتانيوم', [Color(0xFF15161A), Color(0xFF8E8A84), Color(0xFFD8CFC0)]),
  ('كوني', [Color(0xFF07091C), Color(0xFF3346C8), Color(0xFFB06CFF)]),
  ('جمر', [Color(0xFF140604), Color(0xFFD4541C), Color(0xFFFFB067)]),
  ('جليد', [Color(0xFF05131A), Color(0xFF1C7C9C), Color(0xFFBFEFFF)]),
  ('موج', [Color(0xFF101C3D), Color(0xFF3D7BFF), Color(0xFF7CF2D4)]),
  ('ربيع', [Color(0xFF12301F), Color(0xFF35A862), Color(0xFFE8F58A)]),
  ('خوخ', [Color(0xFF3A1430), Color(0xFFFF6F91), Color(0xFFFFD59E)]),
  ('بنفسج', [Color(0xFF17092E), Color(0xFF7B3FF2), Color(0xFFF0A6FF)]),
];

class ArtPainter extends CustomPainter {
  const ArtPainter(this.index);
  final int index;

  @override
  void paint(Canvas canvas, Size s) {
    final colors = arts[index].$2;
    canvas.clipRect(Offset.zero & s);
    canvas.drawRect(Offset.zero & s, Paint()..color = colors[0]);
    if (index < 4) {
      for (final (x, y, r, c) in const [
        (0.05, 0.30, 0.75, 1), (1.05, 0.62, 0.85, 2), (0.30, 1.02, 0.70, 1),
      ]) {
        final center = Offset(s.width * x, s.height * y);
        final radius = s.width * r;
        canvas.drawCircle(
            center,
            radius,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-.4, -.5),
                colors: [colors[c], colors[c].withAlpha(90), colors[0]],
              ).createShader(Rect.fromCircle(center: center, radius: radius)));
      }
    } else {
      for (var i = 0; i < 5; i++) {
        final top = s.height * (.22 + i * .15);
        final swing = s.height * .09 * (i.isEven ? 1 : -1);
        final wave = Path()
          ..moveTo(0, top)
          ..cubicTo(s.width * .3, top - swing, s.width * .65, top + swing * 1.6,
              s.width, top - swing * .4 * sin(i + 1))
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close();
        canvas.drawPath(wave,
            Paint()..color = Color.lerp(colors[1], colors[2], i / 4)!.withAlpha(150));
      }
    }
  }

  @override
  bool shouldRepaint(ArtPainter old) => old.index != index;
}

class ArtPicker extends StatelessWidget {
  const ArtPicker({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: launcher,
        builder: (_, __) => Padding(
          padding: const EdgeInsets.all(10),
          child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            for (var i = 0; i < arts.length; i++)
              GestureDetector(
                onTap: () => launcher.change(() => launcher.wallpaper = 12 + i),
                child: Container(
                  width: 62,
                  height: 104,
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.bottomCenter,
                  foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          width: 2,
                          color: launcher.wallpaper == 12 + i ? Colors.white : Colors.white24)),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                  child: CustomPaint(
                    painter: ArtPainter(i),
                    child: SizedBox.expand(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Text(arts[i].$1, style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );
}
