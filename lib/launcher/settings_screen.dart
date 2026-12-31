import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'config.dart';
import 'art.dart';
import 'icon.dart';
import 'wallpaper.dart';

class LauncherSettings extends StatefulWidget {
  const LauncherSettings({super.key, required this.store, this.initialTab = 0});
  final int initialTab;
  final Store store;
  @override
  State<LauncherSettings> createState() => _LauncherSettingsState();
}

const tabs = [
  (Icons.apps, 'الأيقونات'),
  (Icons.dock, 'الشريط'),
  (Icons.folder, 'المجلدات'),
  (Icons.palette, 'المظهر'),
  (Icons.backup, 'النسخ'),
  (Icons.auto_fix_high, 'الترتيب'),
  (Icons.wallpaper, 'الخلفية'),
];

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

class _LauncherSettingsState extends State<LauncherSettings> {
  late int tab = widget.initialTab;
  Store get store => widget.store;

  // One setting = one separate card, colored icon, title and explanation.
  Widget card(IconData icon, Color color, String title, String subtitle,
          [Widget? child]) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface.withAlpha(200),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withAlpha(18)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withAlpha(150))),
                  ]),
            ),
          ]),
          if (child != null) ...[const SizedBox(height: 14), child],
        ]),
      );

  Widget choices(IconData icon, Color color, String title, String subtitle,
          List<(String, int)> options, int value, void Function(int) set) =>
      card(
          icon,
          color,
          title,
          subtitle,
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (label, v) in options)
              ChoiceChip(
                  label: Text(label),
                  selected: value == v,
                  onSelected: (_) => launcher.change(() => set(v))),
          ]));

  Widget slide(IconData icon, Color color, String title, String subtitle,
          double value, double min, double max, void Function(double) set) =>
      card(
          icon,
          color,
          title,
          subtitle,
          Row(children: [
            const Text('صغير', style: TextStyle(fontSize: 12)),
            Expanded(
              child: Slider(
                  min: min,
                  max: max,
                  value: value,
                  onChanged: (v) => launcher.change(() => set(v))),
            ),
            const Text('كبير', style: TextStyle(fontSize: 12)),
          ]));

  Widget toggle(IconData icon, Color color, String title, String subtitle,
          bool value, void Function(bool) set) =>
      card(
          icon,
          color,
          title,
          subtitle,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Switch(
                value: value,
                onChanged: (v) => launcher.change(() => set(v))),
          ));

  void say(BuildContext c, String text) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(text)));

  Widget appIcon(int i, double s) {
    if (i < launcher.apps.length) {
      return iconView(launcher.apps[i]['icon'] as Uint8List, s);
    }
    final (icon, color, _) = sampleApps[i % sampleApps.length];
    return Container(
      width: s,
      height: s,
      decoration: ShapeDecoration(
          shape: iconShape(s, BorderSide.none), color: color),
      child: Icon(icon, size: s * 0.55, color: Colors.white),
    );
  }

  String appName(int i) => i < launcher.apps.length
      ? launcher.apps[i]['name'] as String
      : sampleApps[i % sampleApps.length].$3;

  Widget colors(IconData icon, Color color, String title, String subtitle,
          int from, int value, void Function(int) set) =>
      card(
          icon,
          color,
          title,
          subtitle,
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = from; i < backdrops.length; i++)
              GestureDetector(
                onTap: () => launcher.change(() => set(i)),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: backdrops[i],
                  child: value == i
                      ? const Icon(Icons.check, color: Colors.grey)
                      : (i == 0 ? const Icon(Icons.block) : null),
                ),
              ),
          ]));

  Widget preview(Color accent) {
    final ids = launcher.apps.map((a) => a['package']).toList();
    final docked = [
      for (final id in launcher.shownDock)
        if (ids.contains(id)) ids.indexOf(id)
    ].take(launcher.dockMax).toList();
    final dockShown = docked.isNotEmpty
        ? docked
        : List.generate(launcher.dockMax, (i) => i);
    Widget button(double top, double height, {required bool left}) => Positioned(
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
                border: Border.all(color: const Color(0xFF6E6E7A), width: 4),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: Wallpaper(
                  fallback: [accent.withAlpha(90), ink],
                  child: screen(dockShown),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget screen(List<int> docked) {
    final s = launcher.size;
    final now = DateTime.now();
    return Column(children: [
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
      // Big clock and weather, like the reference picture.
      Padding(
        padding: const EdgeInsets.fromLTRB(28, 18, 28, 4),
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    '${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                        fontSize: 52, fontWeight: FontWeight.w300)),
                Text('${now.day}/${now.month}/${now.year}',
                    style: TextStyle(
                        fontSize: 14, color: Colors.white.withAlpha(180))),
              ]),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.wb_sunny, color: Color(0xFFFFC53D), size: 30),
                  SizedBox(width: 6),
                  Text('18°',
                      style:
                          TextStyle(fontSize: 40, fontWeight: FontWeight.w300)),
                ]),
                Text('غائم جزئياً',
                    style: TextStyle(
                        fontSize: 14, color: Colors.white.withAlpha(180))),
              ]),
            ]),
      ),
      Container(
        height: 46,
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
            color: Colors.white12, borderRadius: BorderRadius.circular(30)),
        child: const Row(children: [
          Icon(Icons.search, size: 20),
          Spacer(),
          Icon(Icons.tune, size: 20),
        ]),
      ),
      Expanded(
        child: GridView.builder(
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: launcher.columns, mainAxisExtent: s + 40),
          itemCount: launcher.columns * 4,
          itemBuilder: (_, i) => Column(children: [
            appIcon(i, s),
            if (launcher.labels)
              Padding(
                padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
                child: Text(appName(i),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: launcher.labelSize)),
              ),
          ]),
        ),
      ),
      if (launcher.dockOn && docked.isNotEmpty)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: Colors.white12, borderRadius: BorderRadius.circular(24)),
          child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (final i in docked) appIcon(i, 44)]),
        ),
      Container(
          width: 120,
          height: 5,
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: Colors.white54, borderRadius: BorderRadius.circular(3))),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مختبر المشغل'), actions: [
          IconButton(
            tooltip: 'تعيين كشاشة رئيسية',
            icon: const Icon(Icons.home, color: gold),
            onPressed: () => const MethodChannel('qorvex/apps')
                .invokeMethod('homeSettings'),
          ),
        ]),
        body: ListenableBuilder(
          listenable: Listenable.merge([launcher, store]),
          builder: (context, _) {
            final accent = accents[store.accent];
            final panels = <List<Widget>>[
              [
                choices(Icons.grid_view, const Color(0xFF0EA5A4), 'عدد التطبيقات',
                    'عدد الأيقونات المعروضة في الصفحة',
                    [for (var i = 3; i <= 6; i++) ('$i', i)],
                    launcher.columns, (v) => launcher.columns = v),
                slide(Icons.apps, const Color(0xFFF97316), 'حجم الأيقونة',
                    'تعديل حجم أيقونات التطبيقات', launcher.size, 36, 56,
                    (v) => launcher.size = v),
                toggle(Icons.label, const Color(0xFF8B2CF5), 'أسماء التطبيقات',
                    'إظهار اسم التطبيق تحت الأيقونة', launcher.labels,
                    (v) => launcher.labels = v),
                slide(Icons.text_fields, const Color(0xFF3B82F6), 'حجم الأسماء',
                    'تعديل حجم خط أسماء التطبيقات', launcher.labelSize, 9, 15,
                    (v) => launcher.labelSize = v),
                choices(Icons.sort, const Color(0xFF0EA5A4), 'ترتيب التطبيقات',
                    'كيف تترتب التطبيقات في القائمة',
                    const [('أبجدي', 0), ('حسب وقتك', 1), ('الأكثر استخداماً', 2)],
                    launcher.sortMode, (v) => launcher.sortMode = v),
                choices(Icons.waves, const Color(0xFF3B82F6), 'تأثير التمرير',
                    'حركة الأيقونات وانت تمرر القائمة',
                    const [('بدون', 0), ('الموجة الحية', 1), ('تكبير', 2), ('ميلان', 3)],
                    launcher.effect, (v) => launcher.effect = v),
                toggle(Icons.view_carousel, const Color(0xFFF59E0B),
                    'التمرير الأفقي', 'صفحات بدل التمرير العمودي',
                    launcher.horizontal, (v) => launcher.horizontal = v),
                toggle(Icons.trending_up, const Color(0xFF22C55E),
                    'الأكثر استخداماً', 'صف فوق القائمة بأكتر تطبيقاتك',
                    launcher.topUsed, (v) => launcher.topUsed = v),
                toggle(Icons.keyboard, const Color(0xFFEC4899),
                    'فتح لوحة المفاتيح', 'تفتح طوالي لما تفتح القائمة',
                    launcher.keyboard, (v) => launcher.keyboard = v),
                for (final id in launcher.hidden)
                  GestureDetector(
                    onTap: () =>
                        launcher.change(() => launcher.hidden.remove(id)),
                    child: card(
                        Icons.visibility,
                        const Color(0xFF22C55E),
                        'إظهار: ${launcher.apps.where((a) => a['package'] == id).map((a) => a['name']).firstOrNull ?? id}',
                        'إعادة هذا التطبيق إلى الشاشة'),
                  ),
              ],
              [
                toggle(Icons.dock, const Color(0xFF8B2CF5), 'إظهار الشريط',
                    'إظهار شريط التطبيقات في أسفل الشاشة', launcher.dockOn,
                    (v) => launcher.dockOn = v),
                choices(Icons.grid_view, const Color(0xFF0EA5A4),
                    'عدد التطبيقات', 'عدد التطبيقات في الشريط السفلي',
                    [for (var i = 3; i <= 6; i++) ('$i', i)],
                    launcher.dockMax, (v) => launcher.dockMax = v),
              ],
              [
                choices(Icons.folder, const Color(0xFFF59E0B), 'أعمدة المجلد',
                    'عدد الأعمدة داخل المجلد',
                    [for (var i = 2; i <= 4; i++) ('$i', i)],
                    launcher.folderColumns, (v) => launcher.folderColumns = v),
              ],
              [
                choices(Icons.palette, const Color(0xFFEC4899), 'شكل الأيقونات',
                    'شكل أيقونات التطبيقات في الشاشة',
                    const [
                      ('الأصلي', 0), ('دائري', 1), ('مستدير', 2), ('مربع', 3),
                      ('ماسي', 4), ('انسيابي', 5), ('مخصص', 6),
                    ],
                    launcher.shape, (v) => launcher.shape = v),
                if (launcher.shape == 6) ...[
                  slide(Icons.rounded_corner, const Color(0xFF8B2CF5),
                      'استدارة الزوايا', 'قدر استدارة زوايا الأيقونة',
                      launcher.radius, 0, 0.5, (v) => launcher.radius = v),
                  slide(Icons.crop, const Color(0xFF3B82F6),
                      'تصغير الصورة داخل الإطار', 'مسافة الصورة من الإطار',
                      launcher.inset, 0, 0.2, (v) => launcher.inset = v),
                  colors(Icons.format_color_fill, const Color(0xFF0EA5A4),
                      'خلفية الأيقونة', 'لون خلفية الأيقونة المخصصة', 0,
                      launcher.backdrop, (v) => launcher.backdrop = v),
                  slide(Icons.border_outer, const Color(0xFFF97316),
                      'سمك الإطار', 'سمك إطار الأيقونة', launcher.border, 0, 4,
                      (v) => launcher.border = v),
                  slide(Icons.blur_on, const Color(0xFFFFC53D), 'التوهج',
                      'قدر توهج الأيقونة', launcher.glow, 0, 14,
                      (v) => launcher.glow = v),
                  colors(Icons.color_lens, const Color(0xFFEF4444),
                      'لون الإطار والتوهج', 'لون إطار الأيقونة وتوهجها', 1,
                      launcher.borderColor, (v) => launcher.borderColor = v),
                ],
                card(
                    Icons.color_lens,
                    const Color(0xFF8B2CF5),
                    'لون التطبيق',
                    'اللون الأساسي لواجهة QORVEX',
                    Wrap(spacing: 12, children: [
                      for (var i = 0; i < accents.length; i++)
                        GestureDetector(
                          onTap: () => store.setAccent(i),
                          child: CircleAvatar(
                            backgroundColor: accents[i],
                            child: store.accent == i
                                ? const Icon(Icons.check)
                                : null,
                          ),
                        ),
                    ])),
              ],
              [
                GestureDetector(
                  onTap: () async {
                    await Clipboard.setData(
                        ClipboardData(text: launcher.export()));
                    if (context.mounted) say(context, 'تم النسخ، احفظه في ملاحظة');
                  },
                  child: card(Icons.copy, const Color(0xFF3B82F6),
                      'نسخ إعدادات المشغل', 'نسخ الإعدادات الحالية لحفظها'),
                ),
                GestureDetector(
                  onTap: () async {
                    final d = await Clipboard.getData('text/plain');
                    final ok = await launcher.restore(d?.text ?? '');
                    if (context.mounted) {
                      say(context, ok ? 'تمت الاستعادة' : 'النص ليس نسخة صالحة');
                    }
                  },
                  child: card(Icons.paste, const Color(0xFF22C55E),
                      'استعادة من الحافظة', 'استعادة إعدادات منسوخة سابقاً'),
                ),
              ],
              [
                GestureDetector(
                  onTap: () async {
                    final n = await launcher.organize();
                    if (context.mounted) {
                      say(context,
                          n == 0 ? 'لا توجد تطبيقات جديدة لترتيبها' : 'تم ترتيب $n');
                    }
                  },
                  child: card(Icons.auto_fix_high, const Color(0xFF8B2CF5),
                      'رتّب تطبيقاتي في مجلدات',
                      'حسب تصنيف Android لكل تطبيق'),
                ),
                GestureDetector(
                  onTap: launcher.previous == null ? null : launcher.undo,
                  child: card(Icons.undo, const Color(0xFFF59E0B),
                      'تراجع عن آخر ترتيب', 'يعيد الإعدادات كما كانت قبله'),
                ),
                toggle(Icons.schedule, const Color(0xFF0EA5A4),
                    'شريط حسب وقت اليوم',
                    'يعرض أكثر تطبيقاتك استخداماً في هذا الوقت',
                    launcher.smartDock, (v) => launcher.smartDock = v),
                GestureDetector(
                  onTap: launcher.clearUses,
                  child: card(Icons.delete_outline, const Color(0xFFEF4444),
                      'مسح سجل الاستخدام', 'حذف بيانات الاستخدام المحفوظة'),
                ),
              ],
              [
                GestureDetector(
                  onTap: () async {
                    try {
                      final path = await const MethodChannel('qorvex/apps')
                          .invokeMethod<String>('pickImage');
                      if (path != null) {
                        await launcher.change(() {
                          launcher.wallPath = path;
                          launcher.wallpaper = -1;
                        });
                      }
                    } catch (_) {
                      if (context.mounted) say(context, 'تعذر فتح الصورة');
                    }
                  },
                  child: card(Icons.photo, const Color(0xFF22C55E),
                      'اختيار صورة من الهاتف', 'تعيين صورة كخلفية للشاشة'),
                ),
                card(
                    Icons.wallpaper,
                    const Color(0xFF8B2CF5),
                    'خلفيات جاهزة',
                    'اختر خلفية من التدرجات الجاهزة',
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (var i = 0; i <= gradients.length; i++)
                        GestureDetector(
                          onTap: () =>
                              launcher.change(() => launcher.wallpaper = i),
                          child: Container(
                            width: 44,
                            height: 70,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient:
                                  i == 0 ? null : gradientOf(gradients[i - 1]),
                              border: Border.all(
                                  color: launcher.wallpaper == i
                                      ? gold
                                      : Colors.white24,
                                  width: 2),
                            ),
                            child: i == 0 ? const Icon(Icons.block) : null,
                          ),
                        ),
                    ])),
                const ArtPicker(),
                slide(Icons.brightness_6, const Color(0xFF64748B), 'التعتيم',
                    'تعتيم الخلفية خلف الأيقونات', launcher.dim, 0, 0.8,
                    (v) => launcher.dim = v),
                if (launcher.wallpaper == -1)
                  slide(Icons.blur_on, const Color(0xFF38BDF8), 'الضبابية',
                      'ضبابية صورة الخلفية', launcher.blur, 0, 15,
                      (v) => launcher.blur = v),
              ],
            ];
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 96),
                    children: panels[tab],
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
                        colors: [ink, ink, ink.withAlpha(0)],
                        stops: const [0, 0.82, 1],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 26),
                      child: Center(child: preview(accent)),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    color: ink.withAlpha(235),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          GestureDetector(
                            onTap: () => setState(() => tab = i),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 150),
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: tab == i ? accent : surface,
                                      boxShadow: [
                                        if (tab == i)
                                          BoxShadow(
                                              color: accent.withAlpha(90),
                                              blurRadius: 8)
                                      ],
                                    ),
                                    child: Icon(tabs[i].$1, size: 22),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(tabs[i].$2,
                                      style: const TextStyle(fontSize: 11)),
                                ]),
                          ),
                      ],
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
