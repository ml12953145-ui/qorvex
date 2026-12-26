import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/store.dart';

const palette = [
  Colors.white, Color(0xFFC0C0C8), Color(0xFF55555F), Colors.black,
  Color(0xFF8B5CF6), Color(0xFF3B82F6), Color(0xFFFFC53D), Color(0xFFEF4565),
];

const designChannel = MethodChannel('qorvex/apps');
Future<List<Map>>? _apps;
Future<List<Map>> installedApps() => _apps ??= designChannel
    .invokeListMethod<Map>('list')
    .then((l) => l ?? <Map>[]);

Stream<int> _ticks() => Stream.periodic(const Duration(seconds: 10), (i) => i);

/// Shared by the editor and the launcher, so both show the same thing.
Widget drawElement(DesignElement e, double w) {
  final color = palette[e.color % palette.length];
  final width = e.size * w, height = e.h * w;
  final glow = e.shadow
      ? const [BoxShadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 4))]
      : const <BoxShadow>[];
  TextStyle style(double size) =>
      TextStyle(color: color, fontSize: size, shadows: e.shadow ? glow : null);
  Widget fit(Widget c) => FittedBox(child: c);
  Widget live(Widget Function(BuildContext) b) =>
      StreamBuilder(stream: _ticks(), builder: (c, _) => b(c));
  Widget battery(Widget Function(int) b) => live((_) => FutureBuilder<int>(
      future: designChannel.invokeMethod<int>('battery').then((v) => v ?? 0),
      builder: (_, s) => b(s.data ?? 0)));

  final Widget child = switch (e.type) {
    'text' => fit(Text(e.text, style: style(30))),
    'clock' => live((_) {
        final n = TimeOfDay.now();
        return fit(Text(
            '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}',
            style: style(48)));
      }),
    'date' => live((c) => fit(Text(
        MaterialLocalizations.of(c).formatFullDate(DateTime.now()),
        style: style(20)))),
    'battery' => battery((v) => fit(Row(children: [
          Icon(Icons.battery_std, color: color),
          Text('$v%', style: style(24)),
        ]))),
    'bar' => battery((v) => LinearProgressIndicator(
        value: v / 100,
        color: color,
        backgroundColor: color.withAlpha(50),
        borderRadius: BorderRadius.circular(99))),
    'weather' => live((_) => FutureBuilder(
        future: SharedPreferences.getInstance(),
        builder: (_, s) {
          var text = 'اختر مدينتك من صفحة الطقس';
          try {
            final t = jsonDecode(s.data!.getString('weather')!)['current']
                ['temperature_2m'] as num;
            text = '${s.data!.getString('city')}  ${t.round()}°';
          } catch (_) {}
          return fit(Text(text, style: style(24)));
        })),
    'app' => FutureBuilder(
        future: installedApps(),
        builder: (_, s) {
          final a = s.data?.where((a) => a['package'] == e.text).firstOrNull;
          return a == null
              ? const Icon(Icons.android)
              : Image.memory(a['icon'] as Uint8List,
                  fit: BoxFit.contain, gaplessPlayback: true);
        }),
    'image' => DecoratedBox(
        decoration: BoxDecoration(boxShadow: glow),
        child: Image.file(File(e.text),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image))),
    _ => DecoratedBox(
        decoration: ShapeDecoration(
            color: color,
            shadows: glow,
            shape: switch (e.type) {
              'circle' => const CircleBorder(),
              'star' => const StarBorder(),
              'triangle' => const StarBorder.polygon(sides: 3),
              'hexagon' => const StarBorder.polygon(sides: 6),
              _ => RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            })),
  };
  return Transform.rotate(
      angle: e.turn,
      child: Opacity(
          opacity: e.opacity,
          child: SizedBox(width: width, height: height, child: child)));
}

class DesignView extends StatelessWidget {
  const DesignView({super.key, required this.project});
  final Project project;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, box) => Stack(children: [
            for (final e in project.elements)
              if (!e.hidden)
                Positioned(
                    left: e.x * box.maxWidth,
                    top: e.y * box.maxHeight,
                    child: e.type == 'app'
                        ? GestureDetector(
                            onTap: () => designChannel.invokeMethod('launch', e.text),
                            child: drawElement(e, box.maxWidth))
                        : drawElement(e, box.maxWidth)),
          ]));
}
