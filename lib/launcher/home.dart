import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core.dart';
import 'anim_overlay.dart';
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
  DateTime? downAt;
  bool dragging = false;
  bool fired = false;
  Timer? longTimer;
  int taps = 0;
  DateTime? lastTap;
  Offset? lastTapPos;
  final path = <Offset>[];
  final sequence = <String>[];
  DateTime? sequenceAt;
  final pointers = <int, Offset>{};
  final pointerStarts = <int, Offset>{};

  @override
  void initState() {
    super.initState();
    start();
  }

  @override
  void dispose() {
    longTimer?.cancel();
    super.dispose();
  }

  Future<void> start() async {
    await launcher.load();
    await opts.load();
    final p = await SharedPreferences.getInstance();
    var list = <Map>[];
    try {
      list = await installedApps();
    } catch (_) {}
    if (list.isEmpty) list = launcher.apps;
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

  void runCustom(String k) {
    final id = opts.v['$k:app'] as String? ?? '';
    if (id.isEmpty) return;
    switch (id) {
      case 'phone:settings':
        designChannel.invokeMethod('phoneSettings');
      case 'phone:drawer':
      case 'phone:search':
        widget.openApps();
      case 'phone:wifi':
        designChannel.invokeMethod('wifiSettings');
      case 'phone:bluetooth':
        designChannel.invokeMethod('bluetoothSettings');
      case 'phone:torch':
        designChannel.invokeMethod('torch');
      case 'phone:airplane':
        designChannel.invokeMethod('airplaneSettings');
      case 'phone:dnd':
        designChannel.invokeMethod('dndSettings');
      case 'phone:brightness':
        designChannel.invokeMethod('brightnessSettings');
      case 'phone:volume':
        designChannel.invokeMethod('volumeSettings');
      case 'phone:battery':
        designChannel.invokeMethod('batterySettings');
      case 'phone:location':
        designChannel.invokeMethod('locationSettings');
      case 'phone:camera':
        designChannel.invokeMethod('camera');
      case 'phone:lock':
        designChannel.invokeMethod('lock');
      default:
        designChannel.invokeMethod('launch', id);
    }
  }

  void runGesture(String k) {
    final action = opts.n(k, 0);
    if (action == 0) return;
    if (opts.b('gVibrate')) HapticFeedback.lightImpact();
    opts.set('gAnimFor', action);
    opts.set('gAnimPlay', DateTime.now().millisecondsSinceEpoch);
    final anim = opts.n('anim:$action', 0);
    if (anim == 0) {
      executeGesture(k, action);
    } else {
      final speed = opts.d('gAnimSpeed', .18).clamp(.08, .6);
      Future.delayed(Duration(milliseconds: (speed * 1000).round()), () {
        if (mounted) executeGesture(k, action);
      });
    }
  }

  void executeGesture(String k, int action) {
    switch (action) {
      case 1:
        widget.openApps();
      case 2:
        widget.openApps();
      case 3:
        widget.openSettings();
      case 4:
        designChannel.invokeMethod('notifications');
      case 5:
        designChannel.invokeMethod('lock');
      case 6:
        widget.openSettings();
      case 7:
        designChannel.invokeMethod('recents');
      case 8:
        homeMenu();
      case 9:
        opts.set('emptyPage', !opts.b('emptyPage'));
      case 11:
        designChannel.invokeMethod('phoneSettings');
      case 12:
        designChannel.invokeMethod('wifiSettings');
      case 13:
        designChannel.invokeMethod('bluetoothSettings');
      case 14:
        designChannel.invokeMethod('torch');
      case 15:
        designChannel.invokeMethod('airplaneSettings');
      case 16:
        designChannel.invokeMethod('dndSettings');
      case 17:
        runCustom(k);
    }
  }

  void record(String step) {
    final now = DateTime.now();
    if (sequenceAt == null ||
        now.difference(sequenceAt!) > const Duration(seconds: 4)) {
      sequence.clear();
    }
    sequenceAt = now;
    sequence.add(step);
    if (sequence.length > 4) sequence.removeAt(0);
    if (sequence.join(',') == 'U,U,T,T' && opts.n('gSecret', 0) != 0) {
      sequence.clear();
      runGesture('gSecret');
    }
  }

  bool drawnGesture() {
    if (path.length < 12) return false;
    var minX = path.first.dx, maxX = minX, minY = path.first.dy, maxY = minY;
    var length = 0.0;
    for (var i = 0; i < path.length; i++) {
      minX = min(minX, path[i].dx);
      maxX = max(maxX, path[i].dx);
      minY = min(minY, path[i].dy);
      maxY = max(maxY, path[i].dy);
      if (i > 0) length += (path[i] - path[i - 1]).distance;
    }
    final w = maxX - minX, h = maxY - minY;
    final straight = (path.last - path.first).distance;
    if (w < 70 || h < 70 || length < straight * 1.6) return false;
    final closed = (path.last - path.first).distance < 70;
    if (closed && opts.n('gCircleApp', 0) != 0) {
      runGesture('gCircleApp');
      return true;
    }
    if (closed && opts.n('gShape', 0) != 0) {
      runGesture('gShape');
      return true;
    }
    if (opts.n('gLetter', 0) != 0) {
      runGesture('gLetter');
      return true;
    }
    if (opts.n('gShape', 0) != 0) {
      runGesture('gShape');
      return true;
    }
    return false;
  }

  void handleSwipe(Offset start, Offset d, Size size) {
    final dist = min(opts.d('gDistance', 120).clamp(50.0, 260.0), 70.0);
    if (d.distance < dist) return;
    fired = true;
    longTimer?.cancel();
    final held = downAt != null &&
        DateTime.now().difference(downAt!) >
            const Duration(milliseconds: 800);
    if (held && opts.n('gSwipeHold', 0) != 0) {
      runGesture('gSwipeHold');
      return;
    }
    final corner = (start.dx < 60 || start.dx > size.width - 60) &&
        start.dy > size.height - 120;
    if (corner && opts.n('gCorner', 0) != 0) {
      runGesture('gCorner');
      return;
    }
    if (start.dx < 28 && d.dx > dist) {
      runGesture('gEdgeLeft');
      return;
    }
    if (start.dx > size.width - 28 && d.dx < -dist) {
      runGesture('gEdgeRight');
      return;
    }
    final diagonal = d.dx.abs() > dist * .6 && d.dy.abs() > dist * .6;
    if (diagonal && opts.n('gDiagonal', 0) != 0) {
      runGesture('gDiagonal');
      return;
    }
    if (d.dy.abs() > d.dx.abs()) {
      if (d.dy < 0) {
        record('U');
        final hour = DateTime.now().hour;
        final timed = (hour >= 6 && hour < 18) ? 'gDay' : 'gNight';
        if (opts.n(timed, 0) != 0) {
          runGesture(timed);
          return;
        }
        runGesture('gUp');
      } else {
        record('D');
        runGesture('gDown');
      }
    } else if (d.dx.abs() >= 50) {
      record(d.dx < 0 ? 'L' : 'R');
      if (opts.n('gMirror', 0) != 0 &&
          ((d.dx > 0 && start.dx > size.width / 2) ||
              (d.dx < 0 && start.dx < size.width / 2))) {
        runGesture('gMirror');
        return;
      }
      runGesture(d.dx < 0 ? 'gLeft' : 'gRight');
    }
  }

  void handleTap(Offset pos, Size size) {
    record('T');
    final now = DateTime.now();
    final sameSpot = lastTapPos != null && (pos - lastTapPos!).distance < 90;
    taps = (lastTap != null &&
            sameSpot &&
            now.difference(lastTap!) < const Duration(milliseconds: 350))
        ? taps + 1
        : 1;
    lastTap = now;
    lastTapPos = pos;
    if (taps == 2 && pos.dy < 110 && opts.n('gEdgeTop', 0) != 0) {
      runGesture('gEdgeTop');
      taps = 0;
      return;
    }
    if (taps == 2 &&
        pos.dy > size.height - 110 &&
        opts.n('gEdgeBottom', 0) != 0) {
      runGesture('gEdgeBottom');
      taps = 0;
      return;
    }
    if (taps == 3) {
      runGesture('gTriple');
      taps = 0;
    } else if (taps == 2 && opts.n('gTriple', 0) == 0) {
      runGesture('gDouble');
      taps = 0;
    } else if (taps == 2) {
      Future.delayed(const Duration(milliseconds: 360), () {
        if (taps == 2) runGesture('gDouble');
        if (taps == 2) taps = 0;
      });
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

  Map? find(String id) =>
      apps.where((a) => a['package'] == id).firstOrNull ??
      launcher.apps.where((a) => a['package'] == id).firstOrNull;

  List<Map> get allAppsList => apps.isNotEmpty ? apps : launcher.apps;

  List<Map> get dock {
    final own = [for (final id in launcher.shownDock) find(id)].nonNulls;
    if (own.isNotEmpty) return own.take(launcher.dockMax).toList();
    return [
      for (final key in ['dialer', 'messag', 'camera', 'chrome', 'whatsapp', 'telegram'])
        allAppsList.where((a) => (a['package'] as String).contains(key)).firstOrNull
    ].nonNulls.take(launcher.dockMax).toList();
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
        for (final a in allAppsList)
          ListTile(
              leading: iconView(a['icon'] as Uint8List, 40),
              title: Text(a['name'] as String),
              onTap: () => Navigator.pop(c, a['package'] as String)),
      ]),
    );
    if (id != null) set(slot, id);
  }

  String appName(Map a) {
    final custom = opts.v['name:${a['package']}'] as String?;
    return (custom == null || custom.isEmpty) ? a['name'] as String : custom;
  }

  void homeMenu() {
    if (opts.b('lock')) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) {
        Widget tool(IconData icon, String label, VoidCallback f) => Expanded(
              child: InkWell(
                onTap: () {
                  Navigator.pop(c);
                  f();
                },
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 46, color: Colors.white),
                  const SizedBox(height: 8),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white)),
                ]),
              ),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tool(Icons.settings_outlined, 'إعدادات', widget.openSettings),
                tool(Icons.widgets_outlined, 'التطبيقات\nالمصغرة', widget.openSettings),
                tool(Icons.palette_outlined, 'السمات', widget.openSettings),
                tool(Icons.image_outlined, 'الخلفيات', widget.openSettings),
              ]),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: const Color(0xFF14141C),
                    borderRadius: BorderRadius.circular(24)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(
                    leading: const Icon(Icons.add_box_outlined),
                    title: const Text('إضافة صفحة'),
                    onTap: () {
                      Navigator.pop(c);
                      homeData.change(() => homeData.pages.add([]));
                    },
                  ),
                  if (widget.index > 0)
                    ListTile(
                      leading: const Icon(Icons.delete_sweep_outlined),
                      title: const Text('حذف هذه الصفحة'),
                      onTap: () {
                        Navigator.pop(c);
                        homeData.change(
                            () => homeData.pages.removeAt(widget.index));
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('قفل سطح المكتب'),
                    onTap: () {
                      Navigator.pop(c);
                      opts.set('lock', true);
                    },
                  ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  void editApp(Map a) {
    final id = a['package'] as String;
    final controller = TextEditingController(text: appName(a));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            icon(a, label: false),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(labelText: 'اسم التطبيق'),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('تغيير الأيقونة من الاستوديو'),
            onTap: () async {
              Navigator.pop(c);
              final path =
                  await designChannel.invokeMethod<String>('pickImage');
              if (path != null) await opts.set('icon:$id', path);
            },
          ),
          ListTile(
            leading: const Icon(Icons.restart_alt),
            title: const Text('استعادة الاسم والأيقونة'),
            onTap: () async {
              Navigator.pop(c);
              await opts.set('name:$id', '');
              await opts.set('icon:$id', '');
            },
          ),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            OutlinedButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () async {
                  Navigator.pop(c);
                  await opts.set('name:$id', controller.text.trim());
                },
                child: const Text('حفظ')),
          ]),
        ]),
      ),
    );
  }

  void novaMenu(int slot, Map a) {
    if (opts.b('lock')) return;
    final id = a['package'] as String;
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (c) => Dialog(
        backgroundColor: const Color(0xFF1B1B26),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: SizedBox(
          width: 280,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              title: Text(appName(a)),
              subtitle: const Text('خيارات التطبيق'),
              leading: icon(a, label: false),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('حذف'),
              onTap: () {
                Navigator.pop(c);
                set(slot, '');
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('معلومات عن التطبيق'),
              onTap: () {
                Navigator.pop(c);
                designChannel.invokeMethod('appInfo', id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('تعديل'),
              onTap: () {
                Navigator.pop(c);
                editApp(a);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('استبدال'),
              onTap: () {
                Navigator.pop(c);
                pick(slot);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('إلغاء التثبيت'),
              onTap: () {
                Navigator.pop(c);
                designChannel.invokeMethod('uninstall', id);
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget slot(int i, String id) {
    final a = find(id);
    return DragTarget<int>(
      onAcceptWithDetails: (d) {
        if (d.data == i || opts.b('lock')) return;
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
        return GestureDetector(
          onLongPress: () => novaMenu(i, a),
          onVerticalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -250 && opts.n('gAppUp', 0) != 0) runGesture('gAppUp');
            if (v > 250 && opts.n('gAppDown', 0) != 0) {
              runGesture('gAppDown');
            }
          },
          child: Draggable<int>(
            data: i,
            onDragStarted: () => dragging = true,
            feedback: Material(type: MaterialType.transparency, child: icon(a, label: false)),
            childWhenDragging: Opacity(opacity: 0.3, child: icon(a)),
            child: icon(a),
          ),
        );
      },
    );
  }

  Widget icon(Map a, {bool label = true, double? size, bool glow = false}) {
    final s = size ?? 50 * opts.d('icon', 1);
    final raw = opts.v['icon:${a['package']}'] as String?;
    final custom = (raw == null || raw.isEmpty) ? null : raw;
    final accent = hueColor(opts.d('dkAccentHue', 280), .9, .65);
    return InkWell(
      onTap: () => designChannel.invokeMethod('launch', a['package']),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ValueListenableBuilder(
          valueListenable: badges,
          builder: (_, set, child) => Badge(
              isLabelVisible: set.contains(a['package']), smallSize: 11, child: child),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(s * .3),
              boxShadow: [
                if (glow)
                  BoxShadow(color: accent, blurRadius: 18, spreadRadius: 2),
              ],
            ),
            child: custom == null
                ? iconView(a['icon'] as Uint8List, s)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(s * .28),
                    child: Image.file(File(custom),
                        width: s,
                        height: s,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            iconView(a['icon'] as Uint8List, s)),
                  ),
          ),
        ),
        if (label)
          Text(appName(a),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11 * opts.d('label', 1))),
      ]),
    );
  }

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

  bool get emptyPage => opts.b('emptyPage') || opts.b('homeEmpty');
  bool get hideSearch => emptyPage || opts.b('hideSearch');
  bool get hideDock => emptyPage || opts.b('hideDock');

  Widget allApps(double s) => InkWell(
        onTap: widget.openApps,
        child: Container(
            width: s,
            height: s,
            decoration: frost(s / 2),
            child: Icon(Icons.apps, size: s * .5)),
      );

  Widget dockBar() {
    final items = dock;
    final count = items.length + 1;
    final base = (opts.b('dkMatchHome', true) ? 50 * opts.d('icon', 1) : 50.0) *
        opts.d('dkSize', 1).clamp(.7, 1.3);
    final bg = hueColor(opts.d('dkHue', 260), opts.d('dkSat', .3),
            opts.d('dkLight', .18))
        .withAlpha((255 * (1 - opts.d('dkClear', .35))).round());
    final accent = hueColor(opts.d('dkAccentHue', 280), .9, .65);
    final floating = opts.b('dkFloat', true);
    final bgImage = opts.v['dkBgImage'] as String? ?? '';
    return LiveFx(builder: (t) {
      Widget cell(int i, Widget Function(double s) make) {
        final mid = (count - 1) / 2;
        final wave = opts.b('dkWave', true);
        final near = 1 - (i - mid).abs() / count;
        final lift = wave ? near * 14 * t : 0.0;
        final s = base *
            (wave ? 1 + near * .22 * t : 1) *
            (opts.b('dkBreathe') ? 1 + .04 * sin(t * pi * 2 + i) : 1);
        return Transform.translate(
          offset: Offset(0, -lift),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            make(s),
            if (opts.b('dkMirror'))
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.rotationX(pi),
                child: Opacity(
                    opacity: .28,
                    child: SizedBox(
                        height: s * .45,
                        child: OverflowBox(
                            maxHeight: s,
                            alignment: Alignment.topCenter,
                            child: make(s)))),
              ),
          ]),
        );
      }

      final cells = <Widget>[];
      var at = 0;
      for (final (i, a) in items.indexed) {
        if (i == (items.length / 2).ceil()) {
          cells.add(cell(at++, (s) => allApps(s)));
        }
        cells.add(cell(
            at++,
            (s) => Column(mainAxisSize: MainAxisSize.min, children: [
                  icon(a, label: false, size: s, glow: opts.b('dkIconGlow')),
                  if (opts.b('dkLabels'))
                    Text(appName(a),
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 11 * opts.d('dkLabelSize', 1),
                            fontWeight: opts.b('dkLabelBold')
                                ? FontWeight.bold
                                : FontWeight.normal,
                            shadows: [
                              if (opts.b('dkLabelShadow', true))
                                const Shadow(color: Colors.black, blurRadius: 4),
                            ])),
                ])));
      }
      if (items.length < 2) cells.add(cell(at, (s) => allApps(s)));

      return Container(
        margin: EdgeInsets.fromLTRB(
            floating ? 18 : 0, 6, floating ? 18 : 0, floating ? 14 : 0),
        padding: EdgeInsets.symmetric(
            horizontal: 10, vertical: opts.d('dkPad', 10).clamp(2.0, 24.0)),
        decoration: BoxDecoration(
          color: opts.b('dkBg', true) ? bg : Colors.transparent,
          image: bgImage.isEmpty
              ? null
              : DecorationImage(
                  image: FileImage(File(bgImage)),
                  fit: BoxFit.cover,
                  opacity: 1 - opts.d('dkClear', .35).clamp(0.0, 1.0),
                ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(opts.d('dkRtl', 28).clamp(0.0, 48.0)),
            topRight: Radius.circular(opts.d('dkRtr', 28).clamp(0.0, 48.0)),
            bottomLeft: Radius.circular(opts.d('dkRbl', 28).clamp(0.0, 48.0)),
            bottomRight: Radius.circular(opts.d('dkRbr', 28).clamp(0.0, 48.0)),
          ),
          border: opts.b('dkOutline') ? Border.all(color: accent, width: 2) : null,
          boxShadow: [
            if (opts.b('dkShadow', true))
              const BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 6)),
            if (opts.b('dkGlow'))
              BoxShadow(color: accent, blurRadius: 26, spreadRadius: 2),
          ],
        ),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: cells),
      );
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([launcher, homeData, opts]),
        builder: (context, _) {
          if (widget.index >= homeData.pages.length) return const SizedBox();
          final ids = homeData.page(widget.index);
          final place = opts.n('search', 2);
          final first = widget.index == 0;
          final top = !hideSearch && (place == 4 || (place == 2 && first));
          final bottom = !hideSearch && (place == 5 || (place == 3 && first));
          final size = MediaQuery.sizeOf(context);
          return AnimOverlay(
            child: Listener(
            onPointerDown: (e) {
              pointers[e.pointer] = e.position;
              pointerStarts[e.pointer] = e.position;
              if (pointers.length == 1) {
                down = e.position;
                downAt = DateTime.now();
                dragging = false;
                fired = false;
                path
                  ..clear()
                  ..add(e.position);
                longTimer?.cancel();
                longTimer = Timer(const Duration(milliseconds: 280), () {
                  if (fired || dragging || pointers.isEmpty) return;
                  fired = true;
                  if (opts.n('gLongLevels', 0) != 0) {
                    runGesture('gLongLevels');
                  } else if (opts.n('gLongEmpty', 0) == 0) {
                    homeMenu();
                  } else {
                    runGesture('gLongEmpty');
                  }
                });
              }
            },
            onPointerMove: (e) {
              pointers[e.pointer] = e.position;
              if (pointers.length != 1 || fired || dragging) return;
              path.add(e.position);
              final from = down ?? e.position;
              final d = e.position - from;
              if (d.distance > 18) longTimer?.cancel();
              final drawing = opts.n('gLetter', 0) != 0 ||
                  opts.n('gShape', 0) != 0 ||
                  opts.n('gCircleApp', 0) != 0;
              if (!drawing || d.distance < 160) {
                handleSwipe(from, d, size);
              }
            },
            onPointerUp: (e) {
              longTimer?.cancel();
              final start = pointerStarts.remove(e.pointer) ?? e.position;
              pointers.remove(e.pointer);
              if (pointerStarts.isNotEmpty) {
                final otherStart = pointerStarts.values.first;
                final otherNow = pointers.values.firstOrNull ?? otherStart;
                final a = e.position - start;
                final b = otherNow - otherStart;
                if (a.dy * b.dy < -2500 && opts.n('gOpposite', 0) != 0) {
                  runGesture('gOpposite');
                }
                return;
              }
              if (dragging || fired) return;
              final from = down ?? start;
              final d = e.position - from;
              if (d.distance < 24) {
                handleTap(e.position, size);
              } else if (!drawnGesture()) {
                handleSwipe(from, d, size);
              }
            },
            onPointerCancel: (e) {
              longTimer?.cancel();
              pointers.remove(e.pointer);
              pointerStarts.remove(e.pointer);
            },
            child: emptyPage
                ? const SizedBox.expand()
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
                    if (launcher.dockOn && !hideDock) dockBar(),
                    if (!hideSearch && place == 1)
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: SearchBox())
                    else
                      const SizedBox(height: 10),
                  ]),
            ),
          );
        },
      );
}
