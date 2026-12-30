import 'dart:math';
import 'package:flutter/material.dart';

/// Animated weather art drawn from the Open-Meteo weather code.
class WeatherIcon extends StatefulWidget {
  const WeatherIcon({super.key, required this.code, this.size = 84});
  final int code;
  final double size;
  @override
  State<WeatherIcon> createState() => _WeatherIconState();
}

class _WeatherIconState extends State<WeatherIcon> with SingleTickerProviderStateMixin {
  late final controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => CustomPaint(
          size: Size.square(widget.size),
          painter: _Sky(widget.code, controller.value, hour < 6 || hour >= 18)),
    );
  }
}

class _Sky extends CustomPainter {
  _Sky(this.code, this.t, this.night);
  final int code;
  final double t;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final clear = code <= 2;
    final rain = code >= 51 && !(code >= 71 && code <= 77) && code != 85 && code != 86;
    final snow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    if (clear) {
      final c = Offset(w * (code == 0 ? .5 : .62), w * (code == 0 ? .5 : .36));
      final r = w * .2;
      final glow = night ? const Color(0xFFBFD0FF) : const Color(0xFFFFC53D);
      canvas.drawCircle(c, r * 1.7, Paint()..color = glow.withAlpha(50));
      canvas.drawCircle(c, r, Paint()..color = glow);
      if (night) {
        canvas.drawCircle(c + Offset(r * .55, -r * .35), r * .8,
            Paint()..color = const Color(0xFF1B2145));
      } else {
        final ray = Paint()
          ..color = glow
          ..strokeWidth = w * .035
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * pi / 4 + t * pi / 2;
          final d = Offset(cos(a), sin(a));
          canvas.drawLine(c + d * r * 1.35, c + d * r * 1.75, ray);
        }
      }
    }
    if (code == 0) return;
    final shift = sin(t * 2 * pi) * w * .03;
    final y = w * .58;
    final cloud = Paint()..color = rain ? const Color(0xFF9FB0D0) : const Color(0xFFF1F4FF);
    canvas.drawCircle(Offset(w * .32 + shift, y), w * .16, cloud);
    canvas.drawCircle(Offset(w * .50 + shift, y - w * .09), w * .21, cloud);
    canvas.drawCircle(Offset(w * .68 + shift, y), w * .15, cloud);
    canvas.drawRRect(
        RRect.fromLTRBR(w * .18 + shift, y - w * .02, w * .81 + shift, y + w * .16,
            Radius.circular(w * .1)),
        cloud);
    if (rain || snow) {
      final drop = Paint()
        ..color = snow ? Colors.white : const Color(0xFF5FB4FF)
        ..strokeWidth = w * .04
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final p = (t * 3 + i / 3) % 1;
        final start = Offset(w * (.33 + i * .17), y + w * .2 + p * w * .18);
        if (snow) {
          canvas.drawCircle(start, w * .03, drop);
        } else {
          canvas.drawLine(start, start + Offset(-w * .03, w * .07), drop);
        }
      }
    }
    if (code >= 95 && t % .5 < .2) {
      canvas.drawPath(
          Path()
            ..moveTo(w * .54, y)
            ..lineTo(w * .42, y + w * .24)
            ..lineTo(w * .52, y + w * .22)
            ..lineTo(w * .46, y + w * .42)
            ..lineTo(w * .66, y + w * .15)
            ..lineTo(w * .55, y + w * .17)
            ..close(),
          Paint()..color = const Color(0xFFFFD23F));
    }
  }

  @override
  bool shouldRepaint(_Sky old) => old.t != t || old.code != code;
}
