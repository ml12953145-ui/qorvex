import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

const homeDeleteFxNames = [
  'تفتيت تراب', 'انفجار جسيمات', 'احتراق', 'تجميد وتكسير', 'ثقب أسود',
  'دوّامة', 'ذوبان', 'تمزيق ورق', 'بالون', 'برق', 'بدون حركة',
];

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
  int? deleting;
  Map? deletingApp;
  bool? barsHidden;
  int? fxAnim;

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

  void set(int slot, String id) => homeData.change(() {
        final list = homeData.page(widget.index);
        list[slot] = id;
        homeData.pages[widget.index] = list;
      });

  // The icon plays its delete animation first, then the slot empties.
  void deleteApp(int slot, Map a) {
    final id = a['package'] as String;
    final mode = opts.n('homeDeleteFx', 0).clamp(0, 10);
    void finish() {
      set(slot, '');
      if (mounted) {
        setState(() {
          deleting = null;
          deletingApp = null;
        });
        if (opts.b('lookUndo', true)) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('اتحذف ${appName(a)} من الشاشة الرئيسية'),
            action: SnackBarAction(
                label: 'تراجع', onPressed: () => set(slot, id)),
          ));
        }
      }
    }

    if (mode == 10) {
      finish();
      return;
    }
    setState(() {
      deleting = slot;
      deletingApp = a;
    });
    Future.delayed(const Duration(milliseconds: 780), finish);
  }

  void applyBars() {
    final hide = opts.b('lookHideStatus');
    if (barsHidden == hide) return;
    barsHidden = hide;
    SystemChrome.setEnabledSystemUIMode(
        hide ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor:
          opts.b('lookStatusClear', true) ? Colors.transparent : Colors.black,
      systemNavigationBarColor:
          opts.b('lookNavClear', true) ? Colors.transparent : Colors.black,
      statusBarIconBrightness: switch (opts.n('lookDarkIcons', 0)) {
        1 => Brightness.dark,
        2 => Brightness.light,
        _ => Brightness.light,
      },
    ));
  }

  // Gestures from gesture_options.dart, executed for real on home.
  bool runGesture(String key) {
    final action = opts.n(key, 0);
    if (action == 0) return false;
    if (opts.b('gVibrate')) HapticFeedback.mediumImpact();
    final anim = opts.n('anim:$action', 0);
    if (anim != 0 && mounted) {
      setState(() => fxAnim = anim);
      Future.delayed(
          Duration(milliseconds: (opts.d('gAnimSpeed', .18) * 1000).round()),
          () {
        if (mounted) setState(() => fxAnim = null);
      });
    }
    switch (action) {
      case 1: // drawer
      case 2: // search
      case 6: // summary
      case 7: // recents
      case 8: // previews
        widget.openApps();
      case 3:
        widget.openSettings();
      case 9: // empty design page
        homeData.change(() => homeData.pages.add([]));
      case 11:
        designChannel.invokeMethod('systemSettings');
      case 17: // custom app or phone shortcut
        final id = opts.v['$key:app'] as String? ?? '';
        if (id == 'phone:drawer' || id == 'phone:search') {
          widget.openApps();
        } else if (id == 'phone:settings') {
          designChannel.invokeMethod('systemSettings');
        } else if (id.startsWith('phone:')) {
          designChannel.invokeMethod('systemSettings');
        } else if (id.isNotEmpty) {
          designChannel.invokeMethod('launch', id);
        }
      default:
        // Notifications, lock, wifi and friends need native support;
        // open the drawer instead of doing nothing silently.
        widget.openApps();
    }
    return true;
  }

  bool swipeGesture(Offset start, Offset delta) {
    final dist = opts.d('gDistance', 120);
    final width = MediaQuery.sizeOf(context).width;
    if (start.dx < 28 && delta.dx > dist * .6) {
      return runGesture('gEdgeLeft');
    }
    if (start.dx > width - 28 && delta.dx < -dist * .6) {
      return runGesture('gEdgeRight');
    }
    if (delta.dy < -dist && delta.dx.abs() < delta.dy.abs()) {
      return runGesture('gUp');
    }
    if (delta.dy > dist && delta.dx.abs() < delta.dy.abs()) {
      return runGesture('gDown');
    }
    if (delta.dx < -dist && delta.dy.abs() < delta.dx.abs()) {
      return runGesture('gLeft');
    }
    if (delta.dx > dist && delta.dy.abs() < delta.dx.abs()) {
      return runGesture('gRight');
    }
    return false;
  }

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
                deleteApp(slot, a);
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
    if (deleting == i && deletingApp != null) {
      return _DeleteFx(
        mode: opts.n('homeDeleteFx', 0).clamp(0, 10),
        power: opts.d('homeDeletePower', 1).clamp(.4, 2.0),
        child: icon(deletingApp!),
      );
    }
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

  Widget icon(Map a, {bool label = true}) {
    final size = 50 * opts.d('icon', 1);
    final raw = opts.v['icon:${a['package']}'] as String?;
    final custom = (raw == null || raw.isEmpty) ? null : raw;
    return InkWell(
      onTap: () => designChannel.invokeMethod('launch', a['package']),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ValueListenableBuilder(
          valueListenable: badges,
          builder: (_, set, child) => Badge(
              isLabelVisible: set.contains(a['package']), smallSize: 11, child: child),
          child: custom == null
              ? iconView(a['icon'] as Uint8List, size)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(size * .28),
                  child: Image.file(File(custom),
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          iconView(a['icon'] as Uint8List, size)),
                ),
        ),
        if (label && opts.b('labelOn', true))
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

  bool get emptyHome => opts.b('homeEmpty');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([launcher, homeData, opts]),
        builder: (context, _) {
          applyBars();
          if (widget.index >= homeData.pages.length) return const SizedBox();
          final ids = homeData.page(widget.index);
          final first = widget.index == 0;
          final hidden = emptyHome;
          final body = hidden
              ? Column(children: [
                  const Spacer(),
                  indicator(),
                  if (!opts.b('lookHideSearch'))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: SearchBox(),
                    ),
                  const SizedBox(height: 10),
                ])
              : Column(children: [
                  Expanded(
                    child: ListView(
                        padding: EdgeInsets.all(opts.d('pad', 14)),
                        children: [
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
                  indicator(),
                  if (!opts.b('lookHideSearch'))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: SearchBox(),
                    ),
                  const SizedBox(height: 10),
                ]);
          return Listener(
            onPointerDown: (e) {
              down = e.position;
              dragging = false;
            },
            onPointerUp: (e) {
              final start = down ?? e.position;
              final d = e.position - start;
              if (dragging) return;
              if (swipeGesture(start, d)) return;
              if (d.dx.abs() >= 80 || !opts.swipeDrawer) return;
              final dir = opts.swipeDir;
              if (d.dy < -90 && dir != 1) widget.openApps();
              if (d.dy > 90 && dir != 0) widget.openApps();
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onLongPress: homeMenu,
              onDoubleTap: () => runGesture('gDouble'),
              child: Stack(children: [
                body,
                if (fxAnim != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _GestureFx(
                        anim: fxAnim!,
                        seconds: opts.d('gAnimSpeed', .18),
                      ),
                    ),
                  ),
              ]),
            ),
          );
        },
      );
}

