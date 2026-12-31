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

// Sample apps shown in the preview until the real app list loads.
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
            value: value,
            onChanged: (v) => launcher.change(() => set(v))),
      );

  Widget toggle(String title, bool value, void Function(bool) set) =>
      SwitchListTile(
          title: Text(title),
          value: value,
          onChanged: (v) => launcher.change(() => set(v)));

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

  // A 360x800 logical phone, so icon sizes look as they will on a real screen.
  Widget preview(Color accent) {
    final ids = launcher.apps.map((a) => a['package']).toList();
    final docked = [
      for (final id in launcher.shownDock)
        if (ids.contains(id)) ids.indexOf(id)
    ].take(launcher.dockMax).toList();
    // Always show a full dock in the preview, even before apps load.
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
                choices('الأعمدة', [for (var i = 3; i <= 6; i++) ('$i', i)],
                    launcher.columns, (v) => launcher.columns = v),
                slide('حجم الأيقونات', launcher.size, 36, 56,
                    (v) => launcher.size = v),
                toggle('أسماء التطبيقات', launcher.labels,
                    (v) => launcher.labels = v),
                slide('حجم الأسماء', launcher.labelSize, 9, 15,
                    (v) => launcher.labelSize = v),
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
              ],
              [
                choices('أعمدة المجلد', [for (var i = 2; i <= 4; i++) ('$i', i)],
                    launcher.folderColumns, (v) => launcher.folderColumns = v),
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
                slide('التعتيم', launcher.dim, 0, 0.8, (v) => launcher.dim = v),
                if (launcher.wallpaper == -1)
                  slide('الضبابية', launcher.blur, 0, 15,
                      (v) => launcher.blur = v),
              ],
            ];
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                // Settings scroll underneath the phone and disappear behind it.
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 96),
                    children: [
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: glass(accent),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(children: panels[tab]),
                        ),
                      ),
                    ],
                  ),
                ),
                // Fixed phone preview on top; cards slip behind its fade.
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
                // Tab bar pinned at the bottom.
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
