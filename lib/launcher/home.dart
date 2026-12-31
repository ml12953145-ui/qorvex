import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core.dart';
import 'config.dart';
import 'home_options.dart';
import 'icon.dart';
import '../studios/info.dart';
import 'media.dart';
import 'menu_settings.dart';
import 'weather_icon.dart';

BoxDecoration frost([double r = 22]) => BoxDecoration(
    color: Colors.black.withAlpha(140),
    borderRadius: BorderRadius.circular(r),
    border: Border.all(color: Colors.white24));

final homeData = HomeData();

class HomeData extends ChangeNotifier {
  List<List<String>> pages = [[]];
  bool loaded = false;
  static int slots(int page) => page == 0 ? opts.columns * 2 : opts.columns * opts.rows;

  List<String> page(int i) => [
        for (var s = 0; s < slots(i); s++)
          s < pages[i].length ? pages[i][s] : ''
      ];

  Future<void> load(List<Map> apps) async {
    if (loaded) return;
    final p = await SharedPreferences.getInstance();
    try {
      final raw = p.getString('homepages');
      if (raw != null) {
        pages = [for (final l in jsonDecode(raw)) List<String>.from(l)];
      } else {
        pages = [
          p.getStringList('home') ??
              [for (final a in apps.take(8)) a['package'] as String]
        ];
      }
    } catch (_) {}
    loaded = apps.isNotEmpty;
    if (loaded) {
      final ids = [for (final a in apps) a['package'] as String];
      final known = p.getStringList('known');
      if (known != null && opts.b('auto')) {
        for (final id in ids.where((id) => !known.contains(id))) {
          var at = -1;
          for (var i = 0; i < pages.length && at < 0; i++) {
            if (page(i).contains('')) at = i;
          }
          if (at < 0) {
            pages.add([]);
            at = pages.length - 1;
          }
          final list = page(at);
          list[list.indexOf('')] = id;
          pages[at] = list;
        }
        await p.setString('homepages', jsonEncode(pages));
      }
      await p.setStringList('known', ids);
    }
    notifyListeners();
  }

  Future<void> change(VoidCallback f) async {
    f();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('homepages', jsonEncode(pages));
  }
}