// Gesture animation overlay, same modes as the preview.
class _GestureFx extends StatelessWidget {
  const _GestureFx({required this.anim, required this.seconds});
  final int anim;
  final double seconds;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: (seconds * 1000).round()),
        builder: (_, t, __) {
          final move = Curves.easeInOut.transform(t);
          return GridView.builder(
            padding: const EdgeInsets.all(28),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4, mainAxisExtent: 92),
            itemCount: 16,
            itemBuilder: (_, i) {
              final wave = sin(t * pi * 2 + i * .7);
              final (scale, angle, offset, opacity) = switch (anim) {
                1 => (1 + .5 * sin(t * pi), 0.0,
                    Offset((i % 4 - 1.5) * 26 * sin(t * pi),
                        (i ~/ 4 - 1.5) * 26 * sin(t * pi)), 1.0),
                2 => (1.0, 0.0, Offset(0, wave * 16), 1.0),
                3 => (.6 + .4 * move, 0.0, Offset.zero, move),
                4 => (1.0, (1 - move) * .5, Offset((1 - move) * 120, 0), move),
                5 => (1.0, 0.0, Offset(0, (1 - move) * (60 + i * 18)), move),
                6 => (1.0, (1 - move) * 3.14, Offset.zero, move),
                7 => (1.0, 0.0, Offset.zero, .25 + .75 * move),
                8 => (1.0, 0.0, Offset(0, (1 - move) * 180), move),
                9 => (1 + .18 * sin(t * pi * 2), 0.0, Offset.zero, 1.0),
                _ => (1.0, 0.0, Offset.zero, 1.0),
              };
              return Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: offset,
                  child: Transform.rotate(
                    angle: angle,
                    child: Transform.scale(
                      scale: scale,
                      child: Center(
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                              color: Colors.white.withAlpha(70),
                              borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
}

// Delete animation for a home icon.
class _DeleteFx extends StatelessWidget {
  const _DeleteFx({required this.mode, required this.power, required this.child});
  final int mode;
  final double power;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 780),
        curve: Curves.easeIn,
        builder: (_, t, child) {
          final left = 1 - t;
          Widget body = Opacity(opacity: left.clamp(0.0, 1.0), child: child);
          body = switch (mode) {
            1 => Transform.scale(scale: 1 + t * .5 * power, child: body),
            2 => Transform.translate(
                offset: Offset(0, -t * 14 * power),
                child: Transform.scale(scale: left, child: body)),
            3 => Transform.rotate(angle: t * .25, child: body),
            4 => Transform.rotate(
                angle: t * pi * 2 * power,
                child: Transform.scale(scale: left, child: body)),
            5 => Transform.rotate(
                angle: t * pi * 3,
                child: Transform.scale(scale: left * left, child: body)),
            6 => Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(1 + t * .4, left, 1),
                child: body),
            7 => Transform.translate(
                offset: Offset(t * 30 * power, -t * 10),
                child: Transform.rotate(angle: t * .6, child: body)),
            8 => Transform.translate(
                offset: Offset(sin(t * 9) * 6, -t * t * 90 * power),
                child: Transform.scale(scale: 1 + sin(t * pi) * .35, child: body)),
            9 => Transform.scale(
                scale: t < .25 ? 1 + t : left,
                child: Opacity(
                    opacity: t < .25 ? 1 : left, child: child)),
            _ => Transform.translate(
                offset: Offset(sin(t * 22) * 2 * power, t * t * 26 * power),
                child: Transform.scale(scale: 1 - t * .25, child: body)),
          };
          if (mode > 3 && mode != 9) return body;
          return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            body,
            Positioned.fill(
              child: CustomPaint(painter: _CrumblePainter(t, mode, power)),
            ),
          ]);
        },
        child: child,
      );
}

