import 'package:flutter/material.dart';

/// All launcher options in one place.
class Opts extends ChangeNotifier {
  final Map<String, Object?> _v = {};

  double d(String k, double def) => (_v[k] as num?)?.toDouble() ?? def;
  bool b(String k, [bool def = false]) => _v[k] as bool? ?? def;
  int n(String k, int def) => (_v[k] as num?)?.toInt() ?? def;

  void set(String k, Object? value) {
    _v[k] = value;
    notifyListeners();
  }

  int get columns => n('cols', 4).clamp(1, 10);
  int get rows => n('rows', 5).clamp(1, 10);
  bool get swipeDrawer => b('swipeDrawer', true);
  int get swipeDir => n('swipeDir', 0);
}

final opts = Opts();
final launcher = ChangeNotifier();

const swipeDirs = ['لفوق', 'لتحت', 'لليمين', 'لليسار'];
const effects = ['عادي', 'تلاشي', 'تكبير', 'دوران', 'مكعب'];
const indicators = ['بدون', 'نقاط', 'خط', 'أرقام'];

const sampleApps = <(IconData, Color, String)>[
  (Icons.chat, Color(0xFF25D366), 'واتساب'),
  (Icons.facebook, Color(0xFF1877F2), 'فيسبوك'),
  (Icons.play_arrow, Color(0xFFFF0000), 'يوتيوب'),
  (Icons.camera_alt, Color(0xFF5E5CE6), 'الكاميرا'),
  (Icons.photo, Color(0xFFFF9500), 'الصور'),
  (Icons.settings, Color(0xFF8E8E93), 'الإعدادات'),
  (Icons.map, Color(0xFF34C759), 'الخرائط'),
  (Icons.music_note, Color(0xFFFC3C44), 'الموسيقى'),
  (Icons.folder, Color(0xFF0A84FF), 'الملفات'),
  (Icons.schedule, Color(0xFF1C1C1E), 'الساعة'),
  (Icons.wb_sunny, Color(0xFF64D2FF), 'الطقس'),
  (Icons.shopping_bag, Color(0xFF30D158), 'المتجر'),
];

Color hueColor(double h, double s, double l) =>
    HSLColor.fromAHSL(1, h % 360, s.clamp(0, 1), l.clamp(0, 1)).toColor();

ShapeBorder iconShape(double size, BorderSide side) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(size * .28),
      side: side,
    );

/// Wallpaper behind the preview phone.
class LiveWallpaper extends StatelessWidget {
  final Widget child;
  const LiveWallpaper({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A1650), Color(0xFF0B0620)],
          ),
        ),
        child: child,
      );
}

