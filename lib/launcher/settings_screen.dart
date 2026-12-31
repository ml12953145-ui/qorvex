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

class _LauncherSettingsState extends State<LauncherSettings> {
  late int tab = widget.initialTab;
  Store get store => widget.store;

  Widget choices(String title, List<(String, int)> options, int value,
          void Function(int) set) =>
      ListTile(
        title: Text(title),
        subtitle: Wrap(spacing: 8, children: [
          for (final (label, v) in options)
            ChoiceChip(
                label: Text(label),
                selected: value == v,
                onSelected: (_) => launcher.change(() => set(v))),
        ]),
      );

  Widget slide(String title, double value, double min, double max,
          void Function(double) set) =>
      ListTile(
        title: Text(title),
        subtitle: Slider(
            min: min,
            max: max,
            value: value.clamp(min, max),
            onChanged: (v) => launcher.change(() => set(v))),
      );

  Widget toggle(String title, bool value, void Function(bool) set) =>
      SwitchListTile(
          title: Text(title),
          value: value,
          onChanged: (v) => launcher.change(() => set(v)));

  void say(BuildContext c, String text) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(text)));

  Widget appIcon(int i, double s) => i < launcher.apps.length
      ? iconView(launcher.apps[i]['icon'] as Uint8List, s)
      : SizedBox(width: s, height: s);

  Widget colors(String title, int from, int value, void Function(int) set) =>
      ListTile(
        title: Text(title),
        subtitle: Wrap(spacing: 8, runSpacing: 8, children: [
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
        ]),
      );

  Widget preview(Color accent) {
    final ids = launcher.apps.map((a) => a['package']).toList();
    final docked = [
      for (final id in launcher.shownDock)
        if (ids.contains(id)) ids.indexOf(id)
    ].take(launcher.dockMax).toList();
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
                  child: screen(docked),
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
          itemCount: launcher.columns * 6,
          itemBuilder: (_, i) => Column(children: [
            appIcon(i, s),
            if (launcher.labels && i < launcher.apps.length)
              Padding(
                padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
                child: Text(launcher.apps[i]['name'] as String,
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
              color: Colors.white12,
              borderRadius: BorderRadius.circular(launcher.dockRadius)),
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
                choices('الأعمدة', [for (var i = 3; i <= 6; i++) ('$i', i)],
                    launcher.columns, (v) => launcher.columns = v),
                slide('حجم الأيقونات', launcher.size, 36, 56,
                    (v) => launcher.size = v),
                toggle('أسماء التطبيقات', launcher.labels,
                    (v) => launcher.labels = v),
                slide('حجم الأسماء', launcher.labelSize, 9, 15,
                    (v) => launcher.labelSize = v),
                choices('الخط', const [('الأول', 0), ('الثاني', 1), ('الثالث', 2)],
                    launcher.font, (v) => launcher.font = v),
                choices('تأثير تمرير الصفحات',
                    const [('بدون', 0), ('موجة', 1), ('تكبير', 2), ('ميلان', 3)],
                    launcher.effect, (v) => launcher.effect = v),
                toggle('التمرير الأفقي', launcher.horizontal,
                    (v) => launcher.horizontal = v),
                toggle('فتح لوحة المفاتيح تلقائياً', launcher.keyboard,
                    (v) => launcher.keyboard = v),
                toggle('صف الأكثر استخداماً', launcher.topUsed,
                    (v) => launcher.topUsed = v),
                choices('ترتيب التطبيقات',
                    const [('أبجدي', 0), ('حسب وقت اليوم', 1), ('الأكثر استخداماً', 2)],
                    launcher.sortMode, (v) => launcher.sortMode = v),
                for (final id in launcher.hidden)
                  ListTile(
                    title: Text(
                        'إظهار: ${launcher.apps.where((a) => a['package'] == id).map((a) => a['name']).firstOrNull ?? id}'),
                    trailing: const Icon(Icons.visibility),
                    onTap: () =>
                        launcher.change(() => launcher.hidden.remove(id)),
                  ),
              ],
              [
                toggle('إظهار الشريط', launcher.dockOn,
                    (v) => launcher.dockOn = v),
                choices('عدد التطبيقات', [for (var i = 3; i <= 6; i++) ('$i', i)],
                    launcher.dockMax, (v) => launcher.dockMax = v),
                toggle('شريط حسب وقت اليوم', launcher.smartDock,
                    (v) => launcher.smartDock = v),
                choices('خلفية الشريط',
                    const [('بدون', 0), ('لون', 1), ('دمج لونين', 2), ('صورة', 3)],
                    launcher.dockBg, (v) => launcher.dockBg = v),
                if (launcher.dockBg == 1 || launcher.dockBg == 2)
                  colors('لون الشريط', 1, launcher.dockColor,
                      (v) => launcher.dockColor = v),
                if (launcher.dockBg == 2)
                  colors('اللون الثاني', 1, launcher.dockColor2,
                      (v) => launcher.dockColor2 = v),
                if (launcher.dockBg == 3)
                  ListTile(
                    leading: const Icon(Icons.image_outlined),
                    title: const Text('اختيار صورة الشريط'),
                    onTap: () async {
                      try {
                        final path = await const MethodChannel('qorvex/apps')
                            .invokeMethod<String>('pickImage');
                        if (path != null) {
                          await launcher.change(() => launcher.dockPath = path);
                        }
                      } catch (_) {
                        if (context.mounted) say(context, 'تعذر فتح الصورة');
                      }
                    },
                  ),
                slide('شفافية الشريط', launcher.dockOpacity, 0, 1,
                    (v) => launcher.dockOpacity = v),
                slide('استدارة الشريط', launcher.dockRadius, 0, 40,
                    (v) => launcher.dockRadius = v),
                const Divider(),
                const ListTile(title: Text('تطبيقات الشريط')),
                for (final a in launcher.apps)
                  CheckboxListTile(
                    title: Text(a['name'] as String),
                    value: launcher.dock.contains(a['package']),
                    onChanged: (v) => launcher.change(() {
                      if (v == true) {
                        launcher.dock.add(a['package'] as String);
                      } else {
                        launcher.dock.remove(a['package']);
                      }
                    }),
                  ),
              ],
              [
                choices('أعمدة المجلد', [for (var i = 2; i <= 4; i++) ('$i', i)],
                    launcher.folderColumns, (v) => launcher.folderColumns = v),
                choices('حركة فتح وإغلاق المجلد',
                    const [('تكبير', 0), ('انزلاق', 1), ('دوران', 2), ('موجة', 3), ('انفجار نجوم', 4)],
                    launcher.folderAnim, (v) => launcher.folderAnim = v),
                const Divider(),
                for (final name in launcher.folders.keys)
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(name),
                    subtitle: Text('${launcher.folders[name]!.length} تطبيق'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          launcher.change(() => launcher.folders.remove(name)),
                    ),
                  ),
              ],
              [
                choices('شكل الأيقونات',
                    const [
                      ('الأصلي', 0), ('دائري', 1), ('مستدير', 2), ('مربع', 3),
                      ('ماسي', 4), ('انسيابي', 5), ('مخصص', 6),
                    ],
                    launcher.shape, (v) => launcher.shape = v),
                if (launcher.shape == 6) ...[
                  slide('استدارة الزوايا', launcher.radius, 0, 0.5,
                      (v) => launcher.radius = v),
                  slide('تصغير الصورة داخل الإطار', launcher.inset, 0, 0.2,
                      (v) => launcher.inset = v),
                  colors('خلفية الأيقونة', 0, launcher.backdrop,
                      (v) => launcher.backdrop = v),
                  slide('سمك الإطار', launcher.border, 0, 4,
                      (v) => launcher.border = v),
                  slide('التوهج', launcher.glow, 0, 14,
                      (v) => launcher.glow = v),
                  colors('لون الإطار والتوهج', 1, launcher.borderColor,
                      (v) => launcher.borderColor = v),
                ],
                ListTile(
                  title: const Text('لون التطبيق'),
                  subtitle: Wrap(spacing: 12, children: [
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
                  ]),
                ),
              ],
              [
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: const Text('نسخ إعدادات المشغل'),
                  onTap: () async {
                    await Clipboard.setData(
                        ClipboardData(text: launcher.export()));
                    if (context.mounted) say(context, 'تم النسخ، احفظه في ملاحظة');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.paste),
                  title: const Text('استعادة من الحافظة'),
                  onTap: () async {
                    final d = await Clipboard.getData('text/plain');
                    final ok = await launcher.restore(d?.text ?? '');
                    if (context.mounted) {
                      say(context, ok ? 'تمت الاستعادة' : 'النص ليس نسخة صالحة');
                    }
                  },
                ),
              ],
              [
                ListTile(
                  leading: const Icon(Icons.auto_fix_high),
                  title: const Text('رتّب تطبيقاتي في مجلدات'),
                  subtitle: const Text('حسب تصنيف Android لكل تطبيق'),
                  onTap: () async {
                    final n = await launcher.organize();
                    if (context.mounted) {
                      say(context,
                          n == 0 ? 'لا توجد تطبيقات جديدة لترتيبها' : 'تم ترتيب $n');
                    }
                  },
                ),
                ListTile(
                  enabled: launcher.previous != null,
                  leading: const Icon(Icons.undo),
                  title: const Text('تراجع عن آخر ترتيب'),
                  subtitle: const Text('يعيد الإعدادات كما كانت قبله'),
                  onTap: launcher.undo,
                ),
                toggle('شريط حسب وقت اليوم', launcher.smartDock,
                    (v) => launcher.smartDock = v),
                const ListTile(
                    subtitle: Text(
                        'يعرض أكثر تطبيقاتك استخداماً من QORVEX في هذا الوقت. البيانات تبقى في هاتفك.')),
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('مسح سجل الاستخدام'),
                  onTap: launcher.clearUses,
                ),
              ],
              [
                ListTile(
                  leading: const Icon(Icons.photo),
                  title: const Text('اختيار صورة من الهاتف'),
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
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(spacing: 10, runSpacing: 10, children: [
                    for (var i = 0; i <= gradients.length; i++)
                      GestureDetector(
                        onTap: () =>
                            launcher.change(() => launcher.wallpaper = i),
                        child: Container(
                          width: 44,
                          height: 70,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: i == 0 ? null : gradientOf(gradients[i - 1]),
                            border: Border.all(
                                color: launcher.wallpaper == i
                                    ? gold
                                    : Colors.white24,
                                width: 2),
                          ),
                          child: i == 0 ? const Icon(Icons.block) : null,
                        ),
                      ),
                  ]),
                ),
                const ArtPicker(),
                choices('حركة الخلفية',
                    [for (var i = 0; i < wallAnims.length; i++) (wallAnims[i], i)],
                    launcher.wallAnim, (v) => launcher.wallAnim = v),
                if (launcher.wallAnim != 0)
                  slide('سرعة الحركة', launcher.wallSpeed, 0.2, 2,
                      (v) => launcher.wallSpeed = v),
                const Divider(),
                const ListTile(title: Text('دمج الألوان المتراكب')),
                colors('اللون الأول', 1, launcher.blend1,
                    (v) => launcher.blend1 = v),
                colors('اللون الثاني', 1, launcher.blend2,
                    (v) => launcher.blend2 = v),
                slide('نسبة الدمج', launcher.blendMix, 0, 1,
                    (v) => launcher.blendMix = v),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(colors: [
                        Color.lerp(backdrops[launcher.blend1.clamp(1, 6)],
                            backdrops[launcher.blend2.clamp(1, 6)],
                            launcher.blendMix)!,
                        backdrops[launcher.blend2.clamp(1, 6)],
                      ]),
                    ),
                  ),
                ),
                ListTile(
                  title: const Text('تطبيق الدمج على الشريط والأيقونات'),
                  trailing: const Icon(Icons.check),
                  onTap: () => launcher.change(() {
                    launcher.dockBg = 2;
                    launcher.dockColor = launcher.blend1.clamp(1, 6);
                    launcher.dockColor2 = launcher.blend2.clamp(1, 6);
                    launcher.borderColor = launcher.blend2.clamp(1, 6);
                    launcher.shape = 6;
                    if (launcher.border == 0) launcher.border = 2;
                  }),
                ),
                slide('التعتيم', launcher.dim, 0, 0.8, (v) => launcher.dim = v),
                if (launcher.wallpaper == -1)
                  slide('الضبابية', launcher.blur, 0, 15,
                      (v) => launcher.blur = v),
              ],
            ];
            return SafeArea(
              child: Column(children: [
                Expanded(
                  flex: 7,
                  child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Center(child: preview(accent))),
                ),
                SizedBox(
                  height: 76,
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          GestureDetector(
                            onTap: () => setState(() => tab = i),
                            child: Column(children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: tab == i ? accent : surface,
                                  boxShadow: [
                                    if (tab == i)
                                      BoxShadow(color: accent.withAlpha(90), blurRadius: 8)
                                  ],
                                ),
                                child: Icon(tabs[i].$1, size: 22),
                              ),
                              const SizedBox(height: 4),
                              Text(tabs[i].$2,
                                  style: const TextStyle(fontSize: 11)),
                            ]),
                          ),
                      ]),
                ),
                Expanded(
                  flex: 4,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 120),
                    child: Container(
                      key: ValueKey(tab),
                      margin: const EdgeInsets.all(12),
                      clipBehavior: Clip.antiAlias,
                      decoration: glass(accent),
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListView(children: panels[tab]),
                      ),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
