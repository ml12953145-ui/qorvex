import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core.dart';
import 'config.dart';
import 'icon.dart';

final opts = HomeOptions();

const searchPlaces = ['لا شيء', 'المرسى (تحت الرموز)', 'أعلى الأولى', 'أسفل الأولى', 'أعلى كل صفحة', 'أسفل كل صفحة'];
const effects = ['لا شيء', 'مكعب', 'بطاقة', 'أكورديون', 'أسطوانة', 'أكورديون 3D', 'تبديل', 'انعكاس', 'مكتبة', 'دوران'];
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
  }
  return Opacity(opacity: (1 - abs * .6).clamp(0.0, 1.0), child: Transform(transform: m, alignment: align, child: child));
}

class HomeSettingsPage extends StatelessWidget {
  const HomeSettingsPage({super.key});

  // One section = one separate card, colored icon, title and explanation.
  Widget card(IconData icon, Color color, String title, String subtitle, List<Widget> children) =>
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
            ]),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );

  Widget pick(List<String> labels, int value, void Function(int) set) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (i, l) in labels.indexed)
          ChoiceChip(label: Text(l), selected: i == value, onSelected: (_) => set(i)),
      ]));

  Widget slide(String t, String k, double def, double min, double max, String Function(double) show) {
    final x = opts.d(k, def).clamp(min, max);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(t)),
          Text(show(x), style: TextStyle(color: Colors.white.withAlpha(160))),
        ]),
        Slider(value: x, min: min, max: max, onChanged: (value) => opts.set(k, value)),
      ]),
    );
  }

  Widget toggle(String t, String k, [bool def = false, String? sub]) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t),
      subtitle: sub == null ? null : Text(sub),
      value: opts.b(k, def),
      onChanged: (value) => opts.set(k, value));

  String percent(double x) => '${(x * 100).round()}%';

  // Live preview inside the fixed phone frame; every change shows here at once.
  Widget preview() {
    final s = 52 * opts.d('icon', 1).clamp(.7, 1.3);
    final now = DateTime.now();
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
                          Text(TimeOfDay.now().format(TimeOfDay.now().replacing(hour: now.hour, minute: now.minute) == TimeOfDay.now() ? _ctx! : _ctx!),
                              style: const TextStyle(fontSize: 13)),
                          const Spacer(),
                          const Icon(Icons.wifi, size: 15),
                          const SizedBox(width: 6),
                          const Icon(Icons.battery_full, size: 15),
                        ]),
                        const CircleAvatar(radius: 9, backgroundColor: Colors.black),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 18, 28, 4),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w300)),
                          Text('${now.day}/${now.month}/${now.year}',
                              style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(180))),
                        ]),
                        const Spacer(),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.wb_sunny, color: Color(0xFFFFC53D), size: 30),
                            const SizedBox(width: 6),
                            Text(opts.b('f') ? '64°' : '18°',
                                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w300)),
                          ]),
                          Text('غائم جزئياً',
                              style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(180))),
                        ]),
                      ]),
                    ),
                    if (opts.n('search', 2) != 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14),
                        child: IgnorePointer(child: SearchBox()),
                      ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.only(top: 8),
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
                                  shape: iconShape(s, BorderSide.none), color: color),
                              child: Icon(icon, size: s * 0.55, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12 * opts.d('label', 1).clamp(.6, 1.4))),
                          ]);
                        },
                      ),
                    ),
                    if (opts.n('dots', 2) == 2)
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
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
                    Container(
                      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                          color: Colors.white12, borderRadius: BorderRadius.circular(24)),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                        for (var i = 0; i < 4; i++)
                          Container(
                            width: 46,
                            height: 46,
                            decoration: ShapeDecoration(
                                shape: iconShape(46, BorderSide.none),
                                color: sampleApps[i].$2),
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

  static BuildContext? _ctx;

  @override
  Widget build(BuildContext context) {
    _ctx = context;
    return Scaffold(
      appBar: AppBar(title: const Text('الشاشة الرئيسية')),
      body: ListenableBuilder(
        listenable: Listenable.merge([opts, launcher]),
        builder: (context, _) {
          final bg = Theme.of(context).scaffoldBackgroundColor;
          final phoneH = MediaQuery.sizeOf(context).height * 0.52;
          return SafeArea(
            child: Stack(children: [
              // Cards scroll underneath the phone and disappear behind it.
              Positioned.fill(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                  children: [
                    card(Icons.grid_view, const Color(0xFF0EA5A4), 'تخطيط سطح المكتب',
                        'عدد الأيقونات وحجمها في الشاشة', [
                      pick(const ['4 × 4', '5 × 5', '6 × 6'], opts.columns - 4, (i) {
                        opts.set('cols', i + 4);
                        opts.set('rows', i + 4);
                      }),
                      slide('حجم الرمز', 'icon', 1, .7, 1.3, percent),
                      slide('حجم التسمية', 'label', 1, .6, 1.4, percent),
                    ]),
                    card(Icons.apps, const Color(0xFFF97316), 'أسلوب الرمز',
                        'شكل أيقونات التطبيقات', [
                      pick(const ['الأصلي', 'دائري', 'مستدير', 'مربع', 'ماسي', 'انسيابي'],
                          launcher.shape, (i) => launcher.change(() => launcher.shape = i)),
                    ]),
                    card(Icons.search, const Color(0xFF8B2CF5), 'شريط بحث سطح المكتب',
                        'مكان شريط البحث ومظهره', [
                      pick(searchPlaces, opts.n('search', 2), (i) => opts.set('search', i)),
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('لون الخلفية'),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Wrap(spacing: 10, children: [
                          for (final (i, c) in barColors.indexed)
                            GestureDetector(
                                onTap: () => opts.set('bg', i),
                                child: CircleAvatar(
                                    backgroundColor: c,
                                    child: opts.n('bg', 0) == i
                                        ? const Icon(Icons.check, color: Colors.grey)
                                        : null)),
                        ]),
                      ),
                      const Text('لون النص'),
                      pick(const ['أسود', 'أبيض'], opts.n('text', 1), (i) => opts.set('text', i)),
                      slide('الشفافية', 'clear', .4, 0, 1, percent),
                      slide('استدارة الأركان', 'radius', 22, 0, 28, (x) => '${x.round()}dp'),
                      toggle('إطار سلكي', 'wire'),
                      toggle('الظل', 'shadow'),
                      toggle('شعار أحادي اللون', 'mono'),
                    ]),
                    card(Icons.add_circle, const Color(0xFF3B82F6), 'إجراءات إضافية',
                        'أزرار إضافية في شريط البحث', [
                      toggle('البحث الصوتي', 'voice', true),
                      toggle('متجر Play', 'store'),
                    ]),
                    card(Icons.wb_sunny, const Color(0xFFFFC53D), 'الطقس',
                        'مقدّم من Open-Meteo', [
                      pick(const ['مئوية', 'فهرنهايت'], opts.b('f') ? 1 : 0,
                          (i) => opts.set('f', i == 1)),
                      const ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('الموقع: تلقائي'),
                          subtitle: Text('اضغط مربع الطقس لتحديثه')),
                    ]),
                    card(Icons.widgets, const Color(0xFFEC4899), 'التطبيقات المصغّرة',
                        'مظهر مربعات التطبيقات المصغرة', [
                      slide('تدوير الحواف', 'card', 22, 0, 32, (x) => '${x.round()}dp'),
                      const ListTile(
                          contentPadding: EdgeInsets.zero,
                          enabled: false,
                          title: Text('تطبيقات مصغّرة بالذكاء الاصطناعي'),
                          subtitle: Text('قريباً')),
                    ]),
                    card(Icons.swipe, const Color(0xFF22C55E), 'تأثير التمرير',
                        'حركة الصفحات عند التمرير بينها', [
                      pick(effects, opts.n('effect', 0), (i) => opts.set('effect', i)),
                      toggle('تمرير لا نهائي', 'loop', false, 'اسحب بين الصفحة الأولى والأخيرة'),
                    ]),
                    card(Icons.more_horiz, const Color(0xFF64748B), 'مؤشر رقم الصفحة',
                        'علامة الصفحة الحالية', [
                      pick(indicators, opts.n('dots', 2), (i) => opts.set('dots', i)),
                    ]),
                    card(Icons.new_releases, const Color(0xFFEF4444), 'تطبيقات جديدة',
                        'ما يحدث عند تثبيت تطبيق جديد', [
                      toggle('إضافة الاختصارات تلقائياً', 'auto', false,
                          'تظهر عند فتح المشغل من جديد'),
                    ]),
                  ],
                ),
              ),
              // Fixed phone frame on top; cards slip behind its fade.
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
                    child: Center(child: preview()),
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}
