import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'config.dart';
import 'icon.dart';
import 'wallpaper.dart';

/// App list settings only. Other sections get built one by one.
class LauncherSettings extends StatelessWidget {
  const LauncherSettings({super.key, required this.store, this.initialTab = 0});
  final int initialTab;
  final Store store;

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

  Widget appIcon(int i, double s) => i < launcher.apps.length
      ? iconView(launcher.apps[i]['icon'] as Uint8List, s)
      : SizedBox(width: s, height: s);

  Widget preview(BuildContext context, Color accent) {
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
                  child: screen(context, docked),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget screen(BuildContext context, List<int> docked) {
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
        appBar: AppBar(
            leading: const BackButton(),
            title: const Text('قائمة التطبيقات'),
            actions: [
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
            return SafeArea(
              child: Column(children: [
                Expanded(
                  flex: 7,
                  child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Center(child: preview(context, accent))),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    margin: const EdgeInsets.all(12),
                    clipBehavior: Clip.antiAlias,
                    decoration: glass(accent),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListView(children: [
                        choices('الأعمدة',
                            [for (var i = 3; i <= 6; i++) ('$i', i)],
                            launcher.columns, (v) => launcher.columns = v),
                        slide('حجم الأيقونات', launcher.size, 36, 56,
                            (v) => launcher.size = v),
                        toggle('أسماء التطبيقات', launcher.labels,
                            (v) => launcher.labels = v),
                        slide('حجم الأسماء', launcher.labelSize, 9, 15,
                            (v) => launcher.labelSize = v),
                        choices('الخط',
                            const [('الأول', 0), ('الثاني', 1), ('الثالث', 2)],
                            launcher.font, (v) => launcher.font = v),
                        choices(
                            'تأثير تمرير الصفحات',
                            const [('بدون', 0), ('موجة', 1), ('تكبير', 2), ('ميلان', 3)],
                            launcher.effect, (v) => launcher.effect = v),
                        toggle('التمرير الأفقي', launcher.horizontal,
                            (v) => launcher.horizontal = v),
                        toggle('فتح لوحة المفاتيح تلقائياً', launcher.keyboard,
                            (v) => launcher.keyboard = v),
                        toggle('صف الأكثر استخداماً', launcher.topUsed,
                            (v) => launcher.topUsed = v),
                        choices(
                            'ترتيب التطبيقات',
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
                      ]),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
