import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core.dart';
import 'config.dart';
import 'icon.dart';

final opts = HomeOptions();

const searchPlaces = ['لا شيء', 'المرسى (تحت الرموز)', 'أعلى الأولى', 'أسفل الأولى', 'أعلى كل صفحة', 'أسفل كل صفحة'];
const effects = ['لا شيء', 'مكعب', 'بطاقة', 'أكورديون', 'أسطوانة', 'أكورديون 3D', 'تبديل', 'انعكاس', 'مكتبة', 'دوران', 'الموجة الحية'];
const indicators = ['لا شيء', 'خط', 'نقاط', 'أرقام'];
const wallMoves = ['ثابتة', 'انزلاق حي', 'تنفس لوني', 'موجة قطبية', 'غبار نجمي'];
const zoomModes = ['بدون', 'تكبير', 'تصغير', 'نبضة قلب', 'دوران خفيف', 'تلاشي', 'موجة تكبير'];
const glowModes = ['ثابت', 'نابض', 'قوس قزح', 'بلون الرمز', 'موجة صفوف'];
const barPresets = [(0.0, 0.0, 0.0), (0.0, 0.0, 1.0), (228.0, .65, .22), (262.0, .55, .32), (338.0, .6, .3), (160.0, .65, .18)];

Color hueColor(double hue, [double sat = .7, double light = .5]) =>
    HSLColor.fromAHSL(1, hue % 360, sat.clamp(0.0, 1.0), light.clamp(0.0, 1.0)).toColor();

const sampleApps = [
  (Icons.call, Color(0xFF22C55E), 'الهاتف'),
  (Icons.camera_alt, Color(0xFF64748B), 'الكاميرا'),
  (Icons.photo, Color(0xFFF59E0B), 'الصور'),
  (Icons.music_note, Color(0xFFEF4444), 'الموسيقى'),
  (Icons.chat, Color(0xFF25D366), 'الرسائل'),
  (Icons.language, Color(0xFF3B82F6), 'المتصفح'),
  (Icons.mail, Color(0xFFEA4335), 'البريد'),
  (Icons.map, Color(0xFF10B981), 'الخرائط'),
  (Icons.shopping_bag, Color(0xFFF97316), 'المتجر'),
  (Icons.settings, Color(0xFF6B7280), 'الإعدادات'),
  (Icons.play_circle, Color(0xFFFF0000), 'الفيديو'),
  (Icons.cloud, Color(0xFF38BDF8), 'الطقس'),
  (Icons.calendar_month, Color(0xFF8B2CF5), 'التقويم'),
  (Icons.alarm, Color(0xFF0EA5A4), 'المنبه'),
  (Icons.folder, Color(0xFFF59E0B), 'الملفات'),
  (Icons.note, Color(0xFFEC4899), 'الملاحظات'),
  (Icons.lock, Color(0xFF1F2937), 'القفل'),
  (Icons.star, Color(0xFFFFC53D), 'المفضلة'),
  (Icons.headphones, Color(0xFF7B3FF2), 'الصوت'),
  (Icons.wifi, Color(0xFF0EA5A4), 'الشبكة'),
  (Icons.battery_full, Color(0xFF22C55E), 'البطارية'),
  (Icons.bluetooth, Color(0xFF3B82F6), 'بلوتوث'),
  (Icons.print, Color(0xFF64748B), 'الطابعة'),
  (Icons.tv, Color(0xFF111827), 'التلفاز'),
  (Icons.watch, Color(0xFFEC4899), 'الساعة'),
  (Icons.fitness_center, Color(0xFFEF4444), 'الرياضة'),
  (Icons.book, Color(0xFFF59E0B), 'الكتب'),
  (Icons.flight, Color(0xFF38BDF8), 'السفر'),
  (Icons.restaurant, Color(0xFFF97316), 'الطعام'),
  (Icons.pets, Color(0xFF8B5CF6), 'الحيوانات'),
  (Icons.school, Color(0xFF14503F), 'التعليم'),
  (Icons.work, Color(0xFF334155), 'العمل'),
  (Icons.home, Color(0xFF0EA5A4), 'المنزل'),
  (Icons.favorite, Color(0xFFEC4899), 'الصحة'),
  (Icons.lightbulb, Color(0xFFFFC53D), 'الأفكار'),
  (Icons.games, Color(0xFF7B3FF2), 'الألعاب'),
];

class HomeOptions extends ChangeNotifier {
  Map<String, dynamic> v = {};
  int n(String k, int d) => (v[k] as num?)?.toInt() ?? d;
  double d(String k, double def) => (v[k] as num?)?.toDouble() ?? def;
  bool b(String k, [bool def = false]) => v[k] as bool? ?? def;