class Home extends StatefulWidget {
  const Home({super.key, required this.openApps, required this.openSettings, this.index = 0});
  final int index;
  final VoidCallback openSettings;
  final VoidCallback openApps;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Map> apps = [];
  SharedPreferences? prefs;
  Offset? down;
  bool dragging = false;
  bool showApps = false;

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    await launcher.load();
    await opts.load();
    final p = await SharedPreferences.getInstance();
    var list = <Map>[];
    try {
      list = await installedApps();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      prefs = p;
      apps = list;
    });
    await homeData.load(list);
    if (widget.index == 0) {
      await refreshWeather(p);
      await askDefault(p);
    }
  }

  Future<void> refreshWeather(SharedPreferences p) async {
    final lat = p.getDouble('lat'), lon = p.getDouble('lon');
    if (lat == null || lon == null) return;
    try {
      final body = await fetch(Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '$lat',
        'longitude': '$lon',
        'current': 'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
        'timezone': 'auto',
        'forecast_days': '5',
      }));
      await p.setString('weather', body);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> askDefault(SharedPreferences p) async {
    if (p.getBool('noDefaultPrompt') ?? false) return;
    try {
      final isDefault = await designChannel.invokeMethod<bool>('isDefault');
      if (isDefault != false || !mounted) return;
    } catch (_) {
      return;
    }
    await showModalBottomSheet(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('هاتفك يمثل مظهرك', style: TextStyle(fontSize: 22)),
          const SizedBox(height: 10),
          const Text('عيّن QORVEX كمشغل افتراضي لتستمتع بالخلفيات والسمات.',
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            OutlinedButton(onPressed: () => Navigator.pop(c), child: const Text('لاحقاً')),
            FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  designChannel.invokeMethod('homeSettings');
                },
                child: const Text('تعيين كافتراضي')),
          ]),
          TextButton(
              onPressed: () {
                p.setBool('noDefaultPrompt', true);
                Navigator.pop(c);
              },
              child: const Text('عدم الإظهار مرة أخرى')),
        ]),
      ),
    );
  }

  Map? find(String id) => apps.where((a) => a['package'] == id).firstOrNull;

  List<Map> get dock {
    final own = [for (final id in launcher.shownDock) find(id)].nonNulls;
    if (own.isNotEmpty) return own.take(4).toList();
    return [
      for (final key in ['dialer', 'messag', 'camera', 'chrome'])
        apps.where((a) => (a['package'] as String).contains(key)).firstOrNull
    ].nonNulls.toList();
  }

  void set(int slot, String id) => homeData.change(() {
        final list = homeData.page(widget.index);
        list[slot] = id;
        homeData.pages[widget.index] = list;
      });

  Future<void> pick(int slot) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => ListView(children: [
        for (final a in apps)
          ListTile(
              title: Text(a['name'] as String),
              onTap: () => Navigator.pop(c, a['package'] as String)),
      ]),
    );
    if (id != null) set(slot, id);
  }

  void options(int slot, String id) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        Widget item(IconData i, String t, VoidCallback f) => ListTile(
            leading: Icon(i),
            title: Text(t),
            onTap: () {
              Navigator.pop(c);
              f();
            });
        final docked = launcher.dock.contains(id);
        return SafeArea(
          child: ListView(shrinkWrap: true, children: [
            item(Icons.swap_horiz, 'استبدال', () => pick(slot)),
            item(Icons.remove_circle_outline, 'إزالة من الشاشة', () => set(slot, '')),
            item(Icons.dock, docked ? 'إزالة من الشريط' : 'إضافة للشريط',
                () => launcher.change(() => docked ? launcher.dock.remove(id) : launcher.dock.add(id))),
            item(Icons.arrow_forward, 'نقل لصفحة أخرى', () {
              homeData.change(() {
                var target = -1;
                for (var p = 0; p < homeData.pages.length; p++) {
                  if (p != widget.index && homeData.page(p).contains('')) {
                    target = p;
                    break;
                  }
                }
                if (target < 0) {
                  homeData.pages.add([]);
                  target = homeData.pages.length - 1;
                }
                final to = homeData.page(target);
                to[to.indexOf('')] = id;
                final from = homeData.page(widget.index)..[slot] = '';
                homeData.pages[target] = to;
                homeData.pages[widget.index] = from;
              });
            }),
            item(Icons.add_box_outlined, 'إضافة صفحة',
                () => homeData.change(() => homeData.pages.add([]))),
            if (widget.index > 0)
              item(Icons.delete_sweep, 'حذف هذه الصفحة',
                  () => homeData.change(() => homeData.pages.removeAt(widget.index))),
            item(Icons.info_outline, 'معلومات التطبيق',
                () => designChannel.invokeMethod('appInfo', id)),
            item(Icons.delete_outline, 'إلغاء التثبيت',
                () => designChannel.invokeMethod('uninstall', id)),
          ]),
        );
      },
    );
  }

  Widget slot(int i, String id) {
    final a = find(id);
    return DragTarget<int>(
      onAcceptWithDetails: (d) {
        if (d.data == i) {
          options(i, id);
          return;
        }
        homeData.change(() {
          final list = homeData.page(widget.index);
          final moved = list[d.data];
          list[d.data] = list[i];
          list[i] = moved;
          homeData.pages[widget.index] = list;
        });
      },
      builder: (_, over, __) {
        if (a == null) {
          return IconButton(
              icon: Icon(Icons.add, color: over.isEmpty ? Colors.white12 : Colors.white),
              onPressed: () => pick(i));
        }
        return LongPressDraggable<int>(
          data: i,
          onDragStarted: () => dragging = true,
          feedback: Material(type: MaterialType.transparency, child: icon(a, label: false)),
          childWhenDragging: Opacity(opacity: 0.3, child: icon(a)),
          child: icon(a),
        );
      },
    );
  }

  Widget icon(Map a, {bool label = true}) => InkWell(
        onTap: () => designChannel.invokeMethod('launch', a['package']),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ValueListenableBuilder(
            valueListenable: badges,
            builder: (_, set, child) => Badge(
                isLabelVisible: set.contains(a['package']), smallSize: 11, child: child),
            child: iconView(a['icon'] as Uint8List, 50 * opts.d('icon', 1)),
          ),
          if (label)
            Text(a['name'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11 * opts.d('label', 1))),
        ]),
      );

  Future<void> allowLocation() async {
    try {
      final m = await designChannel.invokeMapMethod('location');
      final p = prefs;
      if (m == null || p == null) return;
      await p.setDouble('lat', (m['lat'] as num).toDouble());
      await p.setDouble('lon', (m['lon'] as num).toDouble());
      await p.setString('city', m['city'] as String);
      await refreshWeather(p);
    } catch (_) {}
  }

  Widget weather() {
    Map? data;
    try {
      data = jsonDecode(prefs!.getString('weather')!);
    } catch (_) {}
    final now = data?['current'] as Map?;
    final daily = data?['daily'] as Map?;
    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: allowLocation,
      child: Ink(
        height: 132,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(opts.d('card', 22)),
            border: Border.all(color: Colors.white24),
            gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xCC2B3A7A), Color(0xCC101328)])),
        child: now == null
            ? const Row(children: [
                WeatherIcon(code: 2),
                SizedBox(width: 12),
                Expanded(child: Text('اضغط للسماح بالموقع وعرض طقس مدينتك')),
              ])
            : Row(children: [
                WeatherIcon(code: now['weather_code'] as int),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(prefs!.getString('city') ?? '', maxLines: 1),
                        Text(sky(now['weather_code'] as int).$2,
                            style: const TextStyle(color: Colors.white70)),
                        if (daily != null)
                          Text(
                              'العظمى ${(daily['temperature_2m_max'][0] as num).round()}°  الصغرى ${(daily['temperature_2m_min'][0] as num).round()}°',
                              maxLines: 1,
                              style: const TextStyle(fontSize: 11, color: Colors.white70)),
                      ]),
                ),
                Text('${(opts.b('f') ? (now['temperature_2m'] as num) * 9 / 5 + 32 : now['temperature_2m'] as num).round()}°',
                    style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w200)),
              ]),
      ),
    );
  }

  Widget card(Widget child) => Expanded(
      child: Container(height: 104, padding: const EdgeInsets.all(8), decoration: frost(), child: child));

  Widget header() => Column(children: [
        weather(),
        const SizedBox(height: 10),
        StreamBuilder(
            stream: Stream.periodic(const Duration(seconds: 5)),
            builder: (c, _) {
              final now = DateTime.now();
              return Column(children: [
                Text('${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold)),
                Text(MaterialLocalizations.of(c).formatFullDate(now)),
              ]);
            }),
        const SizedBox(height: 30),
        Container(decoration: frost(opts.d('card', 22)), padding: const EdgeInsets.all(8), child: const MediaCard()),
        const SizedBox(height: 10),
      ]);

  Widget indicator() {
    final count = homeData.pages.length;
    final kind = opts.n('dots', 2);
    if (kind == 0) return const SizedBox(height: 6);
    if (kind == 3) return Text('${widget.index + 1} / $count');
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var p = 0; p < count; p++)
        Container(
          margin: const EdgeInsets.all(3),
          width: kind == 1 ? 22 : 7,
          height: kind == 1 ? 3 : 7,
          decoration: BoxDecoration(
              color: p == widget.index ? Colors.white : Colors.white30,
              borderRadius: BorderRadius.circular(4)),
        ),
    ]);
  }

  bool get emptyHome => opts.b('homeEmpty');

  Widget allApps() => InkWell(
        onTap: () {
          if (emptyHome) {
            setState(() => showApps = !showApps);
          } else {
            widget.openApps();
          }
        },
        onLongPress: () {
          final next = !emptyHome;
          opts.set('homeEmpty', next);
          setState(() => showApps = !next);
        },
        child: Container(
            width: 58,
            height: 58,
            decoration: frost(29),
            child: Icon(emptyHome
                ? (showApps ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up)
                : Icons.apps)),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([launcher, homeData, opts]),
        builder: (context, _) {
          if (widget.index >= homeData.pages.length) return const SizedBox();
          final ids = homeData.page(widget.index);
          final place = opts.n('search', 2);
          final first = widget.index == 0;
          final top = place == 4 || (place == 2 && first);
          final bottom = place == 5 || (place == 3 && first);
          final hidden = emptyHome && !showApps;
          return Listener(
            onPointerDown: (e) {
              down = e.position;
              dragging = false;
            },
            onPointerUp: (e) {
              final d = e.position - (down ?? e.position);
              if (dragging || d.dx.abs() >= 80) return;
              if (d.dy < -140) {
                if (hidden) {
                  setState(() => showApps = true);
                } else {
                  widget.openApps();
                }
              } else if (d.dy > 140 && emptyHome && showApps) {
                setState(() => showApps = false);
              }
            },
            child: hidden
                ? Column(children: [
                    const Spacer(),
                    allApps(),
                    const SizedBox(height: 18),
                  ])
                : Column(children: [
                    Expanded(
                      child: ListView(padding: const EdgeInsets.all(14), children: [
                        if (top) SearchBox(),
                        if (first) header(),
                        GridView.count(
                          crossAxisCount: opts.columns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: opts.columns == 4 ? .8 : .68,
                          children: [
                            for (final (i, id) in ids.indexed) slot(i, id),
                            if (first) settingsTile(widget.openSettings, 50),
                          ],
                        ),
                      ]),
                    ),
                    if (bottom)
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: SearchBox()),
                    indicator(),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (final (i, a) in dock.indexed) ...[
                        if (i == 2) allApps(),
                        icon(a, label: false),
                      ],
                      if (dock.length < 3) allApps(),
                    ]),
                    if (place == 1)
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: SearchBox())
                    else
                      const SizedBox(height: 10),
                  ]),
          );
        },
      );
}
