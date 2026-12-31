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
const barColors = [Color(0xFF000000), Color(0xFFFFFFFF), Color(0xFF1C2B5A), Color(0xFF4A2A7A), Color(0xFF7A1F3D), Color(0xFF14503F)];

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
    final bg = barColors[opts.n('bg', 0)];
    final fg = opts.n('text', 1) == 0 ? Colors.black : Colors.white;
    final wire = opts.b('wire');
    final now = DateTime.now();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          color: wire ? Colors.transparent : bg.withAlpha((255 * (1 - opts.d('clear', .4))).round()),
          borderRadius: BorderRadius.circular(opts.d('radius', 22)),
          border: Border.all(color: wire ? fg : Colors.white24),
          boxShadow: [if (opts.b('shadow')) const BoxShadow(color: Colors.black54, blurRadius: 14, offset: Offset(0, 6))]),
      child: TextField(
        style: TextStyle(color: fg),
        textInputAction: TextInputAction.search,
        onSubmitted: (q) => designChannel.invokeMethod('openUrl',
            Uri.https('www.google.com', '/search', {'q': q}).toString()),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'البحث هنا...',
          hintStyle: TextStyle(color: fg.withAlpha(170)),
          prefixIcon: Center(
              widthFactor: 1.6,
              child: Text('G', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                  color: opts.b('mono') ? fg : const Color(0xFF4285F4)))),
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

/// The transition applied to a page that is [t] pages away from the centre.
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
      // Living wave: the page bends and lifts like a sheet of water
      // following the finger, instead of turning as a solid block.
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

  Widget preview(BuildContext context) {
    final s = 52 * opts.d('icon', 1).clamp(.7, 1.3);
    final now = DateTime.now();
    final place = opts.n('search', 2);
    final pad = opts.d('pad', 8).clamp(0, 32);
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
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF3B1D6E), Color(0xFF0B0B12)],
                    ),
                  ),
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
                    Expanded(
                      child: pageEffect(
                        opts.n('effect', 0),
                        opts.n('effect', 0) == 0 ? 0 : 0.22,
                        GridView.builder(
                          padding: EdgeInsets.fromLTRB(pad, 8, pad, 0),
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: opts.columns, mainAxisExtent: s + 34),
                          itemCount: opts.columns * 3,
                          itemBuilder: (_, i) {
                            final (icon, color, name) = sampleApps[i % sampleApps.length];
                            return Column(children: [
                              Container(
                                width: s,
                                height: s,
                                decoration: ShapeDecoration(
                                    shape: iconShape(s, BorderSide.none), color: color,
                                    shadows: [
                                      if (opts.b('iconShadow'))
                                        const BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4))
                                    ]),
                                child: Icon(icon, size: s * 0.55, color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              if (opts.b('labelOn', true))
                                Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12 * opts.d('label', 1).clamp(.6, 1.4),
                                        color: opts.n('labelColor', 1) == 0 ? Colors.black : Colors.white,
                                        shadows: [
                                          if (opts.b('labelShadow'))
                                            const Shadow(color: Colors.black, blurRadius: 4)
                                        ])),
                            ]);
                          },
                        ),
                      ),
                    ),
                    if (place == 3 || place == 5) search,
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
                    if (place == 1) search,
                    Container(
                      margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                          color: Colors.white12, borderRadius: BorderRadius.circular(24)),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                        for (var i = 0; i < 4; i++)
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
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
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
                      pick(Icons.format_color_text, const Color(0xFF64748B), 'لون التسمية',
                          'لون أسماء التطبيقات', const ['أسود', 'أبيض'],
                          opts.n('labelColor', 1), (i) => opts.set('labelColor', i)),
                      toggle(Icons.text_format, const Color(0xFF1F2937), 'ظل التسمية',
                          'ظل خلف أسماء التطبيقات لتوضيحها', 'labelShadow'),
                      pick(Icons.palette, const Color(0xFFEC4899), 'أسلوب الرمز',
                          'شكل أيقونات التطبيقات',
                          const ['الأصلي', 'دائري', 'مستدير', 'مربع', 'ماسي', 'انسيابي'],
                          launcher.shape, (i) => launcher.change(() => launcher.shape = i)),
                      pick(Icons.search, const Color(0xFF8B2CF5), 'مكان شريط البحث',
                          'مكان شريط بحث سطح المكتب', searchPlaces, opts.n('search', 2),
                          (i) => opts.set('search', i)),
                      card(Icons.format_color_fill, const Color(0xFF0EA5A4), 'لون خلفية البحث',
                          'لون خلفية شريط البحث',
                          child: Wrap(spacing: 10, children: [
                            for (final (i, c) in barColors.indexed)
                              GestureDetector(
                                  onTap: () => opts.set('bg', i),
                                  child: CircleAvatar(
                                      backgroundColor: c,
                                      child: opts.n('bg', 0) == i
                                          ? const Icon(Icons.check, color: Colors.grey)
                                          : null)),
                          ])),
                      pick(Icons.text_format, const Color(0xFF64748B), 'لون نص البحث',
                          'لون الكتابة داخل شريط البحث', const ['أسود', 'أبيض'],
                          opts.n('text', 1), (i) => opts.set('text', i)),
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
                          'شعار Google بلون واحد', 'mono'),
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
                      toggle(Icons.wallpaper, const Color(0xFF38BDF8), 'تحريك الخلفية',
                          'تتحرك الخلفية مع تمرير الصفحات', 'wallScroll'),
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
                      toggle(Icons.zoom_in, const Color(0xFFEC4899), 'تأثير تكبير الخلفية',
                          'تكبير الخلفية عند فتح التطبيقات', 'wallZoom'),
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