  int get columns => n('cols', 4).clamp(4, 6);
  int get rows => n('rows', 5).clamp(4, 6);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      v = jsonDecode(p.getString('homeopts') ?? '{}');
    } catch (_) {}
    notifyListeners();
  }

  Future<void> set(String k, Object value) async {
    v[k] = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('homeopts', jsonEncode(v));
  }
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key});
  @override
  Widget build(BuildContext context) {
    final alpha = (255 * (1 - opts.d('clear', .4))).round();
    final bg = hueColor(opts.d('bgHue', 0), opts.d('bgSat', 0), opts.d('bgLight', 0));
    final bg2 = hueColor(opts.d('bgHue2', 190), opts.d('bgSat2', .7).clamp(.3, 1.0),
        opts.d('bgLight2', .4).clamp(.25, .65));
    final bg1 = hueColor(opts.d('bgHue', 260), opts.d('bgSat', .7).clamp(.3, 1.0),
        opts.d('bgLight', .35).clamp(.25, .65));
    final grad = opts.b('bgGrad');
    final fg = hueColor(opts.d('textHue', 0), opts.d('textSat', 0), opts.d('textLight', 1));
    final wire = opts.b('wire');
    final now = DateTime.now();
    final angle = opts.n('bgAngle', 0);
    final mix = opts.d('bgMix', .5).clamp(.15, .85);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          color: wire || grad ? Colors.transparent : bg.withAlpha(alpha),
          gradient: wire || !grad
              ? null
              : LinearGradient(
                  begin: [Alignment.centerLeft, Alignment.topLeft, Alignment.topCenter, Alignment.bottomLeft][angle],
                  end: [Alignment.centerRight, Alignment.bottomRight, Alignment.bottomCenter, Alignment.topRight][angle],
                  colors: [bg1.withAlpha(alpha), Color.lerp(bg1, bg2, .5)!.withAlpha(alpha), bg2.withAlpha(alpha)],
                  stops: [0, mix, 1]),
          borderRadius: BorderRadius.circular(opts.d('radius', 22)),
          border: Border.all(color: wire ? fg : Colors.white24),
          boxShadow: [if (opts.b('shadow')) const BoxShadow(color: Colors.black54, blurRadius: 14, offset: Offset(0, 6))]),
      child: TextField(
        style: TextStyle(
            color: fg,
            fontSize: 14 * opts.d('textSize', 1).clamp(.7, 1.4),
            fontWeight: opts.b('textBold') ? FontWeight.bold : FontWeight.normal,
            letterSpacing: opts.d('textSpace', 0).clamp(0.0, 3.0)),
        textInputAction: TextInputAction.search,
        onSubmitted: (q) => designChannel.invokeMethod('openUrl',
            Uri.https('www.google.com', '/search', {'q': q}).toString()),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: opts.b('hideHint') ? '' : 'البحث هنا...',
          hintStyle: TextStyle(color: fg.withAlpha(170)),
          prefixIcon: opts.b('hideLogo')
              ? null
              : Center(
                  widthFactor: 1.6,
                  child: Text('G',
                      style: TextStyle(
                          fontSize: 22 * opts.d('logoSize', 1).clamp(.6, 1.5),
                          fontWeight: FontWeight.bold,
                          color: opts.b('mono')
                              ? hueColor(opts.d('logoHue', 0), opts.d('logoSat', 0), opts.d('logoLight', 1))
                              : const Color(0xFF4285F4)))),
          suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
            if (opts.b('weather'))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.wb_sunny, color: Color(0xFFFFC53D), size: 20),
                  const SizedBox(width: 2),
                  Text(opts.b('f') ? '64°' : '18°', style: TextStyle(color: fg)),
                ]),
              ),
            if (opts.b('date'))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text('${now.day}/${now.month}',
                    style: TextStyle(color: fg, fontSize: 13)),
              ),
            if (opts.b('voice', true))
              IconButton(icon: Icon(Icons.mic, color: fg), onPressed: () => designChannel.invokeMethod('voice')),
            if (opts.b('store'))
              IconButton(icon: Icon(Icons.shop, color: fg),
                  onPressed: () => designChannel.invokeMethod('launch', 'com.android.vending')),
          ]),
        ),
      ),
    );
  }
}

class LiveWallpaper extends StatefulWidget {
  const LiveWallpaper({super.key, required this.child});
  final Widget child;
  @override
  State<LiveWallpaper> createState() => _LiveWallpaperState();
}

class _LiveWallpaperState extends State<LiveWallpaper> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 6))
    ..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (context, child) {
          final mode = opts.b('wallScroll') ? opts.n('wallMove', 1) : 0;
          final t = mode == 0 ? 0.0 : c.value * opts.d('wallPower', 1).clamp(0.0, 1.0);
          final top = switch (mode) {
            1 => Color.lerp(const Color(0xFF3B1D6E), const Color(0xFF0E3A5D), t)!,
            2 => hueColor(260 + 70 * t, .65, .22 + .08 * t),
            3 => hueColor(190 + 150 * t, .8, .25),
            4 => Color.lerp(const Color(0xFF12082E), const Color(0xFF2A1052), t)!,
            _ => const Color(0xFF3B1D6E),
          };
          final bottom = switch (mode) {
            3 => hueColor(320 - 120 * t, .7, .12),
            2 => hueColor(320 - 60 * t, .6, .08),
            _ => const Color(0xFF0B0B12),
          };
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1 + 2 * t, -1),
                end: Alignment(1 - 2 * t, 1),
                colors: [top, bottom],
              ),
            ),
            child: Stack(children: [
              if (mode == 4)
                Positioned.fill(child: CustomPaint(painter: _Stars(t))),
              child!,
            ]),
          );
        },
        child: widget.child,
      );
}

