import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'config.dart';
import 'home_options.dart';

const coverModes = [
  'التطبيقات', 'لون وتدرج', 'ساعة رقمية', 'ساعة عقارب',
  'سحب متحركة', 'نجوم', 'موجات', 'فقاعات',
  'طقس حي', 'حلقة بطارية', 'عرض صور', 'تاريخ اليوم',
  'عد تنازلي', 'ملاحظة', 'نبض', 'إيموجي حي',
];
const weatherModes = ['مشمس', 'غائم', 'مطر', 'ثلج', 'رعد'];
const coverEmojis = ['😀', '😎', '🔥', '❤️', '⭐', '🚀', '🐱', '🎮'];

// The living face of a folder. Used in the preview and outside alike.
class FolderCover extends StatelessWidget {
  const FolderCover({super.key, required this.width, required this.height, this.apps});
  final double width;
  final double height;
  final Widget? apps;

  // Colour by time of day: warm morning, bright noon, violet night.
  double get timeHue {
    final now = DateTime.now();
    final h = now.hour + now.minute / 60;
    return switch (h) {
      < 5 => 260,
      < 8 => 25,
      < 12 => 45,
      < 16 => 200,
      < 19 => 15,
      < 22 => 300,
      _ => 260,
    };
  }

  Color get c1 => opts.b('fTimeColor')
      ? hueColor(timeHue, .8, .55)
      : hueColor(opts.d('fCoverHue', 280), opts.d('fCoverSat', .8), opts.d('fCoverLight', .55));
  Color get c2 => opts.b('fTimeColor')
      ? hueColor(timeHue + 50, .85, .5)
      : hueColor(opts.d('fCover2Hue', 330), opts.d('fCover2Sat', .85), opts.d('fCover2Light', .55));
  Color get ink => hueColor(opts.d('fCoverInkHue', 0), opts.d('fCoverInkSat', 0), opts.d('fCoverInkLight', 1));

  BoxDecoration get back => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: opts.b('fGlass')
              ? [Colors.white.withAlpha(45), Colors.white.withAlpha(18)]
              : opts.b('fCoverGrad', true)
                  ? [c1, c2]
                  : [c1, c1],
        ),
      );

  String two(int x) => x.toString().padLeft(2, '0');

  Widget clockDigital(DateTime now, double s) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${two(now.hour)}:${two(now.minute)}',
              style: TextStyle(fontSize: s * .34, fontWeight: FontWeight.bold, color: ink)),
          Text(two(now.second),
              style: TextStyle(fontSize: s * .2, color: ink.withAlpha(200))),
        ]),
      );

  Widget clockAnalog(DateTime now, double s) => CustomPaint(
        size: Size(width, height),
        painter: _ClockPainter(now, ink),
      );

  Widget dateFace(DateTime now, double s) {
    const days = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(days[now.weekday - 1], style: TextStyle(fontSize: s * .16, color: ink)),
        Text('${now.day}', style: TextStyle(fontSize: s * .42, fontWeight: FontWeight.bold, color: ink)),
        Text(months[now.month - 1], style: TextStyle(fontSize: s * .16, color: ink)),
      ]),
    );
  }

  Widget countdown(DateTime now, double s) {
    final days = opts.n('fCountDays', 7);
    final target = DateTime(now.year, now.month, now.day).add(Duration(days: days));
    final left = target.difference(now);
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${left.inDays}', style: TextStyle(fontSize: s * .4, fontWeight: FontWeight.bold, color: ink)),
        Text('يوم و ${two(left.inHours % 24)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
            style: TextStyle(fontSize: s * .15, color: ink)),
        if ((opts.v['fCountName'] as String?)?.isNotEmpty ?? false)
          Text(opts.v['fCountName'] as String, style: TextStyle(fontSize: s * .15, color: ink)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = opts.n('fCoverMode', 0);
    if (mode == 0 && !opts.b('fGlass')) return apps ?? const SizedBox();
    final s = min(width, height);
    return LiveFx(builder: (t) {
      final now = DateTime.now();
      final face = switch (mode) {
        0 => apps ?? const SizedBox(),
        1 => const SizedBox(),
        2 => clockDigital(now, s),
        3 => clockAnalog(now, s),
        4 => CustomPaint(size: Size(width, height), painter: _SkyPainter(t, 0, ink)),
        5 => CustomPaint(size: Size(width, height), painter: _SkyPainter(t, 1, ink)),
        6 => CustomPaint(size: Size(width, height), painter: _SkyPainter(t, 2, ink)),
        7 => CustomPaint(size: Size(width, height), painter: _SkyPainter(t, 3, ink)),
        8 => _weather(t, s),
        9 => _battery(s),
        10 => _slideshow(t),
        11 => dateFace(now, s),
        12 => countdown(now, s),
        13 => Center(
            child: Padding(
              padding: EdgeInsets.all(s * .12),
              child: Text(opts.v['fNote'] as String? ?? 'اكتب ملاحظتك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: s * .2, color: ink, fontWeight: FontWeight.bold)),
            ),
          ),
        14 => Center(
            child: Transform.scale(
              scale: 1 + .18 * sin(t * pi * 2),
              child: Icon(Icons.favorite, size: s * .5, color: ink),
            ),
          ),
        _ => Center(
            child: Transform.translate(
              offset: Offset(0, sin(t * pi * 2) * s * .06),
              child: Text(coverEmojis[opts.n('fEmoji', 0).clamp(0, coverEmojis.length - 1)],
                  style: TextStyle(fontSize: s * .55)),
            ),
          ),
      };
      final body = Container(
        width: width,
        height: height,
        decoration: back,
        child: face,
      );
      if (!opts.b('fGlass')) return body;
      // Frosted glass: whatever is behind the folder shows through, blurred.
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: body,
        ),
      );
    });
  }

  Widget _weather(double t, double s) {
    final kind = opts.n('fWeather', 0);
    final icon = [Icons.wb_sunny, Icons.cloud, Icons.water_drop, Icons.ac_unit, Icons.thunderstorm][kind.clamp(0, 4)];
    return Stack(children: [
      CustomPaint(size: Size(width, height), painter: _SkyPainter(t, kind == 2 || kind == 4 ? 4 : 0, ink)),
      Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Transform.rotate(
              angle: kind == 0 ? t * pi * 2 : 0,
              child: Icon(icon, size: s * .42, color: ink)),
          Text('${opts.n('fTemp', 32)}°',
              style: TextStyle(fontSize: s * .24, fontWeight: FontWeight.bold, color: ink)),
        ]),
      ),
    ]);
  }

  Widget _battery(double s) {
    final level = opts.d('fBattery', .75).clamp(0.0, 1.0);
    return Center(
      child: SizedBox(
        width: s * .72,
        height: s * .72,
        child: Stack(alignment: Alignment.center, children: [
          CircularProgressIndicator(
              value: level, strokeWidth: s * .09, color: ink, backgroundColor: ink.withAlpha(60)),
          Text('${(level * 100).round()}%',
              style: TextStyle(fontSize: s * .2, fontWeight: FontWeight.bold, color: ink)),
        ]),
      ),
    );
  }

  Widget _slideshow(double t) {
    final path = opts.v['fCoverPath'] as String? ?? '';
    if (path.isEmpty) {
      return Center(child: Icon(Icons.photo_library, size: min(width, height) * .4, color: ink));
    }
    // A GIF picked here animates by itself; a still photo slowly zooms.
    final isGif = path.toLowerCase().endsWith('.gif');
    return Transform.scale(
      scale: isGif ? 1 : 1.05 + .12 * t,
      child: Image.file(File(path), width: width, height: height, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(Icons.broken_image, color: ink)),
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter(this.now, this.ink);
  final DateTime now;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) / 2 * .82;
    final paint = Paint()..color = ink..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, r, Paint()..color = ink.withAlpha(40));
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6;
      canvas.drawCircle(center + Offset(sin(a), -cos(a)) * r * .86, r * .035, paint);
    }
    void hand(double turns, double len, double w) {
      final a = turns * pi * 2;
      canvas.drawLine(center, center + Offset(sin(a), -cos(a)) * r * len,
          paint..strokeWidth = w);
    }

    hand((now.hour % 12 + now.minute / 60) / 12, .5, r * .09);
    hand((now.minute + now.second / 60) / 60, .75, r * .06);
    hand(now.second / 60, .85, r * .03);
    canvas.drawCircle(center, r * .07, paint);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.now.second != now.second;
}