class _CrumblePainter extends CustomPainter {
  _CrumblePainter(this.t, this.mode, this.power);
  final double t;
  final int mode;
  final double power;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 8);
    final paint = Paint();
    for (var i = 0; i < 46; i++) {
      final seed = (i * 73 % 100) / 100;
      final seed2 = (i * 37 % 100) / 100;
      final angle = seed * pi * 2;
      final Offset at;
      final double radius;
      if (mode == 0) {
        at = center +
            Offset((seed - .5) * size.width * .8,
                (seed2 - .5) * 34 + t * t * (46 + seed * 40) * power);
        radius = (1 - t) * (2 + seed2 * 4);
        paint.color = Color.lerp(const Color(0xFF8A6A48),
                const Color(0xFF5C4630), seed)!
            .withAlpha(((1 - t) * 255).round());
      } else if (mode == 1) {
        at = center +
            Offset(cos(angle) * t * 52 * power, sin(angle) * t * 52 * power);
        radius = (1 - t) * 3.4;
        paint.color = HSVColor.fromAHSV(1 - t, seed * 360, .85, .95).toColor();
      } else if (mode == 2) {
        at = center +
            Offset((seed - .5) * 44 + sin(t * 7 + i) * 5,
                18 - t * (52 + seed2 * 34) * power);
        radius = (1 - t) * (2 + seed * 3);
        paint.color = Color.lerp(Colors.orange, Colors.grey, t)!
            .withAlpha(((1 - t) * 255).round());
      } else if (mode == 9) {
        if (t > .45) return;
        paint
          ..color = Colors.yellowAccent
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke;
        final path = Path()..moveTo(center.dx, center.dy - 52);
        for (var s = 1; s <= 5; s++) {
          path.lineTo(center.dx + (s.isOdd ? -9 : 9) * seed,
              center.dy - 52 + s * 12);
        }
        canvas.drawPath(path, paint);
        return;
      } else {
        at = center +
            Offset((seed - .5) * size.width * .85,
                (seed2 - .5) * 30 + t * t * 58 * power);
        radius = (1 - t) * (1.6 + seed * 2.6);
        paint.color =
            Colors.lightBlueAccent.withAlpha(((1 - t) * 230).round());
      }
      if (radius > 0) canvas.drawCircle(at, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_CrumblePainter old) => old.t != t;
}
