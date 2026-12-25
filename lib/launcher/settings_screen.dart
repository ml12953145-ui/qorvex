import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'config.dart';

class LauncherSettings extends StatefulWidget {
  const LauncherSettings({super.key, required this.store});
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
];

class _LauncherSettingsState extends State<LauncherSettings> {
  int tab = 0;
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
    final radius = BorderRadius.circular(
        launcher.shape == 1 ? s / 2 : (launcher.shape == 2 ? s * 0.3 : s * 0.18));
    if (i < launcher.apps.length) {
      return ClipRRect(
          borderRadius: radius,
          child: Image.memory(launcher.apps[i]['icon'] as Uint8List,
              width: s, height: s, gaplessPlayback: true));
    }
    return Container(
        width: s,
        height: s,
        decoration: BoxDecoration(color: Colors.white24, borderRadius: radius));
  }

  Widget preview(Color accent) {
    final s = launcher.size * 0.5;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      width: 220,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: accent, width: 2),
        gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [accent.withAlpha(70), ink]),
        boxShadow: [BoxShadow(color: accent.withAlpha(110), blurRadius: 40)],
      ),
      child: FittedBox(
        child: SizedBox(
          width: 200,
          child: Column(children: [
            for (var row = 0; row < 3; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var c = 0; c < launcher.columns; c++)
                        Column(children: [
                          appIcon(row * launcher.columns + c, s),
                          if (launcher.labels)
                            Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: s * 0.8,
                                height: launcher.labelSize / 3,
                                color: Colors.white38),
                        ]),
                    ]),
              ),
            if (launcher.dockOn)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(18)),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var i = 0; i < launcher.dockMax; i++)
                        appIcon(i + 12, 24),
                    ]),
              ),
          ]),
        ),
      ),
    );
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
                    const [('الأصلي', 0), ('دائري', 1), ('مستدير', 2)],
                    launcher.shape, (v) => launcher.shape = v),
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
            ];
            return SafeArea(
              child: Column(children: [
                Expanded(
                  flex: 5,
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
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutBack,
                                width: tab == i ? 52 : 42,
                                height: tab == i ? 52 : 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: tab == i ? accent : surface,
                                  boxShadow: [
                                    if (tab == i)
                                      BoxShadow(color: accent, blurRadius: 18)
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
                    duration: const Duration(milliseconds: 250),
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
