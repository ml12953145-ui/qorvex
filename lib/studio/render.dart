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

const iconChoices = [
  Icons.star, Icons.favorite, Icons.home, Icons.phone, Icons.message,
  Icons.camera_alt, Icons.settings, Icons.music_note, Icons.bolt, Icons.pets,
];

Widget _news(Widget Function(String title, String image) build) => FutureBuilder(
    future: SharedPreferences.getInstance(),
    builder: (_, s) {
      final xml = s.data?.getString('news') ?? '';
      final item =
          RegExp(r'<item[ >].*?</item>', dotAll: true).firstMatch(xml)?[0] ?? '';
      final title = RegExp(r'<title>(.*?)</title>', dotAll: true)
              .firstMatch(item)
              ?.group(1)
              ?.replaceAll('<![CDATA[', '')
              .replaceAll(']]>', '') ??
          'حدّث الأخبار من صفحة الأخبار';
      final image = RegExp(r'url="([^"]+)"').firstMatch(item)?.group(1) ?? '';
      return build(title.trim(), image);
    });

Widget _picture(String url) => url.isEmpty
    ? const Icon(Icons.image)
    : Image.network(url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image));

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
    'line' => Center(child: Container(height: 3, color: color)),
    'gradient' => DecoratedBox(
        decoration: BoxDecoration(
            boxShadow: glow,
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color, color.withAlpha(0)]))),
    'icon' => fit(Icon(
        iconChoices[(int.tryParse(e.text) ?? 0) % iconChoices.length],
        color: color)),
    'network' || 'wifi' => live((_) => FutureBuilder<String>(
        future: designChannel
            .invokeMethod<String>('network')
            .then((v) => v ?? 'none'),
        builder: (_, s) {
          final v = s.data ?? 'none';
          if (e.type == 'wifi') {
            return fit(Icon(v == 'wifi' ? Icons.wifi : Icons.wifi_off,
                color: color));
          }
          return fit(Text(
              switch (v) {
                'wifi' => 'Wi-Fi',
                'mobile' => 'بيانات الهاتف',
                _ => 'غير متصل'
              },
              style: style(24)));
        })),
    'media' => fit(Row(textDirection: TextDirection.ltr, children: [
        for (final (i, key) in const [
          (Icons.skip_previous, 'prev'),
          (Icons.play_circle_fill, 'play'),
          (Icons.skip_next, 'next'),
        ])
          IconButton(
              icon: Icon(i, color: color, size: 36),
              onPressed: () => designChannel.invokeMethod('media', key)),
      ])),
    'headline' => _news((t, _) => Text(t,
        maxLines: 3, overflow: TextOverflow.ellipsis, style: style(16))),
    'newsimage' => _news((_, url) => _picture(url)),
    'newscard' => _news((t, url) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: Colors.black54,
            boxShadow: glow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24)),
        child: Row(children: [
          Expanded(
              child: Text(t,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: style(13))),
          const SizedBox(width: 6),
          AspectRatio(aspectRatio: 1, child: _picture(url)),
        ]))),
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
  const DesignView({super.key, required this.project, this.page = 0});
  final int page;
  final Project project;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, box) => Stack(children: [
            for (final e in project.elements)
              if (!e.hidden && e.page == page)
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