class _Stars extends CustomPainter {
  _Stars(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white;
    for (var i = 0; i < 70; i++) {
      final x = (i * 73 % 100) / 100 * size.width;
      final y = ((i * 37 % 100) / 100 + t * .05 * (i % 3 + 1)) % 1 * size.height;
      p.color = Colors.white.withAlpha((90 + 140 * ((i + t * 10) % 1)).round());
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 2.2 : 1.2, p);
    }
  }

  @override
  bool shouldRepaint(_Stars old) => old.t != t;
}

class LiveFx extends StatefulWidget {
  const LiveFx({super.key, required this.builder});
  final Widget Function(double t) builder;
  @override
  State<LiveFx> createState() => _LiveFxState();
}

class _LiveFxState extends State<LiveFx> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: c, builder: (context, _) => widget.builder(c.value));
}

Widget pageEffect(int effect, double t, Widget child) {
  if (effect == 0 || t == 0) return child;
  final a = t.clamp(-1.0, 1.0), abs = a.abs();
  final m = Matrix4.identity()..setEntry(3, 2, .0012);
  var align = Alignment.center;
  switch (effect) {
    case 1: m.rotateY(-a * pi / 2); align = a > 0 ? Alignment.centerLeft : Alignment.centerRight;
    case 2: final s = 1 - abs * .25; m.multiply(Matrix4.diagonal3Values(s, s, 1));
    case 3: m.multiply(Matrix4.diagonal3Values(1 - abs, 1, 1)); align = a > 0 ? Alignment.centerLeft : Alignment.centerRight;
    case 4: m.rotateY(a * pi / 3);
    case 5: m.rotateY(a * pi / 2.5); align = a > 0 ? Alignment.centerLeft : Alignment.centerRight;
    case 6: m.multiply(Matrix4.translationValues(0, abs * 250, 0));
    case 7: m.rotateY(a * pi);
    case 8: m.multiply(Matrix4.translationValues(0, -abs * 80, 0)); m.rotateZ(a * .15);
    case 9: m.rotateZ(-a * pi / 4); align = Alignment.bottomCenter;
    case 10:
      final wave = sin(abs * pi);
      m.multiply(Matrix4.translationValues(0, -wave * 46, 0));
      m.multiply(Matrix4.skewX(a * .28));
      m.rotateZ(a * .10);
      final s = 1 - wave * .07;
      m.multiply(Matrix4.diagonal3Values(s, 1 + wave * .05, 1));
      align = a > 0 ? Alignment.centerLeft : Alignment.centerRight;
  }
  return Opacity(opacity: (1 - abs * .6).clamp(0.0, 1.0), child: Transform(transform: m, alignment: align, child: child));
}

class HomeSettingsPage extends StatelessWidget {
  const HomeSettingsPage({super.key});

