import 'dart:convert';
import 'dart:io';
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
const swipeDirs = ['من الأسفل', 'من الأعلى', 'الاثنين معاً'];
const barPresets = [(0.0, 0.0, 0.0), (0.0, 0.0, 1.0), (228.0, .65, .22), (262.0, .55, .32), (338.0, .6, .3), (160.0, .65, .18)];
const barBgModes = ['لون واحد', 'مدرج', 'صورة من التلفون'];
const barAngles = ['أفقي', 'قطري', 'عمودي', 'قطري عكسي'];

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
];

class HomeOptions extends ChangeNotifier {
  Map<String, dynamic> v = {};
  int n(String k, int d) => (v[k] as num?)?.toInt() ?? d;
  double d(String k, double def) => (v[k] as num?)?.toDouble() ?? def;
  bool b(String k, [bool def = false]) => v[k] as bool? ?? def;

  int get columns => n('cols', 4).clamp(1, 10);
  int get rows => n('rows', 5).clamp(1, 10);
  bool get swipeDrawer => b('swipeDrawer', true);
  int get swipeDir => n('swipeDir', 2).clamp(0, 2);
  int get barBgMode => n('bgMode', b('bgGrad') ? 1 : 0).clamp(0, 2);
  String get barBgImage => v['bgImage'] as String? ?? '';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      v = jsonDecode(p.getString('homeopts') ?? '{}');
    } catch (_) {}
    v.remove('homeEmpty');
    v['searchPlace'] = 5;
    notifyListeners();
  }

  Future<void> set(String k, Object value) async {
    v[k] = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('homeopts', jsonEncode(v));
  }
}