/// The search bar used on the home screen.
class SearchBox extends StatelessWidget {
  final VoidCallback? onTap;
  const SearchBox({super.key, this.onTap});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: opts,
        builder: (context, _) {
          final alpha = (255 * (1 - opts.d('clear', .4))).round();
          final bg = hueColor(opts.d('bgHue', 0), opts.d('bgSat', 0), opts.d('bgLight', 0));
          final fg = hueColor(opts.d('textHue', 0), opts.d('textSat', 0), opts.d('textLight', 1));
          return GestureDetector(
            onTap: onTap,
            child: Container(
              height: 56 * opts.d('searchSize', 1).clamp(.7, 1.5),
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: opts.b('wire') ? Colors.transparent : bg.withAlpha(alpha),
                borderRadius: BorderRadius.circular(opts.d('radius', 22)),
                border: Border.all(color: opts.b('wire') ? fg : Colors.white24),
                boxShadow: opts.b('shadow')
                    ? const [BoxShadow(color: Colors.black45, blurRadius: 12, offset: Offset(0, 4))]
                    : null,
              ),
              child: Row(children: [
                const Text('G',
                    style: TextStyle(
                        color: Color(0xFF4285F4), fontWeight: FontWeight.bold, fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('البحث هنا...',
                      style: TextStyle(
                          color: fg.withAlpha(180),
                          fontSize: 16 * opts.d('textSize', 1).clamp(.7, 1.4))),
                ),
                if (opts.b('voice', true)) Icon(Icons.mic, color: fg),
              ]),
            ),
          );
        },
      );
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
              child: ChoiceChip(label: Text(l), selected: i == value, onSelected: (_) => set(i)),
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
          Expanded(child: Slider(value: x, min: min, max: max, onChanged: (v) => opts.set(k, v))),
          const Text('كبير', style: TextStyle(fontSize: 12)),
        ]));
  }

  Widget toggle(IconData icon, Color color, String title, String subtitle, String k,
          [bool def = false]) =>
      card(icon, color, title, subtitle,
          trailing: Switch(value: opts.b(k, def), onChanged: (v) => opts.set(k, v)));

  String percent(double x) => '${(x * 100).round()}%';

  // Phone template, same as the search section.
  Widget preview() {
    final pad = opts.d('pad', 8).clamp(0.0, 32.0) * 2.4;
    final alpha = (255 * (1 - opts.d('clear', .4))).round();
    final barBg = hueColor(opts.d('bgHue', 0), opts.d('bgSat', 0), opts.d('bgLight', 0));
    final barFg = hueColor(opts.d('textHue', 0), opts.d('textSat', 0), opts.d('textLight', 1));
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
                    Container(
                      width: 125,
                      height: 38,
                      margin: const EdgeInsets.only(top: 14),
                      decoration: BoxDecoration(
                          color: Colors.black, borderRadius: BorderRadius.circular(24)),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: EdgeInsets.all(pad),
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: opts.columns),
                        itemCount: opts.columns * opts.rows,
                        itemBuilder: (_, i) {
                          final (icon, color, name) = sampleApps[i % sampleApps.length];
                          final s = 53 * opts.d('icon', 1).clamp(.7, 1.3);
                          return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(
                              width: s,
                              height: s,
                              decoration:
                                  ShapeDecoration(shape: iconShape(s, BorderSide.none), color: color),
                              child: Icon(icon, size: s * .55, color: Colors.white),
                            ),
                            if (opts.b('labelOn', true))
                              Text(name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 17 * opts.d('label', 1).clamp(.6, 1.4))),
                          ]);
                        },
                      ),
                    ),
                    Container(
                      height: 72 * opts.d('searchSize', 1).clamp(.7, 1.5),
                      margin: const EdgeInsets.fromLTRB(19, 10, 19, 24),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: opts.b('wire') ? Colors.transparent : barBg.withAlpha(alpha),
                        borderRadius: BorderRadius.circular(opts.d('radius', 22) * 2.4),
                        border: Border.all(color: opts.b('wire') ? barFg : Colors.white24),
                      ),
                      child: Row(children: [
                        const Text('G',
                            style: TextStyle(
                                color: Color(0xFF4285F4),
                                fontWeight: FontWeight.bold,
                                fontSize: 31)),
                        const SizedBox(width: 14),
                        Expanded(
                            child: Text('البحث هنا...',
                                style: TextStyle(color: barFg.withAlpha(180), fontSize: 24))),
                        Icon(Icons.mic, color: barFg, size: 34),
                      ]),
                    ),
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
                      toggle(Icons.swipe_up, const Color(0xFF8B2CF5), 'السحب لإظهار التطبيقات',
                          'مافي زر درج، اسحب بس عشان تظهر كل التطبيقات', 'swipeDrawer', true),
                      if (opts.swipeDrawer)
                        pick(Icons.swap_vert, const Color(0xFF8B2CF5), 'اتجاه السحب',
                            'من وين تسحب عشان تظهر التطبيقات', swipeDirs, opts.swipeDir,
                            (i) => opts.set('swipeDir', i)),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('شريط البحث التحت',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      slide(Icons.height, const Color(0xFF3B82F6), 'حجم شريط البحث',
                          'ارتفاع الشريط التحت', 'searchSize', 1, .7, 1.5, percent),
                      slide(Icons.rounded_corner, const Color(0xFF3B82F6), 'استدارة الشريط',
                          'تدوير حواف شريط البحث', 'radius', 22, 0, 40, (x) => '${x.round()}dp'),
                      slide(Icons.palette, const Color(0xFFEC4899), 'لون الشريط',
                          'درجة لون خلفية الشريط', 'bgHue', 0, 0, 360, (x) => '${x.round()}°'),
                      slide(Icons.opacity, const Color(0xFFEC4899), 'تشبع اللون', 'قوة لون الشريط',
                          'bgSat', 0, 0, 1, percent),
                      slide(Icons.light_mode, const Color(0xFFF59E0B), 'إضاءة اللون', 'فاتح ولا غامق',
                          'bgLight', 0, 0, 1, percent),
                      slide(Icons.invert_colors, const Color(0xFF64748B), 'الشفافية',
                          'شفافية خلفية الشريط', 'clear', .4, 0, 1, percent),
                      slide(Icons.format_color_text, const Color(0xFF22C55E), 'لون النص',
                          'درجة لون كتابة البحث', 'textHue', 0, 0, 360, (x) => '${x.round()}°'),
                      slide(Icons.text_fields, const Color(0xFF22C55E), 'حجم النص',
                          'حجم كتابة البحث', 'textSize', 1, .7, 1.4, percent),
                      toggle(Icons.gradient, const Color(0xFF8B2CF5), 'تدرج لوني',
                          'خلفية الشريط متدرجة بلونين', 'bgGrad'),
                      if (opts.b('bgGrad'))
                        slide(Icons.palette, const Color(0xFF8B2CF5), 'اللون التاني',
                            'درجة اللون التاني في التدرج', 'bgHue2', 190, 0, 360,
                            (x) => '${x.round()}°'),
                      toggle(Icons.border_outer, const Color(0xFF64748B), 'إطار بس',
                          'بدون خلفية، حدود بس', 'wire'),
                      toggle(Icons.layers, const Color(0xFF1F2937), 'ظل الشريط',
                          'ظل تحت شريط البحث', 'shadow'),
                      toggle(Icons.mic, const Color(0xFFEF4444), 'زر الصوت',
                          'المايك في شريط البحث', 'voice', true),
                      toggle(Icons.grid_4x4, const Color(0xFF8B2CF5), 'فرعية لتحديد المواقع',
                          'تحريك الأيقونات والمجلدات والمصغرات بالمليمتر', 'subgrid', true),
                      slide(Icons.padding, const Color(0xFF64748B), 'الحشو',
                          'المسافة حول شبكة الأيقونات', 'pad', 8, 0, 32, (x) => '${x.round()}dp'),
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
                          'حركة الصفحات عند التمرير بينها', effects, opts.n('effect', 0),
                          (i) => opts.set('effect', i)),
                      toggle(Icons.loop, const Color(0xFF0EA5A4), 'تمرير لا نهائي',
                          'اسحب بين الصفحة الأولى والأخيرة', 'loop'),
                      pick(Icons.more_horiz, const Color(0xFF64748B), 'مؤشر رقم الصفحة',
                          'علامة الصفحة الحالية', indicators, opts.n('dots', 2),
                          (i) => opts.set('dots', i)),
                      toggle(Icons.new_releases, const Color(0xFFEF4444),
                          'إضافة الاختصارات تلقائياً', 'أي تطبيق جديد يظهر هنا', 'auto'),
                      toggle(Icons.lock, const Color(0xFF1F2937), 'قفل سطح المكتب',
                          'منع نقل أو حذف الرموز والمصغرات', 'lock'),
                      toggle(Icons.dashboard_customize, const Color(0xFF8B2CF5), 'تداخل المصغرات',
                          'السماح للمصغرات بالتداخل', 'overlap'),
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
