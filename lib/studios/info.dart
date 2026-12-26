import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/theme.dart';
import '../features/projects.dart';

Future<String> fetch(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  try {
    final res = await (await client.getUrl(url)).close();
    if (res.statusCode != 200) throw const HttpException('status');
    return await utf8.decodeStream(res).timeout(const Duration(seconds: 15));
  } finally {
    client.close();
  }
}

(IconData, String) sky(int code) => switch (code) {
      0 => (Icons.wb_sunny, 'صافٍ'),
      1 || 2 => (Icons.wb_cloudy, 'غائم جزئياً'),
      3 => (Icons.cloud, 'غائم'),
      45 || 48 => (Icons.foggy, 'ضباب'),
      >= 71 && <= 77 || 85 || 86 => (Icons.ac_unit, 'ثلوج'),
      >= 95 => (Icons.thunderstorm, 'عواصف رعدية'),
      _ => (Icons.water_drop, 'أمطار'),
    };

class InfoPage extends StatefulWidget {
  const InfoPage({super.key});
  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  Map? weather;
  List<Map<String, String>> news = [];
  String city = '', note = '';
  String feed = 'https://feeds.bbci.co.uk/arabic/rss.xml';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (busy) return;
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      busy = true;
      note = '';
      city = p.getString('city') ?? '';
      feed = p.getString('feed') ?? feed;
      try {
        final w = p.getString('weather');
        if (w != null) weather = jsonDecode(w);
        news = parse(p.getString('news') ?? '');
      } catch (_) {}
    });
    var failed = false;
    final lat = p.getDouble('lat'), lon = p.getDouble('lon');
    if (lat != null && lon != null) {
      try {
        final body = await fetch(Uri.https('api.open-meteo.com', '/v1/forecast', {
          'latitude': '$lat',
          'longitude': '$lon',
          'current':
              'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
          'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
          'timezone': 'auto',
          'forecast_days': '5',
        }));
        weather = jsonDecode(body);
        await p.setString('weather', body);
      } catch (_) {
        failed = true;
      }
    }
    try {
      final body = await fetch(Uri.parse(feed));
      final items = parse(body);
      if (items.isEmpty) throw const FormatException();
      news = items;
      await p.setString('news', body);
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      note = failed ? 'تعذر التحديث، تأكد من الإنترنت أو الرابط' : '';
    });
  }

  List<Map<String, String>> parse(String xml) {
    String clean(String s) => s
        .replaceAll('<![CDATA[', '')
        .replaceAll(']]>', '')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&')
        .trim();
    String pick(String item, String pattern) =>
        clean(RegExp(pattern, dotAll: true).firstMatch(item)?.group(1) ?? '');
    return [
      for (final m in RegExp(r'<item[ >].*?</item>', dotAll: true)
          .allMatches(xml)
          .take(20))
        {
          'title': pick(m[0]!, r'<title>(.*?)</title>'),
          'link': pick(m[0]!, r'<link>(.*?)</link>'),
          'image': pick(m[0]!,
              r'<(?:media:thumbnail|media:content|enclosure)[^>]*url="([^"]+)"'),
        }
    ];
  }

  Future<void> pickCity() async {
    final name = await askName(context, city, 'اسم المدينة');
    if (name == null) return;
    try {
      final body = await fetch(Uri.https('geocoding-api.open-meteo.com',
          '/v1/search', {'name': name, 'count': '1', 'language': 'ar'}));
      final r = (jsonDecode(body)['results'] as List).first;
      final p = await SharedPreferences.getInstance();
      await p.setDouble('lat', (r['latitude'] as num).toDouble());
      await p.setDouble('lon', (r['longitude'] as num).toDouble());
      await p.setString('city', r['name']);
      await p.remove('weather');
      weather = null;
      await load();
    } catch (_) {
      if (mounted) setState(() => note = 'لم أجد المدينة أو لا يوجد إنترنت');
    }
  }

  Future<void> pickFeed() async {
    final url = await askName(context, feed, 'رابط RSS');
    if (url == null || !url.startsWith('http')) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('feed', url);
    await p.remove('news');
    news = [];
    await load();
  }

  Widget box(Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        decoration: glass(violet),
        child: Material(type: MaterialType.transparency, child: child),
      );

  Widget weatherCard() {
    final w = weather;
    if (w == null) {
      return box(ListTile(
          leading: const Icon(Icons.location_city),
          title: Text(city.isEmpty ? 'اختر مدينتك لعرض الطقس' : city),
          onTap: pickCity));
    }
    final now = w['current'], d = w['daily'];
    final (icon, label) = sky(now['weather_code']);
    return box(Padding(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        InkWell(
          onTap: pickCity,
          child: Row(children: [
            Icon(icon, size: 52, color: gold),
            const SizedBox(width: 12),
            Expanded(
                child: Text(
                    '$city، $label\nرطوبة ${now['relative_humidity_2m']}%  رياح ${now['wind_speed_10m']} كم/س')),
            Text('${(now['temperature_2m'] as num).round()}°',
                style: const TextStyle(fontSize: 40)),
          ]),
        ),
        const Divider(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          for (var i = 0; i < (d['time'] as List).length; i++)
            Column(children: [
              Text((d['time'][i] as String).substring(8)),
              Icon(sky(d['weather_code'][i]).$1, size: 20),
              Text('${(d['temperature_2m_max'][i] as num).round()}°'),
              Text('${(d['temperature_2m_min'][i] as num).round()}°',
                  style: const TextStyle(color: Colors.grey)),
            ]),
        ]),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.all(12),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            weatherCard(),
            Row(children: [
              const Expanded(
                  child: Text('الأخبار', style: TextStyle(fontSize: 18))),
              IconButton(onPressed: pickFeed, icon: const Icon(Icons.rss_feed)),
              IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
            ]),
            if (busy) const LinearProgressIndicator(),
            if (note.isNotEmpty) Text(note),
            for (final n in news)
              box(ListTile(
                title: Text(n['title']!, maxLines: 3),
                trailing: n['image']!.isEmpty
                    ? null
                    : Image.network(n['image']!,
                        width: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox(width: 72)),
                onTap: () => const MethodChannel('qorvex/apps')
                    .invokeMethod('openUrl', n['link']),
              )),
          ],
        ),
      );
}