// Search bar background: one color, 3-color gradient, or a phone photo.
// If photo mode has no usable file, fall back to the gradient instead of
// showing an empty bar.
BoxDecoration barDecoration({bool shadow = false}) {
  final alpha = (255 * (1 - opts.d('clear', .4).clamp(0.0, 1.0))).round();
  final c1 = hueColor(opts.d('bgHue', 260), opts.d('bgSat', .7), opts.d('bgLight', .35));
  final c2 = hueColor(opts.d('bgHue2', 190), opts.d('bgSat2', .7), opts.d('bgLight2', .4));
  final c3 = hueColor(opts.d('bgHue3', 320), opts.d('bgSat3', .7), opts.d('bgLight3', .45));
  final fg = hueColor(opts.d('textHue', 0), opts.d('textSat', 0), opts.d('textLight', 1));
  final wire = opts.b('wire');
  final mode = opts.barBgMode;
  final image = opts.barBgImage;
  final hasImage = mode == 2 && image.isNotEmpty && File(image).existsSync();
  final angle = opts.n('bgAngle', 0).clamp(0, 3);
  final mix = opts.d('bgMix', .5).clamp(.15, .85);
  return BoxDecoration(
    color: wire || mode != 0 ? null : c1.withAlpha(alpha),
    gradient: wire || mode == 0 || hasImage
        ? null
        : LinearGradient(
            begin: [Alignment.centerLeft, Alignment.topLeft, Alignment.topCenter, Alignment.bottomLeft][angle],
            end: [Alignment.centerRight, Alignment.bottomRight, Alignment.bottomCenter, Alignment.topRight][angle],
            colors: [c1.withAlpha(alpha), c3.withAlpha(alpha), c2.withAlpha(alpha)],
            stops: [0, mix, 1]),
    image: wire || !hasImage
        ? null
        : DecorationImage(
            image: FileImage(File(image)),
            fit: BoxFit.cover,
            opacity: 1 - opts.d('clear', .4).clamp(0.0, 1.0),
            colorFilter: ColorFilter.mode(
                Colors.black.withAlpha(
                    (255 * opts.d('bgDim', .25).clamp(0.0, .8)).round()),
                BlendMode.srcOver),
          ),
    borderRadius: BorderRadius.circular(opts.d('radius', 22)),
    border: Border.all(color: wire ? fg : Colors.white24),
    boxShadow: [
      if (shadow && opts.b('shadow'))
        const BoxShadow(color: Colors.black54, blurRadius: 14, offset: Offset(0, 6))
    ],
  );
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key});
  @override
  Widget build(BuildContext context) {
    final fg = hueColor(opts.d('textHue', 0), opts.d('textSat', 0), opts.d('textLight', 1));
    final now = DateTime.now();
    return Container(
      height: 54 * opts.d('searchSize', 1).clamp(.7, 1.5),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: barDecoration(shadow: true),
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
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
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

  String percent(double x) => '${(x * 100).round()}%';

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color =
        hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max,
            List<Color> colors) =>
        Row(children: [
          SizedBox(
              width: 52,
              child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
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
          ),
        ]);
    return card(Icons.color_lens, color, title, 'لوحة ألوان حرة، اختر أي لون',
        trailing: CircleAvatar(radius: 18, backgroundColor: color),
        child: Column(children: [
          bar('اللون', hueKey, hue, 360,
              [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
          bar('التشبع', satKey, sat, 1, [
            hueColor(opts.d(hueKey, hue), 0, .5),
            hueColor(opts.d(hueKey, hue), 1, .5),
          ]),
          bar('الإضاءة', lightKey, light, 1, [
            Colors.black,
            hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5),
            Colors.white,
          ]),
        ]));
  }

  Widget bgImageCard() {
    final image = opts.barBgImage;
    final ok = image.isNotEmpty && File(image).existsSync();
    return card(
      Icons.photo_library,
      const Color(0xFFEC4899),
      'صورة خلفية الشريط',
      ok ? 'الصورة شغالة، الشفافية والتعتيم بيتحكموا فيها' : 'مافي صورة صالحة، اختر صورة من تلفونك',
      trailing: !ok
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(image),
                  width: 52, height: 40, fit: BoxFit.cover)),
      child: Row(children: [
        Expanded(
          child: FilledButton.icon(
            icon: const Icon(Icons.image),
            label: Text(ok ? 'تغيير الصورة' : 'اختيار صورة'),
            onPressed: () async {
              final path =
                  await designChannel.invokeMethod<String>('pickImage');
              if (path != null) await opts.set('bgImage', path);
            },
          ),
        ),
        if (image.isNotEmpty) ...[
          const SizedBox(width: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: const Text('إزالة'),
            onPressed: () => opts.set('bgImage', ''),
          ),
        ],
      ]),
    );
  }

  Widget preview(BuildContext context) {
    final pad = opts.d('pad', 8).clamp(0.0, 32.0);
    final barFg = hueColor(opts.d('textHue', 0), opts.d('textSat', 0), opts.d('textLight', 1));
    final textSize = opts.d('textSize', 1).clamp(.7, 1.4);
    Widget button(double top, double height, {required bool left}) =>
        Positioned(
            top: top,
            left: left ? 0 : null,
            right: left ? null : 0,
            child: Container(
                width: 5,
                height: height,
                decoration: BoxDecoration(
                    color: const Color(0xFF5B5B66),
                    borderRadius: BorderRadius.circular(3))));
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
                  border:
                      Border.all(color: const Color(0xFF6E6E7A), width: 4)),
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
                        const CircleAvatar(
                            radius: 9, backgroundColor: Colors.black),
                      ]),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: EdgeInsets.all(pad * 1.5),
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: opts.columns, mainAxisExtent: 92),
                        itemCount: opts.columns * opts.rows,
                        itemBuilder: (_, i) {
                          final (icon, color, name) = sampleApps[i % sampleApps.length];
                          final s = 42 * opts.d('icon', 1).clamp(.7, 1.3);
                          return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(
                              width: s,
                              height: s,
                              decoration: ShapeDecoration(
                                  shape: iconShape(s, BorderSide.none), color: color),
                              child: Icon(icon, size: s * .55, color: Colors.white),
                            ),
                            if (opts.b('labelOn', true))
                              Padding(
                                padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
                                child: Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 13 * opts.d('label', 1).clamp(.6, 1.4))),
                              ),
                          ]);
                        },
                      ),
                    ),
                    Container(
                      height: 56 * opts.d('searchSize', 1).clamp(.7, 1.5),
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: barDecoration(),
                      child: Row(children: [
                        Text('G', style: TextStyle(color: const Color(0xFF4285F4), fontWeight: FontWeight.bold, fontSize: 24 * textSize)),
                        const SizedBox(width: 12),
                        Expanded(child: Text('البحث هنا...', style: TextStyle(color: barFg.withAlpha(200), fontSize: 18 * textSize))),
                        Icon(Icons.mic, color: barFg, size: 26 * textSize),
                      ]),
                    ),
                    Container(
                        width: 120,
                        height: 5,
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: Colors.white54,
                            borderRadius: BorderRadius.circular(3))),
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
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
                    pick(Icons.view_column, const Color(0xFF0EA5A4), 'أعمدة الشبكة',
                        'عدد الخانات في الصف الواحد، من 1 إلى 10',
                        [for (var i = 1; i <= 10; i++) '$i'], opts.columns - 1,
                        (i) => opts.set('cols', i + 1)),
                    pick(Icons.view_agenda, const Color(0xFF0EA5A4), 'صفوف الشبكة',
                        'عدد الخانات في العمود الواحد، من 1 إلى 10',
                        [for (var i = 1; i <= 10; i++) '$i'], opts.rows - 1,
                        (i) => opts.set('rows', i + 1)),
                    toggle(Icons.swipe_up, const Color(0xFF8B2CF5),
                        'السحب لإظهار التطبيقات',
                        'مافي زر درج، اسحب بس عشان تظهر كل التطبيقات',
                        'swipeDrawer', true),
                    if (opts.swipeDrawer)
                      pick(Icons.swap_vert, const Color(0xFF8B2CF5), 'اتجاه السحب',
                          'من وين تسحب عشان تظهر التطبيقات',
                          swipeDirs, opts.swipeDir,
                          (i) => opts.set('swipeDir', i)),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('شريط البحث التحت',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    slide(Icons.height, const Color(0xFF3B82F6), 'حجم شريط البحث',
                        'ارتفاع الشريط التحت', 'searchSize', 1, .7, 1.5, percent),
                    slide(Icons.rounded_corner, const Color(0xFF3B82F6), 'استدارة الشريط',
                        'تدوير حواف شريط البحث', 'radius', 22, 0, 40,
                        (x) => '${x.round()}dp'),
                    pick(Icons.format_color_fill, const Color(0xFFEC4899),
                        'خلفية الشريط', 'لون ولا مدرج ولا صورة من التلفون',
                        barBgModes, opts.barBgMode,
                        (i) => opts.set('bgMode', i)),
                    if (opts.barBgMode == 0)
                      palette('لون الشريط', 'bgHue', 'bgSat', 'bgLight', 260, .7, .35),
                    if (opts.barBgMode == 1) ...[
                      palette('اللون الأول', 'bgHue', 'bgSat', 'bgLight', 260, .7, .35),
                      palette('اللون الأوسط المتراكب', 'bgHue3', 'bgSat3', 'bgLight3', 320, .7, .45),
                      palette('اللون الأخير', 'bgHue2', 'bgSat2', 'bgLight2', 190, .7, .4),
                      pick(Icons.swap_horiz, const Color(0xFF8B2CF5),
                          'اتجاه التدرج', 'المدرج ماشي على وين',
                          barAngles, opts.n('bgAngle', 0).clamp(0, 3),
                          (i) => opts.set('bgAngle', i)),
                      slide(Icons.blur_on, const Color(0xFF8B2CF5), 'نقطة المزج',
                          'اللون الأوسط يظهر وين', 'bgMix', .5, .15, .85, percent),
                    ],
                    if (opts.barBgMode == 2) ...[
                      bgImageCard(),
                      slide(Icons.contrast, const Color(0xFF64748B), 'تعتيم الصورة',
                          'طبقة سوداء فوق الصورة عشان الكتابة تبان',
                          'bgDim', .25, 0, .8, percent),
                    ],
                    slide(Icons.invert_colors, const Color(0xFF64748B), 'الشفافية',
                        'شفافية خلفية الشريط', 'clear', .4, 0, 1, percent),
                    palette('لون النص', 'textHue', 'textSat', 'textLight', 0, 0, 1),
                    slide(Icons.text_fields, const Color(0xFF22C55E), 'حجم النص',
                        'حجم كتابة البحث', 'textSize', 1, .7, 1.4, percent),
                    toggle(Icons.border_outer, const Color(0xFF64748B), 'إطار بس',
                        'بدون خلفية، حدود بس', 'wire'),
                    toggle(Icons.layers, const Color(0xFF1F2937), 'ظل الشريط',
                        'ظل تحت شريط البحث', 'shadow'),
                    toggle(Icons.mic, const Color(0xFFEF4444), 'زر الصوت',
                        'المايك في شريط البحث', 'voice', true),
                    toggle(Icons.grid_4x4, const Color(0xFF8B2CF5),
                        'فرعية لتحديد المواقع',
                        'تحريك الأيقونات والمجلدات والمصغرات بالمليمتر', 'subgrid', true),
                    slide(Icons.padding, const Color(0xFF64748B), 'الحشو',
                        'المسافة حول شبكة الأيقونات', 'pad', 8, 0, 32,
                        (x) => '${x.round()}dp'),
                    slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز',
                        'تعديل حجم أيقونات التطبيقات', 'icon', 1, .7, 1.3, percent),
                    toggle(Icons.label, const Color(0xFF3B82F6), 'التسمية',
                        'إظهار أسماء التطبيقات تحت الرموز', 'labelOn', true),
                    slide(Icons.text_fields, const Color(0xFF3B82F6), 'حجم التسمية',
                        'تعديل حجم خط أسماء التطبيقات', 'label', 1, .6, 1.4, percent),
                    slide(Icons.widgets, const Color(0xFFEC4899), 'تدوير حواف المصغرات',
                        'استدارة زوايا التطبيقات المصغرة', 'card', 22, 0, 32,
                        (x) => '${x.round()}dp'),
                    pick(Icons.waves, const Color(0xFF22C55E), 'تأثير التمرير',
                        'حركة الصفحات عند التمرير بينها',
                        effects, opts.n('effect', 0), (i) => opts.set('effect', i)),
                    toggle(Icons.loop, const Color(0xFF0EA5A4), 'تمرير لا نهائي',
                        'اسحب بين الصفحة الأولى والأخيرة', 'loop'),
                    pick(Icons.more_horiz, const Color(0xFF64748B), 'مؤشر رقم الصفحة',
                        'علامة الصفحة الحالية', indicators, opts.n('dots', 2),
                        (i) => opts.set('dots', i)),
                    toggle(Icons.new_releases, const Color(0xFFEF4444),
                        'إضافة الاختصارات تلقائياً',
                        'أي تطبيق جديد يظهر هنا', 'auto'),
                    toggle(Icons.lock, const Color(0xFF1F2937), 'قفل سطح المكتب',
                        'منع نقل أو حذف الرموز والمصغرات', 'lock'),
                    toggle(Icons.dashboard_customize, const Color(0xFF8B2CF5),
                        'تداخل المصغرات', 'السماح للمصغرات بالتداخل', 'overlap'),
                    toggle(Icons.padding, const Color(0xFF0EA5A4), 'تداخل الحشو',
                        'السماح بالتداخل مع حشو الشبكة', 'overlapPad'),
                    ],
                  ),
                ),
                Positioned(
                  top: 0, left: 0, right: 0, height: phoneH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [bg, bg, bg.withAlpha(0)],
                          stops: const [0, 0.82, 1]),
                    ),
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 26),
                        child: Center(child: preview(context))),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
