import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core.dart';
import 'config.dart';

final opts = HomeOptions();

const searchPlaces = ['لا شيء', 'المرسى (تحت الرموز)', 'أعلى الأولى', 'أسفل الأولى', 'أعلى كل صفحة', 'أسفل كل صفحة'];
const effects = ['لا شيء', 'مكعب', 'بطاقة', 'أكورديون', 'أسطوانة', 'أكورديون 3D', 'تبديل', 'انعكاس', 'مكتبة', 'دوران'];
const indicators = ['لا شيء', 'خط', 'نقاط', 'أرقام'];
const barColors = [Color(0xFF000000), Color(0xFFFFFFFF), Color(0xFF1C2B5A), Color(0xFF4A2A7A), Color(0xFF7A1F3D), Color(0xFF14503F)];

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

  Widget head(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Text(t, style: const TextStyle(color: Colors.lightBlueAccent, fontWeight: FontWeight.bold)));

  Widget pick(List<String> labels, int value, void Function(int) set) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(spacing: 8, children: [
        for (final (i, l) in labels.indexed)
          ChoiceChip(label: Text(l), selected: i == value, onSelected: (_) => set(i)),
      ]));

  Widget slide(String t, String k, double def, double min, double max, String Function(double) show) {
    final x = opts.d(k, def).clamp(min, max);
    return ListTile(
        title: Text('$t  ${show(x)}'),
        subtitle: Slider(value: x, min: min, max: max, onChanged: (value) => opts.set(k, value)));
  }

  Widget toggle(String t, String k, [bool def = false, String? sub]) => SwitchListTile(
      title: Text(t),
      subtitle: sub == null ? null : Text(sub),
      value: opts.b(k, def),
      onChanged: (value) => opts.set(k, value));

  String percent(double x) => '${(x * 100).round()}%';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الشاشة الرئيسية')),
        body: ListenableBuilder(
          listenable: Listenable.merge([opts, launcher]),
          builder: (context, _) => SafeArea(
            child: ListView(children: [
              head('تخطيط سطح المكتب'),
              pick(const ['4 × 4', '5 × 5', '6 × 6'], opts.columns - 4, (i) {
                opts.set('cols', i + 4);
                opts.set('rows', i + 4);
              }),
              slide('حجم الرمز', 'icon', 1, .7, 1.3, percent),
              slide('حجم التسمية', 'label', 1, .6, 1.4, percent),
              head('أسلوب الرمز'),
              pick(const ['الأصلي', 'دائري', 'مستدير', 'مربع', 'ماسي', 'انسيابي'], launcher.shape,
                  (i) => launcher.change(() => launcher.shape = i)),
              head('شريط بحث سطح المكتب'),
              pick(searchPlaces, opts.n('search', 2), (i) => opts.set('search', i)),
              head('لون الخلفية'),
              Wrap(spacing: 10, alignment: WrapAlignment.center, children: [
                for (final (i, c) in barColors.indexed)
                  GestureDetector(
                      onTap: () => opts.set('bg', i),
                      child: CircleAvatar(backgroundColor: c,
                          child: opts.n('bg', 0) == i ? const Icon(Icons.check, color: Colors.grey) : null)),
              ]),
              head('لون النص'),
              pick(const ['أسود', 'أبيض'], opts.n('text', 1), (i) => opts.set('text', i)),
              slide('الشفافية', 'clear', .4, 0, 1, percent),
              slide('استدارة الأركان', 'radius', 22, 0, 28, (x) => '${x.round()}dp'),
              toggle('إطار سلكي', 'wire'),
              toggle('الظل', 'shadow'),
              toggle('شعار أحادي اللون', 'mono'),
              head('إجراءات إضافية'),
              toggle('البحث الصوتي', 'voice', true),
              toggle('متجر Play', 'store'),
              head('الطقس  (مقدّم من Open-Meteo)'),
              pick(const ['مئوية', 'فهرنهايت'], opts.b('f') ? 1 : 0, (i) => opts.set('f', i == 1)),
              const ListTile(title: Text('الموقع: تلقائي'), subtitle: Text('اضغط مربع الطقس لتحديثه')),
              head('التطبيقات المصغّرة'),
              slide('تدوير الحواف', 'card', 22, 0, 32, (x) => '${x.round()}dp'),
              const ListTile(enabled: false, title: Text('تطبيقات مصغّرة بالذكاء الاصطناعي'), subtitle: Text('قريباً')),
              head('تأثير التمرير'),
              pick(effects, opts.n('effect', 0), (i) => opts.set('effect', i)),
              toggle('تمرير لا نهائي', 'loop', false, 'اسحب بين الصفحة الأولى والأخيرة'),
              head('مؤشر رقم الصفحة'),
              pick(indicators, opts.n('dots', 2), (i) => opts.set('dots', i)),
              head('تطبيقات جديدة'),
              toggle('إضافة الاختصارات تلقائياً', 'auto', false, 'تظهر عند فتح المشغل من جديد'),
            ]),
          ),
        ),
      );
}
