import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core.dart';
import 'config.dart';
import 'folder_cover.dart';
import 'home_options.dart';
import 'icon.dart';

const folderLooks = ['شبكة', 'قائمة', 'مروحة', 'خط', 'إعادة اتصال', 'حي', 'كبير 2×2'];
const folderShapes = ['تكيفي', 'دائري', 'مربع دائري', 'مربع', 'زهرة', 'منصة', 'سداسي', 'قطرة', 'مستطيل'];
const folderAnims = ['بدون', 'تكبير', 'تلاشي', 'انزلاق', 'دوران'];
const folderWaveNames = ['تموّج', 'نبض', 'تأرجح', 'قفز', 'طفو', 'هزّة', 'دوران خفيف', 'جيلي'];

class FolderSettingsPage extends StatelessWidget {
  const FolderSettingsPage({super.key});

  int get spanC => opts.n('fSpanC', 0) > 0
      ? opts.n('fSpanC', 2).clamp(1, 4)
      : (opts.d('fW', 1).clamp(.6, 2.2)).ceil().clamp(1, 4);
  int get spanR => opts.n('fSpanR', 0) > 0
      ? opts.n('fSpanR', 2).clamp(1, 4)
      : (opts.d('fH', 1).clamp(.6, 2.2)).ceil().clamp(1, 4);
  int get folderRow => opts.n('fRow', -1) >= 0
      ? opts.n('fRow', 0).clamp(0, 30)
      : max(0, ((opts.d('fY', -1).clamp(-1.0, 1.0) + 1) / 2 * 6).round() + opts.n('fRows', 0));
  int folderCol(int cols) => opts.n('fCol', -1) >= 0
      ? opts.n('fCol', 0).clamp(0, max(0, cols - spanC))
      : ((opts.d('fX', 0).clamp(-1.0, 1.0) + 1) / 2 * max(0, cols - spanC)).round();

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
                width: 48, height: 48,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.white.withAlpha(150))),
              ])),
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
          decoration: BoxDecoration(color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(12)),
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

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color = hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max, List<Color> colors) => Row(children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: LinearGradient(colors: colors)),
              ),
              Slider(value: opts.d(k, def).clamp(0.0, max), min: 0, max: max,
                  activeColor: Colors.transparent, inactiveColor: Colors.transparent,
                  onChanged: (v) async {
                    await opts.set(k, v);
                    if (k == hueKey && opts.d(satKey, sat) < .05) {
                      await opts.set(satKey, .7);
                    }
                  }),
            ]),
          )),
        ]);
    return card(Icons.color_lens, color, title, 'لوحة ألوان حرة، اختر أي لون',
        trailing: CircleAvatar(radius: 18, backgroundColor: color),
        child: Column(children: [
          bar('اللون', hueKey, hue, 360, [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
          bar('التشبع', satKey, sat, 1,
              [hueColor(opts.d(hueKey, hue), 0, .5), hueColor(opts.d(hueKey, hue), 1, .5)]),
          bar('الإضاءة', lightKey, light, 1,
              [Colors.black, hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5), Colors.white]),
        ]));
  }

  String percent(double x) => '${(x * 100).round()}%';

  double shapeRadius(double s) => switch (opts.n('fShape', 0)) {
        1 => s / 2,
        2 => s * .32,
        3 => s * .06,
        4 => s * .42,
        5 => s * .22,
        6 => s * .18,
        7 => s * .45,
        8 => s * .14,
        _ => s * .3,
      };

  Widget miniApp(int i, double s) {
    final (icon, color, _) = sampleApps[i % sampleApps.length];
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(s * .3)),
      child: Icon(icon, size: s * .55, color: Colors.white),
    );
  }

  Widget closedFolder(double w, double h) {
    final s = min(w, h);
    final look = opts.n('fLook', 0);
    final bg = look == 6
        ? Colors.black.withAlpha(115)
        : (opts.b('fMatchWin')
                ? hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3), opts.d('fWinLight', .2))
                : hueColor(opts.d('fBgHue', 260), opts.d('fBgSat', .35), opts.d('fBgLight', .3)))
            .withAlpha((255 * (1 - opts.d('fClear', .25))).round());
    final Widget apps;
    if (look == 6) {
      final big = (s - 26) / 2;
      final mini = (big - 5) / 2;
      apps = Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            miniApp(0, big),
            miniApp(1, big),
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            SizedBox(
              width: big, height: big,
              child: Wrap(spacing: 5, runSpacing: 5, children: [
                for (var i = 3; i < 7; i++) miniApp(i, mini),
              ]),
            ),
            miniApp(2, big),
          ]),
        ]),
      );
    } else {
      apps = switch (look) {
        1 => Stack(children: [
            for (var i = 2; i >= 0; i--)
              Positioned(left: i * w * .12, top: i * h * .1, child: miniApp(i, s * .62)),
          ]),
        2 => Stack(children: [
            for (var i = 0; i < 3; i++)
              Positioned(
                left: w * .18 + (i - 1) * w * .2, top: h * .16,
                child: Transform.rotate(angle: (i - 1) * .35, child: miniApp(i, s * .58)),
              ),
          ]),
        3 => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: miniApp(i, s * .3)),
          ]),
        4 => Stack(children: [
            Positioned(left: w * .12, top: h * .12, child: miniApp(0, s * .34)),
            Positioned(right: w * .12, top: h * .12, child: miniApp(1, s * .34)),
            Positioned(left: w * .12, bottom: h * .12, child: miniApp(2, s * .34)),
            Positioned(right: w * .12, bottom: h * .12, child: miniApp(3, s * .34)),
            Center(child: CircleAvatar(radius: s * .09, backgroundColor: Colors.white)),
          ]),
        5 => () {
            // Prebuilt once, the ticker only picks one: no rebuild per frame.
            final grids = [
              for (var start = 0; start < 6; start++)
                GridView.count(
                  crossAxisCount: 2,
                  padding: EdgeInsets.all(s * .14),
                  mainAxisSpacing: s * .08, crossAxisSpacing: s * .08,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [for (var i = 0; i < 4; i++) miniApp(start + i, s * .3)],
                ),
            ];
            return LiveFx(builder: (t) => grids[(t * 6).floor() % 6]);
          }(),
        _ => GridView.count(
            crossAxisCount: 3,
            padding: EdgeInsets.all(s * .12),
            mainAxisSpacing: s * .07, crossAxisSpacing: s * .07,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (var i = 0; i < 9; i++) miniApp(i, s * .2)],
          ),
      };
    }
    final r = look == 6 ? s * .16 : shapeRadius(s);
    Widget body = Stack(clipBehavior: Clip.none, children: [
      Container(
        width: w, height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(r),
            topRight: Radius.circular(opts.n('fShape', 0) == 7 && look != 6 ? s * .08 : r),
            bottomLeft: Radius.circular(r),
            bottomRight: Radius.circular(r),
          ),
          border: opts.b('fOutline')
              ? Border.all(color: hueColor(opts.d('fAccentHue', 280), .9, .65), width: 2)
              : null,
          boxShadow: [
            if (opts.b('fShadow', true))
              const BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 6)),
          ],
        ),
        child: FolderCover(width: w, height: h, apps: apps),
      ),
      if (opts.b('fBadge', true))
        Positioned(
          top: -6, right: -6,
          child: CircleAvatar(
            radius: 11,
            backgroundColor: hueColor(opts.d('fAccentHue', 280), .9, .55),
            child: const Text('9', style: TextStyle(fontSize: 11, color: Colors.white)),
          ),
        ),
      if (opts.b('fNotif'))
        const Positioned(
          top: -6, left: -6,
          child: CircleAvatar(
            radius: 11,
            backgroundColor: Colors.red,
            child: Text('3', style: TextStyle(fontSize: 11, color: Colors.white)),
          ),
        ),
      if (opts.b('fLock'))
        const Positioned(
          bottom: -6, right: -6,
          child: CircleAvatar(radius: 11, backgroundColor: Colors.black87,
              child: Icon(Icons.lock, size: 12, color: Colors.white)),
        ),
    ]);
    body = RepaintBoundary(child: body);
    if (opts.b('fWave')) {
      final power = opts.d('fWavePower', 6).clamp(0.0, 14.0);
      final mode = opts.n('fWaveMode', 0).clamp(0, 7);
      // Cache the folder first. Reading body inside the builder made the
      // animation wrap itself every frame until the page froze.
      final cached = body;
      body = LiveFx(builder: (t) {
        final a = sin(t * pi * 2);
        final b = cos(t * pi * 2);
        return switch (mode) {
          1 => Transform.scale(scale: 1 + a * power / 220, child: cached),
          2 => Transform.rotate(angle: a * power / 160, child: cached),
          3 => Transform.translate(
              offset: Offset(0, -a.abs() * power), child: cached),
          4 => Transform.translate(
              offset: Offset(b * power / 2, a * power), child: cached),
          5 => Transform.translate(
              offset: Offset(sin(t * pi * 8) * power / 2, 0), child: cached),
          6 => Transform.rotate(angle: a * power / 90, child: cached),
          7 => Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                  1 + a * power / 160, 1 - a * power / 160, 1),
              child: cached),
          _ => Transform.translate(
              offset: Offset(0, a * power),
              child: Transform.rotate(angle: a * .02, child: cached)),
        };
      });
    }
    return body;
  }

  // Same template as the other sections: 386x824 phone, live drawer inside.
  Widget preview() {
    final text = hueColor(opts.d('fTextHue', 0), opts.d('fTextSat', 0), opts.d('fTextLight', 1));
    final cols = launcher.columns.clamp(3, 6);
    const boardW = 366.0;
    final cellW = boardW / cols;
    const rowH = 84.0;
    final sc = spanC.clamp(1, cols);
    final sr = spanR;
    final fr = folderRow.clamp(0, 6);
    final fc = folderCol(cols);
    // Millimetre offset, scaled to the template (1mm = 6.3dp on device).
    final mmX = opts.d('fMmX', 0) * 5;
    final mmY = opts.d('fMmY', 0) * 5;

    bool inFolder(int r, int c) =>
        r >= fr && r < fr + sr && c >= fc && c < fc + sc;

    Widget appCell(int i) {
      final (icon, color, name) = sampleApps[i % sampleApps.length];
      return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, size: 28, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: text)),
      ]);
    }

    final placed = <Widget>[];
    var next = 0;
    for (var r = 0; r < 7; r++) {
      for (var c = 0; c < cols; c++) {
        if (inFolder(r, c)) continue;
        placed.add(Positioned(
          left: c * cellW, top: r * rowH, width: cellW, height: rowH,
          child: appCell(next++),
        ));
      }
    }

    return FittedBox(
      child: SizedBox(
        width: 386, height: 824,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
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
                  const SizedBox(height: 34),
                  Container(
                    height: 52,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(35),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Row(children: [
                      Icon(Icons.search, color: text),
                      const SizedBox(width: 10),
                      Text('ابحث عن تطبيق...',
                          style: TextStyle(color: text, fontSize: 16)),
                    ]),
                  ),
                  SizedBox(
                    width: boardW, height: 7 * rowH,
                    child: Stack(clipBehavior: Clip.none, children: [
                      ...placed,
                      Positioned(
                        left: (fc * cellW + mmX).clamp(0.0, boardW - sc * cellW),
                        top: (fr * rowH + mmY).clamp(0.0, 7 * rowH - sr * rowH),
                        width: sc * cellW, height: sr * rowH,
                        // Fills its cells exactly, same as the real drawer:
                        // no margin, no fill sliders, no gap around it.
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            closedFolder(
                              sc * cellW,
                              sr * rowH - (opts.b('fLabel', true) ? 19 : 0),
                            ),
                            if (opts.b('fLabel', true)) ...[
                              const SizedBox(height: 4),
                              Text('أدواتي', style: TextStyle(fontSize: 11, color: text)),
                            ],
                          ],
                        ),
                      ),
                    ]),
                  ),
                  const Spacer(),
                  Container(
                    margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                        color: Colors.white12, borderRadius: BorderRadius.circular(24)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (var i = 0; i < 4; i++) miniApp(i, 46),
                    ]),
                  ),
                  Container(
                      width: 120, height: 5,
                      margin: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.white54, borderRadius: BorderRadius.circular(3))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> loadApps() async {
    if (launcher.apps.isNotEmpty) return;
    try {
      final list = await const MethodChannel('qorvex/apps')
          .invokeListMethod<Map>('list');
      launcher.apps = list ?? [];
    } catch (_) {}
  }

  Future<Set<String>?> pickApps(
      BuildContext context, String title, Set<String> start) async {
    await loadApps();
    if (!context.mounted) return null;
    final chosen = {...start};
    var q = '';
    return showDialog<Set<String>>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final shown = launcher.apps.where((a) =>
              !launcher.hidden.contains(a['package']) &&
              (a['name'] as String).toLowerCase().contains(q.toLowerCase()));
          return AlertDialog(
            title: Text('$title (${chosen.length})'),
            content: SizedBox(
              width: 340, height: 460,
              child: Column(children: [
                TextField(
                  onChanged: (v) => set(() => q = v),
                  decoration: const InputDecoration(
                      hintText: 'ابحث عن تطبيق', prefixIcon: Icon(Icons.search)),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? const Center(child: Text('ما لقينا تطبيقات'))
                      : ListView(children: [
                          for (final a in shown)
                            CheckboxListTile(
                              value: chosen.contains(a['package']),
                              onChanged: (v) => set(() => v == true
                                  ? chosen.add(a['package'] as String)
                                  : chosen.remove(a['package'])),
                              secondary: iconView(a['icon'] as Uint8List, 40),
                              title: Text(a['name'] as String,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                        ]),
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
              FilledButton(
                  onPressed: () => Navigator.pop(c, chosen),
                  child: const Text('تأكيد')),
            ],
          );
        },
      ),
    );
  }

  Future<void> saveFolder(String name, Set<String> chosen) =>
      launcher.change(() {
        for (final e in launcher.folders.entries) {
          if (e.key != name) e.value.removeWhere(chosen.contains);
        }
        launcher.folders.removeWhere((k, l) => k != name && l.isEmpty);
        if (chosen.isEmpty) {
          launcher.folders.remove(name);
        } else {
          launcher.folders[name] = chosen.toList();
        }
      });

  Widget myFolders(BuildContext context) {
    final names = launcher.folders.keys.toList();
    return card(Icons.folder, const Color(0xFFF59E0B), 'مجلداتي',
        'اختر تطبيقات كل مجلد بأيقوناتها، واقفلو برقم سري',
        child: Column(children: [
          for (final name in names)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.folder),
              title: Text(name),
              subtitle: Text('${launcher.folders[name]!.length} تطبيق'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: Icon(((opts.v['fPin:$name'] as String?)?.isNotEmpty ?? false)
                      ? Icons.lock
                      : Icons.lock_open),
                  onPressed: () async {
                    final pin = await askName(
                        context, '', 'رقم سري للمجلد، فاضي للإلغاء');
                    if (pin != null) await opts.set('fPin:$name', pin.trim());
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.apps),
                  onPressed: () async {
                    final chosen = await pickApps(context, 'تطبيقات «$name»',
                        launcher.folders[name]!.toSet());
                    if (chosen != null) await saveFolder(name, chosen);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => saveFolder(name, {}),
                ),
              ]),
            ),
          FilledButton.icon(
            icon: const Icon(Icons.create_new_folder),
            label: const Text('مجلد جديد واختيار تطبيقاته'),
            onPressed: () async {
              final n = await askName(context, '', 'اسم المجلد');
              if (n == null || n.trim().isEmpty || !context.mounted) return;
              final chosen =
                  await pickApps(context, 'اختر تطبيقات «${n.trim()}»', {});
              if (chosen != null && chosen.isNotEmpty) {
                await saveFolder(n.trim(), chosen);
              }
            },
          ),
        ]));
  }

  Widget autoFolders(BuildContext context) => card(
        Icons.folder_copy,
        const Color(0xFF0EA5A4),
        'مجلدات تلقائية',
        'يصنف تطبيقاتك براهو: ألعاب، تواصل، صور، إنتاجية...',
        child: Row(children: [
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('صنّف تطبيقاتي'),
              onPressed: () async {
                await loadApps();
                final n = await launcher.organize();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(n == 0
                          ? 'ما لقيت تطبيقات جديدة أصنفها'
                          : 'اتصنف $n تطبيق في مجلدات')));
                }
              },
            ),
          ),
          if (launcher.previous != null) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.undo),
              label: const Text('تراجع'),
              onPressed: () => launcher.undo(),
            ),
          ],
        ]),
      );

  // Size in cells and rows, place in row and column,
  // then free millimetre nudging: arrows move one step,
  // plus and minus change the step one by one, no ceiling.
  Widget controlBoard() {
    final cols = launcher.columns.clamp(3, 6);
    final step = opts.n('fStep', 1);
    final mmX = opts.d('fMmX', 0);
    final mmY = opts.d('fMmY', 0);
    String mm(double v) =>
        v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
    Widget stepper(String label, int value, int min, int max, String key) =>
        Row(children: [
          Expanded(child: Text(label)),
          IconButton.filledTonal(
            icon: const Icon(Icons.remove),
            onPressed: () => opts.set(key, (value - 1).clamp(min, max)),
          ),
          SizedBox(
            width: 44,
            child: Text('$value',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.add),
            onPressed: () => opts.set(key, (value + 1).clamp(min, max)),
          ),
        ]);
    Widget arrow(IconData icon, VoidCallback onTap) => IconButton.filled(
          icon: Icon(icon, size: 30),
          onPressed: onTap,
        );
    Widget align(IconData icon, String tip, VoidCallback onTap) => IconButton.filledTonal(
          icon: Icon(icon, size: 24),
          tooltip: tip,
          onPressed: onTap,
        );
    return card(Icons.open_with, const Color(0xFF22C55E), 'حجم ومكان المجلد',
        'خانات وصفوف للحجم، وبعدها تحريك حر بالمليمتر',
        child: Column(children: [
          stepper('العرض بالخانات', spanC, 1, cols, 'fSpanC'),
          stepper('الطول بالصفوف', spanR, 1, 4, 'fSpanR'),
          const Divider(),
          const Text('المكان بالصف والعمود',
              style: TextStyle(fontWeight: FontWeight.bold)),
          arrow(Icons.keyboard_arrow_up,
              () => opts.set('fRow', (folderRow - 1).clamp(0, 30))),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            arrow(Icons.keyboard_arrow_left,
                () => opts.set('fCol', (folderCol(cols) - 1).clamp(0, cols - spanC))),
            const SizedBox(width: 16),
            arrow(Icons.center_focus_strong, () async {
              await opts.set('fRow', 0);
              await opts.set('fCol', max(0, (cols - spanC) ~/ 2));
            }),
            const SizedBox(width: 16),
            arrow(Icons.keyboard_arrow_right,
                () => opts.set('fCol', (folderCol(cols) + 1).clamp(0, cols - spanC))),
          ]),
          arrow(Icons.keyboard_arrow_down,
              () => opts.set('fRow', (folderRow + 1).clamp(0, 30))),
          Text('المكان: صف ${folderRow + 1}، عمود ${folderCol(cols) + 1}   '
              'الحجم: $spanC × $spanR'),
          const Divider(),
          const Text('تحريك حر بالمليمتر',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('الخطوة'),
            IconButton.filledTonal(
              icon: const Icon(Icons.remove),
              onPressed: () => opts.set('fStep', max(1, step - 1)),
            ),
            SizedBox(
              width: 76,
              child: Text('$step ملم',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            IconButton.filledTonal(
              icon: const Icon(Icons.add),
              onPressed: () => opts.set('fStep', step + 1),
            ),
          ]),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(children: [
                arrow(Icons.keyboard_arrow_up,
                    () => opts.set('fMmY', mmY - step)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  arrow(Icons.keyboard_arrow_left,
                      () => opts.set('fMmX', mmX - step)),
                  const SizedBox(width: 8),
                  arrow(Icons.my_location, () async {
                    await opts.set('fMmX', 0.0);
                    await opts.set('fMmY', 0.0);
                  }),
                  const SizedBox(width: 8),
                  arrow(Icons.keyboard_arrow_right,
                      () => opts.set('fMmX', mmX + step)),
                ]),
                arrow(Icons.keyboard_arrow_down,
                    () => opts.set('fMmY', mmY + step)),
              ]),
              const SizedBox(width: 20),
              Column(children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  align(Icons.align_horizontal_left, 'يلصق شمال',
                      () => opts.set('fMmX', -999.0)),
                  align(Icons.align_horizontal_center, 'يتوسط أفقي',
                      () => opts.set('fMmX', 0.0)),
                  align(Icons.align_horizontal_right, 'يلصق يمين',
                      () => opts.set('fMmX', 999.0)),
                ]),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  align(Icons.align_vertical_top, 'يلصق فوق',
                      () => opts.set('fMmY', -999.0)),
                  align(Icons.align_vertical_center, 'يتوسط عمودي',
                      () => opts.set('fMmY', 0.0)),
                  align(Icons.align_vertical_bottom, 'يلصق تحت',
                      () => opts.set('fMmY', 999.0)),
                ]),
              ]),
            ],
          ),
          Text('الإزاحة: س = ${mm(mmX)} ملم، ص = ${mm(mmY)} ملم'),
        ]));
  }

  List<Widget> newCards() => [
        toggle(Icons.waves, const Color(0xFF22C55E), 'أنيميشن حركة المجلد',
            'المجلد يتحرك براهو بالحركة البتختارها تحت', 'fWave'),
        pick(Icons.animation, const Color(0xFF22C55E), 'نوع حركة المجلد',
            'تموّج، نبض، تأرجح، قفز، طفو، هزّة، دوران، جيلي',
            folderWaveNames, opts.n('fWaveMode', 0).clamp(0, 7),
            (i) => opts.set('fWaveMode', i)),
        slide(Icons.open_in_full, const Color(0xFF22C55E), 'قوة حركة المجلد',
            'قوة الحركة المختارة فوق', 'fWavePower', 6, 0, 14,
            (x) => '${x.round()}'),
        toggle(Icons.schedule, const Color(0xFFF97316), 'لون حسب الوقت',
            'لون الغلاف يتغير مع ساعات اليوم', 'fTimeColor'),
        toggle(Icons.star, const Color(0xFFFFC53D), 'غلاف أذكى تطبيق',
            'وش المجلد أيقونة أكثر تطبيق بتستعملو جواهو', 'fSmartFace'),
        toggle(Icons.visibility, const Color(0xFF38BDF8), 'نظرة خاطفة',
            'ضغطة مطولة تكبر المجلد وتوريك الجواهو بدون فتح', 'fPeek'),
        toggle(Icons.input, const Color(0xFF8B2CF5), 'ابتلاع التطبيقات',
            'اسحب تطبيق فوق المجلد فيبتلعو', 'fSwallow'),
        toggle(Icons.threed_rotation, const Color(0xFFEC4899), 'ميلان ثلاثي',
            'المجلد يميل مع تمريرك زي بطاقة حقيقية', 'fTilt'),
        toggle(Icons.notifications, const Color(0xFFEF4444), 'شارة إشعارات',
            'عدد إشعارات تطبيقات المجلد على ركنو', 'fNotif'),
        toggle(Icons.blur_on, const Color(0xFF64748B), 'زجاجي ضبابي',
            'غلاف شفاف يوري الخلفية وراهو مموّهة', 'fGlass'),
        toggle(Icons.open_in_full, const Color(0xFF0EA5A4), 'حجم حي',
            'المجلد يكبر ويصغر حسب عدد تطبيقاته', 'fLiveSize'),
        toggle(Icons.lock_clock, const Color(0xFF1F2937), 'قفل ذكي',
            'المجلد المقفول يرجع يقفل براهو بعد كل فتح', 'fSmartLock'),
      ];

  List<Widget> coverCards(BuildContext context) => [
        pick(Icons.auto_awesome, const Color(0xFFEC4899), 'غلاف المجلد الحي',
            'ساعة، سحب، طقس، تاريخ، وكل الخيارات',
            coverModes, opts.n('fCoverMode', 0), (i) => opts.set('fCoverMode', i)),
        toggle(Icons.gradient, const Color(0xFF7B3FF2), 'تدرج لونين',
            'الغلاف بلون واحد أو تدرج بين لونين', 'fCoverGrad', true),
        palette('لون الغلاف الأول', 'fCoverHue', 'fCoverSat', 'fCoverLight', 280, .8, .55),
        palette('لون الغلاف التاني', 'fCover2Hue', 'fCover2Sat', 'fCover2Light', 330, .85, .55),
        palette('لون رسم الغلاف', 'fCoverInkHue', 'fCoverInkSat', 'fCoverInkLight', 0, 0, 1),
        pick(Icons.cloud, const Color(0xFF38BDF8), 'حالة الطقس',
            'مشمس، غائم، مطر، ثلج، أو رعد',
            weatherModes, opts.n('fWeather', 0), (i) => opts.set('fWeather', i)),
        slide(Icons.thermostat, const Color(0xFFF97316), 'درجة الحرارة',
            'الرقم البظهر مع الطقس', 'fTempD', 32, -10, 50,
            (x) => '${x.round()}°'),
        slide(Icons.battery_full, const Color(0xFF22C55E), 'حلقة البطارية',
            'نسبة الحلقة على الغلاف', 'fBattery', .75, 0, 1, percent),
        pick(Icons.emoji_emotions, const Color(0xFFF59E0B), 'الإيموجي الحي',
            'اختر وش المجلد', coverEmojis, opts.n('fEmoji', 0),
            (i) => opts.set('fEmoji', i)),
        card(Icons.photo_library, const Color(0xFF0EA5A4), 'صورة الغلاف',
            'صورة أو GIF متحرك من الاستوديو للغلاف الحي',
            child: FilledButton.icon(
              icon: const Icon(Icons.photo),
              label: const Text('اختر صورة أو GIF'),
              onPressed: () async {
                try {
                  final path = await const MethodChannel('qorvex/apps')
                      .invokeMethod<String>('pickImage');
                  if (path != null) {
                    await opts.set('fCoverPath', path);
                    await opts.set('fCoverMode', 10);
                  }
                } catch (_) {}
              },
            )),
        card(Icons.sticky_note_2, const Color(0xFFFACC15), 'ملاحظة وعد تنازلي',
            'اكتب ملاحظة، أو اسم المناسبة وعدد أيامها',
            child: Column(children: [
              Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: () async {
                    final v = await askName(context, opts.v['fNote'] as String? ?? '', 'الملاحظة');
                    if (v != null) {
                      await opts.set('fNote', v);
                      await opts.set('fCoverMode', 13);
                    }
                  },
                  child: const Text('اكتب ملاحظة'),
                )),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(
                  onPressed: () async {
                    final v = await askName(context, opts.v['fCountName'] as String? ?? '', 'اسم المناسبة');
                    if (v != null) {
                      await opts.set('fCountName', v);
                      await opts.set('fCoverMode', 12);
                    }
                  },
                  child: const Text('اسم المناسبة'),
                )),
              ]),
              const SizedBox(height: 8),
              Text('العد التنازلي: ${opts.n('fCountDays', 7)} يوم'),
              Slider(
                value: opts.n('fCountDays', 7).toDouble(),
                min: 1, max: 90, divisions: 89,
                onChanged: (v) => opts.set('fCountDays', v.round()),
              ),
            ])),
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المجلدات')),
        body: ListenableBuilder(
          listenable: Listenable.merge([opts, launcher]),
          builder: (context, _) {
            final temp = opts.d('fTempD', 32).round();
            if (opts.n('fTemp', 32) != temp) {
              Future.microtask(() => opts.set('fTemp', temp));
            }
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
                      myFolders(context),
                      autoFolders(context),
                      controlBoard(),
                      ...newCards(),
                      pick(Icons.folder_open, const Color(0xFFF59E0B), 'مظهر أيقونة المجلد',
                          'شبكة، قائمة، مروحة، خط، حي، أو كبير 2×2 زي شاومي',
                          folderLooks, opts.n('fLook', 0), (i) => opts.set('fLook', i)),
                      ...coverCards(context),
                      pick(Icons.category, const Color(0xFFEC4899), 'شكل الخلفية',
                          'دائري، مربع، مستطيل، وباقي الأشكال',
                          folderShapes, opts.n('fShape', 0), (i) => opts.set('fShape', i)),
                      pick(Icons.animation, const Color(0xFF38BDF8), 'حركة الفتح والقفل',
                          'حركة المجلد لما يفتح ويقفل',
                          folderAnims, opts.n('fAnim', 1), (i) => opts.set('fAnim', i)),
                      toggle(Icons.auto_awesome, const Color(0xFF38BDF8), 'لون تلقائي',
                          'لون المجلد من ألوان تطبيقاته', 'fAutoColor', true),
                      palette('لون خلفية المجلد', 'fBgHue', 'fBgSat', 'fBgLight', 260, .35, .3),
                      palette('لون النافذة', 'fWinHue', 'fWinSat', 'fWinLight', 260, .3, .2),
                      palette('لون النص', 'fTextHue', 'fTextSat', 'fTextLight', 0, 0, 1),
                      slide(Icons.opacity, const Color(0xFF38BDF8), 'شفافية المجلد',
                          'قدر شفافية جسم المجلد', 'fClear', .25, 0, 1, percent),
                      slide(Icons.opacity, const Color(0xFF64748B), 'شفافية النافذة',
                          'قدر شفافية نافذة المجلد المفتوح', 'fWinClear', .1, 0, 1, percent),
                      toggle(Icons.crop_square, const Color(0xFF8B2CF5), 'خط خارجي',
                          'إطار بلون التمييز حول المجلد', 'fOutline'),
                      toggle(Icons.content_cut, const Color(0xFF64748B), 'قصاصة إلى الخلفية',
                          'الأيقونات مقصوصة على شكل المجلد', 'fClip', true),
                      toggle(Icons.palette, const Color(0xFF0EA5A4), 'مطابقة لون النافذة',
                          'المجلد المقفول بنفس لون نافذته', 'fMatchWin'),
                      toggle(Icons.label, const Color(0xFF3B82F6), 'اسم المجلد',
                          'إظهار الاسم تحت المجلد', 'fLabel', true),
                      slide(Icons.text_fields, const Color(0xFFEC4899), 'حجم الاسم',
                          'حجم خط اسم المجلد', 'fLabelSize', 1, .6, 1.4, percent),
                      toggle(Icons.badge, const Color(0xFFF59E0B), 'شارة العدد',
                          'عدد التطبيقات فوق المجلد', 'fBadge', true),
                      toggle(Icons.lock, const Color(0xFF64748B), 'علامة القفل',
                          'علامة قفل على المجلد', 'fLock'),
                      toggle(Icons.keyboard_arrow_up, const Color(0xFF22C55E), 'سهم الفتح',
                          'سهم صغير تحت المجلد', 'fSwipe', true),
                      pick(Icons.grid_view, const Color(0xFF8B2CF5), 'أعمدة النافذة',
                          'عدد التطبيقات في الصف جوة المجلد',
                          const ['3', '3', '4', '5'], opts.n('fCols', 0),
                          (i) => opts.set('fCols', i)),
                      slide(Icons.rounded_corner, const Color(0xFF38BDF8), 'استدارة النافذة',
                          'استدارة زوايا نافذة المجلد', 'fRadius', 24, 0, 48,
                          (x) => '${x.round()}'),
                      toggle(Icons.title, const Color(0xFF0EA5A4), 'اسم في النافذة',
                          'إظهار اسم المجلد فوق نافذته', 'fShowName', true),
                      toggle(Icons.open_in_full, const Color(0xFFF97316), 'تباعد واسع',
                          'مسافة أكبر بين تطبيقات المجلد', 'fExplode'),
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
                        child: Center(child: preview())),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