// kind: 0 clouds, 1 stars, 2 waves, 3 bubbles, 4 rain
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.t, this.kind, this.ink);
  final double t;
  final double kind;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    final paint = Paint()..color = ink;
    if (kind == 0) {
      for (var i = 0; i < 4; i++) {
        final speed = .12 + i * .05;
        final x = ((t * speed + i * .31) % 1.3 - .15) * size.width;
        final y = size.height * (.18 + i * .2);
        final r = size.width * (.1 + i * .02);
        paint.color = ink.withAlpha(210);
        for (final d in [Offset(0, 0), Offset(r, r * .2), Offset(-r, r * .25)]) {
          canvas.drawCircle(Offset(x, y) + d, r * .75, paint);
        }
      }
    } else if (kind == 1) {
      for (var i = 0; i < 28; i++) {
        final x = rnd.nextDouble() * size.width;
        final y = rnd.nextDouble() * size.height;
        final tw = .4 + .6 * (sin((t + i / 28) * pi * 2) + 1) / 2;
        paint.color = ink.withAlpha((255 * tw).round());
        canvas.drawCircle(Offset(x, y), 1.5 + rnd.nextDouble() * 2.5, paint);
      }
    } else if (kind == 2) {
      for (var layer = 0; layer < 3; layer++) {
        final path = Path()..moveTo(0, size.height);
        for (var x = 0.0; x <= size.width; x += 4) {
          final y = size.height * (.45 + layer * .16) +
              sin(x / size.width * pi * 3 + t * pi * 2 + layer) * size.height * .05;
          path.lineTo(x, y);
        }
        path.lineTo(size.width, size.height);
        path.close();
        canvas.drawPath(path, paint..color = ink.withAlpha(70 + layer * 60));
      }
    } else if (kind == 3) {
      for (var i = 0; i < 14; i++) {
        final x = rnd.nextDouble() * size.width;
        final y = (1 - ((t * (.15 + rnd.nextDouble() * .2) + i / 14) % 1)) * size.height;
        final r = 3 + rnd.nextDouble() * size.width * .06;
        canvas.drawCircle(Offset(x, y), r,
            Paint()..color = ink.withAlpha(90)..style = PaintingStyle.stroke..strokeWidth = 2);
      }
    } else {
      paint.strokeWidth = 2;
      paint.strokeCap = StrokeCap.round;
      for (var i = 0; i < 26; i++) {
        final x = rnd.nextDouble() * size.width;
        final y = ((t * .9 + i / 26) % 1) * size.height;
        paint.color = ink.withAlpha(170);
        canvas.drawLine(Offset(x, y), Offset(x - 3, y + size.height * .09), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t || old.kind != kind;
}