  Widget card(IconData icon, Color color, String title, String subtitle,
          {Widget? trailing, Widget? child}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B26).withAlpha(220),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withAlpha(18)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.white.withAlpha(150))),
                ]),
              ),
              if (trailing != null) trailing,
            ]),
            if (child != null) ...[const SizedBox(height: 12), child],
          ]),
        ),
      );

  Widget chips(List<String> labels, int value, void Function(int) set) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (i, l) in labels.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                  label: Text(l), selected: i == value, onSelected: (_) => set(i)),
            ),
        ]),
      );

  Widget pick(IconData icon, Color color, String title, String subtitle,
          List<String> labels, int value, void Function(int) set) =>
      card(icon, color, title, subtitle, child: chips(labels, value, set));

  Widget slide(IconData icon, Color color, String title, String subtitle, String k,
      double def, double min, double max, String Function(double) show) {
    final x = opts.d(k, def).clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(12)),
          child: Text(show(x), style: const TextStyle(fontSize: 13)),
        ),
        child: Row(children: [
          const Text('صغير', style: TextStyle(fontSize: 12)),
          Expanded(
            child: Slider(value: x, min: min, max: max, onChanged: (v) => opts.set(k, v)),
          ),
          const Text('كبير', style: TextStyle(fontSize: 12)),
        ]));
  }

  Widget toggle(IconData icon, Color color, String title, String subtitle, String k,
          [bool def = false]) =>
      card(icon, color, title, subtitle,
          trailing: Switch(value: opts.b(k, def), onChanged: (v) => opts.set(k, v)));

  Widget dockSection() {
    final apps = launcher.apps;
    return card(Icons.dock, const Color(0xFF22C55E), 'الشريط السفلي',
        'تطبيقات الشريط الثابت تحت الشاشة',
        trailing: Switch(
            value: launcher.dockOn,
            onChanged: (v) => launcher.change(() => launcher.dockOn = v)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('عدد الأيقونات', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 8),
          chips(const ['3', '4', '5', '6'], launcher.dockMax - 3,
              (i) => launcher.change(() => launcher.dockMax = i + 3)),
          const SizedBox(height: 12),
          Text('اختر التطبيقات (${launcher.dock.length} من ${launcher.dockMax})',
              style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 8),
          if (apps.isEmpty)
            const Text('افتح درج التطبيقات مرة واحدة وارجع هنا',
                style: TextStyle(color: Colors.white70))
          else
            SizedBox(
              height: 260,
              child: ListView(children: [
                for (final a in apps)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(a['name'] as String, maxLines: 1),
                    value: launcher.dock.contains(a['package']),
                    onChanged: (v) => launcher.change(() {
                      if (v == true) {
                        if (launcher.dock.length < launcher.dockMax) {
                          launcher.dock.add(a['package'] as String);
                        }
                      } else {
                        launcher.dock.remove(a['package']);
                      }
                    }),
                  ),
              ]),
            ),
        ]));
  }

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color = hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max, List<Color> colors) => Row(children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Stack(alignment: Alignment.center, children: [
              Container(
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: LinearGradient(colors: colors)),
              ),
              Slider(
                  value: opts.d(k, def).clamp(0.0, max),
                  min: 0,
                  max: max,
                  activeColor: Colors.transparent,
                  inactiveColor: Colors.transparent,
                  onChanged: (v) => opts.set(k, v)),
            ]),
          ),
        ]);
    return card(Icons.color_lens, color, title, 'لوحة ألوان حرة، اختر أي لون',
        trailing: CircleAvatar(radius: 18, backgroundColor: color),
        child: Column(children: [
          bar('اللون', hueKey, hue, 360,
              [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
          bar('التشبع', satKey, sat, 1,
              [hueColor(opts.d(hueKey, hue), 0, .5), hueColor(opts.d(hueKey, hue), 1, .5)]),
          bar('الإضاءة', lightKey, light, 1,
              [Colors.black, hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5), Colors.white]),
        ]));
  }

  Widget gridPicker() {
    const combos = [(4, 4), (4, 5), (5, 5), (5, 6), (6, 5), (6, 6)];
    return card(Icons.grid_view, const Color(0xFF0EA5A4), 'شبكة سطح المكتب',
        'اختر الشبكة من الرسم، أعمدة × صفوف',
        child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (cols, rows) in combos)
            GestureDetector(
              onTap: () {
                opts.set('cols', cols);
                opts.set('rows', rows);
              },
              child: Container(
                width: 92,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white.withAlpha(14),
                  border: Border.all(
                      color: opts.columns == cols && opts.rows == rows
                          ? const Color(0xFF0EA5A4)
                          : Colors.white24,
                      width: 2),
                ),
                child: Column(children: [
                  for (var r = 0; r < rows; r++)
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var c = 0; c < cols; c++)
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                              color: Colors.white70,
                              borderRadius: BorderRadius.circular(3)),
                        ),
                    ]),
                  const SizedBox(height: 6),
                  Text('$cols × $rows', style: const TextStyle(fontSize: 13)),
                ]),
              ),
            ),
        ]));
  }

  String percent(double x) => '${(x * 100).round()}%';

  Widget preview(BuildContext context) {
    final s = 52 * opts.d('icon', 1).clamp(.7, 1.3);
    final now = DateTime.now();
    final place = opts.n('search', 2);
    final pad = opts.d('pad', 8).clamp(0.0, 32.0);
    final custom = launcher.shape == 6 || opts.b('iconCustom');
    final empty = opts.b('homeEmpty');
    final search = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: IgnorePointer(child: SearchBox()),
    );
    Widget button(double top, double height, {required bool left}) => Positioned(
        top: top,
        left: left ? 0 : null,
        right: left ? null : 0,
        child: Container(
            width: 5,
            height: height,
            decoration: BoxDecoration(
                color: const Color(0xFF5B5B66), borderRadius: BorderRadius.circular(3))));
    return FittedBox(
      child: SizedBox(
        width: 386,
        height: 824,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [
            button(170, 56, left: true),
            button(240, 90, left: true),
            button(220, 110, left: false),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(56),
                border: Border.all(color: const Color(0xFF6E6E7A), width: 4),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: LiveWallpaper(
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 12, 28, 0),
                      child: Stack(alignment: Alignment.center, children: [
                        Row(children: [
                          Text(TimeOfDay.now().format(context),
                              style: const TextStyle(fontSize: 13)),
                          const Spacer(),
                          const Icon(Icons.wifi, size: 15),
                          const SizedBox(width: 6),
                          const Icon(Icons.battery_full, size: 15),
                        ]),
                        const CircleAvatar(radius: 9, backgroundColor: Colors.black),
                      ]),
                    ),
                    if (!empty) ...[
                      Container(
                        margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(28),
                          borderRadius: BorderRadius.circular(opts.d('card', 22)),
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')}',
                                style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w300)),
                            Text('${now.day}/${now.month}/${now.year}',
                                style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(180))),
                          ]),
                          const Spacer(),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.wb_sunny, color: Color(0xFFFFC53D), size: 28),
                              const SizedBox(width: 6),
                              Text(opts.b('f') ? '64°' : '18°',
                                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w300)),
                            ]),
                            Text('غائم جزئياً',
                                style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(180))),
                          ]),
                        ]),
                      ),
                      if (place == 2 || place == 4) search,
                    ],
                    Expanded(
                      child: empty
                          ? const Center(
                              child: Icon(Icons.keyboard_arrow_up,
                                  size: 54, color: Colors.white70))
                          : LiveFx(builder: (t) {
                        final zoom = opts.n('zoomMode', 0);
                        final power = opts.d('zoomPower', .12).clamp(0.0, .35);
                        var scale = 1.0, angle = 0.0, opacity = 1.0;
                        final zt = Curves.easeInOut.transform(t);
                        switch (zoom) {
                          case 1: scale = 1 + power * zt;
                          case 2: scale = 1 - power * zt;
                          case 3: scale = 1 + power * sin(zt * pi * 2).abs();
                          case 4: angle = (zt - .5) * power;
                          case 5: opacity = 1 - .55 * zt; scale = 1 + power * zt;
                          case 6: scale = 1 + power * sin(zt * pi);
                        }
                        return Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: scale,
                            child: Transform.rotate(
                              angle: angle,
                              child: pageEffect(
                                opts.n('effect', 0),
                                opts.n('effect', 0) == 0 ? 0 : 0.22,
                                GridView.builder(
                                  padding: EdgeInsets.fromLTRB(pad, 8, pad, 0),
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: opts.columns,
                                      mainAxisExtent: (s + 34) * 4 / opts.rows),
                                  itemCount: opts.columns * opts.rows,
                                  itemBuilder: (_, i) {
                                    final (icon, color, name) = sampleApps[i % sampleApps.length];
                                    final baseGlow = opts.d('iconGlow', 0).clamp(0.0, 20.0);
                                    final mode = opts.n('glowMode', 0);
                                    final phase = (t + (i ~/ opts.columns) / opts.rows) % 1;
                                    final glow = switch (mode) {
                                      1 => baseGlow * (.45 + .55 * t),
                                      4 => baseGlow * (.3 + .7 * sin(phase * pi)),
                                      _ => baseGlow,
                                    };
                                    final glowColor = switch (mode) {
                                      2 => hueColor(t * 360 + i * 18, .95, .6),
                                      3 => color,
                                      _ => hueColor(opts.d('iconFrameHue', 280), .9, .6),
                                    };
                                    return Column(children: [
                                      Transform.rotate(
                                        angle: opts.d('iconTilt', 0).clamp(-.4, .4),
                                        child: Container(
                                          width: s,
                                          height: s,
                                          decoration: ShapeDecoration(
                                              shape: custom
                                                  ? RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(
                                                          s * opts.d('iconRadius', .3).clamp(0.0, .5)),
                                                      side: BorderSide(
                                                          color: hueColor(opts.d('iconFrameHue', 280),
                                                              opts.d('iconFrameSat', .8), opts.d('iconFrameLight', .6)),
                                                          width: opts.d('iconFrame', 0).clamp(0.0, 5.0)))
                                                  : iconShape(s, BorderSide.none),
                                              color: color,
                                              shadows: [
                                                if (opts.b('iconShadow'))
                                                  const BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4)),
                                                if (glow > 0)
                                                  BoxShadow(color: glowColor, blurRadius: glow, spreadRadius: glow / 4),
                                                if (glow > 0 && opts.b('glowDouble'))
                                                  BoxShadow(color: glowColor.withAlpha(160), blurRadius: glow * 2.2, spreadRadius: glow / 2),
                                              ]),
                                          child: Icon(icon,
                                              size: s * 0.55 * (1 - opts.d('iconInset', 0).clamp(0.0, .5)),
                                              color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (opts.b('labelOn', true))
                                        Text(name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 12 * opts.d('label', 1).clamp(.6, 1.4),
                                                color: hueColor(opts.d('labelHue', 0), opts.d('labelSat', 0), opts.d('labelLight', 1)),
                                                shadows: [
                                                  if (opts.b('labelShadow'))
                                                    const Shadow(color: Colors.black, blurRadius: 4)
                                                ])),
                                    ]);
                                  },
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (!empty && (place == 3 || place == 5)) search,
                    SizedBox(
                      height: 22,
                      child: Center(
                        child: switch (opts.n('dots', 2)) {
                          1 => Container(
                              width: 90,
                              height: 4,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(2))),
                          2 => Row(mainAxisSize: MainAxisSize.min, children: [
                              for (var i = 0; i < 3; i++)
                                Container(
                                  width: 7,
                                  height: 7,
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i == 0 ? Colors.white : Colors.white38),
                                ),
                            ]),
                          3 => const Text('1 / 3', style: TextStyle(fontSize: 13)),
                          _ => const SizedBox.shrink(),
                        },
                      ),
                    ),
                    if (!empty && place == 1) search,
                    if (launcher.dockOn)
                      Container(
                        margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                            color: Colors.white12, borderRadius: BorderRadius.circular(24)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          for (var i = 0; i < launcher.dockMax.clamp(3, 6); i++)
                            Container(
                              width: 46,
                              height: 46,
                              decoration: ShapeDecoration(
                                  shape: iconShape(46, BorderSide.none), color: sampleApps[i].$2),
                              child: Icon(sampleApps[i].$1, size: 25, color: Colors.white),
                            ),
                        ]),
                      ),
                    Container(
                        width: 120,
                        height: 5,
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: Colors.white54, borderRadius: BorderRadius.circular(3))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الشاشة الرئيسية')),
        body: ListenableBuilder(
          listenable: Listenable.merge([opts, launcher]),
          builder: (context, _) {
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH + 8, 12, 24),
                    children: [
                      toggle(Icons.crop_square, const Color(0xFF0EA5A4),
                          'الشاشة الرئيسية فارغة',
                          'كل الصفحات فاضية، والتطبيقات من الدرج بس', 'homeEmpty'),
                      toggle(Icons.newspaper, const Color(0xFF3B82F6),
                          'شاشة الأخبار',
                          'صفحة الأخبار عند التمرير يمين أو شمال', 'newsOn', true),
                      dockSection(),
                      gridPicker(),
                      pick(Icons.view_column, const Color(0xFF0EA5A4), 'أعمدة الشبكة',
                          'عدد الأيقونات في الصف الواحد',
                          const ['4', '5', '6'], opts.columns - 4,
                          (i) => opts.set('cols', i + 4)),
                      pick(Icons.view_agenda, const Color(0xFF0EA5A4), 'صفوف الشبكة',
                          'عدد صفوف الأيقونات في الصفحة',
                          const ['4', '5', '6'], opts.rows - 4,
                          (i) => opts.set('rows', i + 4)),
                      slide(Icons.padding, const Color(0xFF64748B), 'الحشو',
                          'المسافة حول شبكة الأيقونات', 'pad', 8, 0, 32,
                          (x) => '${x.round()}dp'),
                      slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز',
                          'تعديل حجم أيقونات التطبيقات', 'icon', 1, .7, 1.3, percent),
                      toggle(Icons.label, const Color(0xFF3B82F6), 'التسمية',
                          'إظهار أسماء التطبيقات تحت الرموز', 'labelOn', true),
                      slide(Icons.text_fields, const Color(0xFF3B82F6), 'حجم التسمية',
                          'تعديل حجم خط أسماء التطبيقات', 'label', 1, .6, 1.4, percent),
                      palette('لون التسمية', 'labelHue', 'labelSat', 'labelLight', 0, 0, 1),
                      toggle(Icons.text_format, const Color(0xFF1F2937), 'ظل التسمية',
                          'ظل خلف أسماء التطبيقات لتوضيحها', 'labelShadow'),
                      pick(Icons.palette, const Color(0xFFEC4899), 'أسلوب الرمز',
                          'شكل أيقونات التطبيقات، وآخرها تخصيص حر بالكامل',
                          const ['الأصلي', 'دائري', 'مستدير', 'مربع', 'ماسي', 'انسيابي', 'تخصيص حر'],
                          launcher.shape, (i) {
                        launcher.change(() => launcher.shape = i);
                        opts.set('iconCustom', i == 6);
                      }),
                      card(Icons.tune, const Color(0xFFEC4899), 'لوحة التخصيص الحر',
                          'فعّلها وعدّل الرمز كما تشاء',
                          trailing: Switch(
                              value: launcher.shape == 6 || opts.b('iconCustom'),
                              onChanged: (v) {
                                opts.set('iconCustom', v);
                                launcher.change(() => launcher.shape = v ? 6 : 0);
                              })),
                      slide(Icons.rounded_corner, const Color(0xFFEC4899), 'استدارة الرمز',
                          'من مربع حاد إلى دائرة كاملة', 'iconRadius', .3, 0, .5, percent),
                      slide(Icons.crop_square, const Color(0xFF8B2CF5), 'سمك الإطار',
                          'إطار حول كل رمز', 'iconFrame', 0, 0, 5,
                          (x) => '${x.toStringAsFixed(1)}dp'),
                      palette('لون الإطار والتوهج', 'iconFrameHue', 'iconFrameSat', 'iconFrameLight', 280, .8, .6),
                      slide(Icons.wb_incandescent, const Color(0xFFFFC53D), 'توهج الرمز',
                          'هالة ضوئية حول الرموز', 'iconGlow', 0, 0, 20,
                          (x) => '${x.round()}dp'),
                      pick(Icons.animation, const Color(0xFFFFC53D), 'نمط التوهج',
                          'نابض، قوس قزح، بلون كل رمز، أو موجة تمشي في الصفوف',
                          glowModes, opts.n('glowMode', 0), (i) => opts.set('glowMode', i)),
                      toggle(Icons.blur_on, const Color(0xFF8B2CF5), 'هالة مزدوجة',
                          'طبقة توهج ثانية أوسع وأخف', 'glowDouble'),
                      slide(Icons.compress, const Color(0xFF0EA5A4), 'تصغير الصورة داخل الإطار',
                          'الرمز الداخلي أصغر من خلفيته', 'iconInset', 0, 0, .5, percent),
                      slide(Icons.rotate_right, const Color(0xFF3B82F6), 'ميلان الرموز',
                          'إمالة كل الرموز بزاوية واحدة', 'iconTilt', 0, -.4, .4,
                          (x) => '${(x * 57).round()}°'),
                      pick(Icons.search, const Color(0xFF8B2CF5), 'مكان شريط البحث',
                          'مكان شريط بحث سطح المكتب', searchPlaces, opts.n('search', 2),
                          (i) => opts.set('search', i)),
                      card(Icons.format_color_fill, const Color(0xFF0EA5A4), 'ألوان بحث جاهزة',
                          'أو اختر من لوحة الألوان تحتها',
                          child: Wrap(spacing: 10, children: [
                            for (final (h, s, l) in barPresets)
                              GestureDetector(
                                  onTap: () {
                                    opts.set('bgHue', h);
                                    opts.set('bgSat', s);
                                    opts.set('bgLight', l);
                                  },
                                  child: CircleAvatar(backgroundColor: hueColor(h, s, l))),
                          ])),
                      palette('لون خلفية البحث', 'bgHue', 'bgSat', 'bgLight', 0, 0, 0),
                      toggle(Icons.gradient, const Color(0xFF8B2CF5), 'ألوان متراكبة',
                          'دمج لونين بتدرج واحد في شريط البحث', 'bgGrad'),
                      palette('اللون الثاني المتراكب', 'bgHue2', 'bgSat2', 'bgLight2', 190, .7, .4),
                      slide(Icons.blur_on, const Color(0xFF38BDF8), 'نسبة الدمج',
                          'أين يلتقي اللونان داخل الشريط', 'bgMix', .5, .15, .85, percent),
                      pick(Icons.swap_horiz, const Color(0xFF64748B), 'اتجاه التدرج',
                          'اتجاه سريان الألوان',
                          const ['أفقي', 'قطري', 'عمودي', 'قطري عكسي'],
                          opts.n('bgAngle', 0), (i) => opts.set('bgAngle', i)),
                      palette('لون نص البحث', 'textHue', 'textSat', 'textLight', 0, 0, 1),
                      toggle(Icons.visibility_off, const Color(0xFF1F2937), 'إخفاء نص البحث',
                          'شريط نظيف بدون كلمة البحث هنا', 'hideHint'),
                      slide(Icons.text_fields, const Color(0xFF0EA5A4), 'حجم نص البحث',
                          'حجم الكتابة داخل الشريط', 'textSize', 1, .7, 1.4, percent),
                      toggle(Icons.format_bold, const Color(0xFF64748B), 'نص عريض',
                          'كتابة أثقل داخل شريط البحث', 'textBold'),
                      slide(Icons.space_bar, const Color(0xFF8B2CF5), 'تباعد الحروف',
                          'مسافة بين حروف نص البحث', 'textSpace', 0, 0, 3,
                          (x) => x.toStringAsFixed(1)),
                      slide(Icons.opacity, const Color(0xFF38BDF8), 'شفافية البحث',
                          'قدر شفافية شريط البحث', 'clear', .4, 0, 1, percent),
                      slide(Icons.rounded_corner, const Color(0xFF8B2CF5), 'استدارة أركان البحث',
                          'استدارة زوايا شريط البحث', 'radius', 22, 0, 28,
                          (x) => '${x.round()}dp'),
                      toggle(Icons.crop_square, const Color(0xFF3B82F6), 'إطار سلكي',
                          'شريط بحث بإطار فقط بدون خلفية', 'wire'),
                      toggle(Icons.layers, const Color(0xFF64748B), 'الظل',
                          'ظل تحت شريط البحث', 'shadow'),
                      toggle(Icons.contrast, const Color(0xFF1F2937), 'شعار أحادي اللون',
                          'شعار Google بلون تختاره من اللوحة', 'mono'),
                      palette('لون الشعار', 'logoHue', 'logoSat', 'logoLight', 0, 0, 1),
                      slide(Icons.text_fields, const Color(0xFFEF4444), 'حجم الشعار',
                          'حجم حرف G في شريط البحث', 'logoSize', 1, .6, 1.5, percent),
                      toggle(Icons.visibility_off, const Color(0xFF64748B), 'إخفاء الشعار',
                          'شريط بحث بدون حرف G', 'hideLogo'),
                      toggle(Icons.wb_sunny, const Color(0xFFFFC53D), 'الطقس في البحث',
                          'إظهار الطقس داخل شريط البحث', 'weather'),
                      toggle(Icons.calendar_month, const Color(0xFF8B2CF5), 'التاريخ في البحث',
                          'إظهار التاريخ داخل شريط البحث', 'date'),
                      toggle(Icons.mic, const Color(0xFFEF4444), 'البحث الصوتي',
                          'زر الميكروفون في شريط البحث', 'voice', true),
                      toggle(Icons.shop, const Color(0xFF22C55E), 'متجر Play',
                          'زر المتجر في شريط البحث', 'store'),
                      pick(Icons.thermostat, const Color(0xFFFFC53D), 'وحدة الطقس',
                          'مقدّم من Open-Meteo، الموقع تلقائي',
                          const ['مئوية', 'فهرنهايت'], opts.b('f') ? 1 : 0,
                          (i) => opts.set('f', i == 1)),
                      slide(Icons.widgets, const Color(0xFFEC4899), 'تدوير حواف المصغرات',
                          'استدارة زوايا التطبيقات المصغرة', 'card', 22, 0, 32,
                          (x) => '${x.round()}dp'),
                      card(Icons.auto_awesome, const Color(0xFF8B2CF5),
                          'تطبيقات مصغّرة بالذكاء الاصطناعي', 'قريباً'),
                      pick(Icons.zoom_in, const Color(0xFFEC4899), 'تأثير التكبير والتصغير',
                          'حركة الشاشة عند فتح التطبيقات وإغلاقها، جرّبها في القالب',
                          zoomModes, opts.n('zoomMode', 0), (i) => opts.set('zoomMode', i)),
                      slide(Icons.open_in_full, const Color(0xFFEC4899), 'قوة التأثير',
                          'قدر التكبير أو التصغير', 'zoomPower', .12, 0, .35, percent),
                      toggle(Icons.wallpaper, const Color(0xFF38BDF8), 'تحريك الخلفية',
                          'خلفية حية تتحرك بنفسها، ما بس مع التمرير', 'wallScroll'),
                      pick(Icons.animation, const Color(0xFF38BDF8), 'حركة الخلفية الحية',
                          'تنفس لوني وموجة قطبية وغبار نجمي',
                          wallMoves, opts.n('wallMove', 1), (i) => opts.set('wallMove', i)),
                      slide(Icons.waves, const Color(0xFF0EA5A4), 'قوة الحركة',
                          'قدر تغير الخلفية أثناء حركتها', 'wallPower', 1, 0, 1, percent),
                      pick(Icons.waves, const Color(0xFF22C55E), 'تأثير التمرير',
                          'حركة الصفحات عند التمرير بينها، وآخرها الموجة الحية',
                          effects, opts.n('effect', 0), (i) => opts.set('effect', i)),
                      toggle(Icons.loop, const Color(0xFF0EA5A4), 'تمرير لا نهائي',
                          'اسحب بين الصفحة الأولى والأخيرة', 'loop'),
                      pick(Icons.more_horiz, const Color(0xFF64748B), 'مؤشر رقم الصفحة',
                          'علامة الصفحة الحالية', indicators, opts.n('dots', 2),
                          (i) => opts.set('dots', i)),
                      toggle(Icons.new_releases, const Color(0xFFEF4444),
                          'إضافة الاختصارات تلقائياً', 'تظهر عند فتح المشغل من جديد', 'auto'),
                      toggle(Icons.lock, const Color(0xFF1F2937), 'قفل سطح المكتب',
                          'منع نقل أو حذف الرموز والمصغرات', 'lock'),
                      toggle(Icons.layers, const Color(0xFF64748B), 'إظهار الظل',
                          'ظل تحت رموز سطح المكتب', 'iconShadow'),
                      toggle(Icons.dashboard_customize, const Color(0xFF8B2CF5),
                          'تداخل المصغرات', 'السماح للمصغرات بالتداخل', 'overlap'),
                      toggle(Icons.padding, const Color(0xFF0EA5A4), 'تداخل الحشو',
                          'السماح بالتداخل مع حشو الشبكة', 'overlapPad'),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: phoneH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [bg, bg, bg.withAlpha(0)],
                        stops: const [0, 0.82, 1],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 26),
                      child: Center(child: preview(context)),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
