import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core.dart';
import 'config.dart';
import 'folder_cover.dart';
import 'home_options.dart';
import 'icon.dart';

const folderLooks = ['شبكة', 'قائمة', 'مروحة', 'خط', 'إعادة اتصال', 'حي'];
const folderShapes = ['تكيفي', 'دائري', 'مربع دائري', 'مربع', 'زهرة', 'منصة', 'سداسي', 'قطرة', 'مستطيل'];
const folderAnims = ['بدون', 'تكبير', 'تلاشي', 'انزلاق', 'دوران'];

class FolderSettingsPage extends StatelessWidget {
  const FolderSettingsPage({super.key});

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
          Expanded(child: Stack(alignment: Alignment.center, children: [
            Container(
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: LinearGradient(colors: colors)),
            ),
            Slider(value: opts.d(k, def).clamp(0.0, max), min: 0, max: max,
                activeColor: Colors.transparent, inactiveColor: Colors.transparent,
                onChanged: (v) => opts.set(k, v)),
          ])),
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

  Widget closedFolder(double base) {
    final w = base * opts.d('fW', opts.d('fIcon', 1)).clamp(.6, 2.2);
    final h = base * opts.d('fH', opts.d('fIcon', 1)).clamp(.6, 2.2);
    final s = min(w, h);
    final look = opts.n('fLook', 0);
    final bg = opts.b('fMatchWin')
        ? hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3), opts.d('fWinLight', .2))
        : hueColor(opts.d('fBgHue', 260), opts.d('fBgSat', .35), opts.d('fBgLight', .3));
    final Widget apps = switch (look) {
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
      5 => LiveFx(builder: (t) {
          final start = (t * 6).floor();
          return GridView.count(
            crossAxisCount: 2,
            padding: EdgeInsets.all(s * .14),
            mainAxisSpacing: s * .08, crossAxisSpacing: s * .08,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (var i = 0; i < 4; i++) miniApp(start + i, s * .3)],
          );
        }),
      _ => GridView.count(
          crossAxisCount: 3,
          padding: EdgeInsets.all(s * .12),
          mainAxisSpacing: s * .07, crossAxisSpacing: s * .07,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (var i = 0; i < 9; i++) miniApp(i, s * .2)],
        ),
    };
    return Stack(clipBehavior: Clip.none, children: [
      Container(
        width: w, height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg.withAlpha((255 * (1 - opts.d('fClear', .25))).round()),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(shapeRadius(s)),
            topRight: Radius.circular(opts.n('fShape', 0) == 7 ? s * .08 : shapeRadius(s)),
            bottomLeft: Radius.circular(shapeRadius(s)),
            bottomRight: Radius.circular(shapeRadius(s)),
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
      if (opts.b('fLock'))
        const Positioned(
          bottom: -6, right: -6,
          child: CircleAvatar(radius: 11, backgroundColor: Colors.black87,
              child: Icon(Icons.lock, size: 12, color: Colors.white)),
        ),
    ]);
  }

  Widget preview() {
    final cols = [3, 3, 4, 5][opts.n('fCols', 0).clamp(0, 3)];
    final win = hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3), opts.d('fWinLight', .2));
    final text = hueColor(opts.d('fTextHue', 0), opts.d('fTextSat', 0), opts.d('fTextLight', 1));
    final accent = hueColor(opts.d('fAccentHue', 280), .9, .65);
    final explode = opts.b('fExplode');
    final rows = opts.n('fRows', 0);
    return FittedBox(
      child: SizedBox(
        width: 386, height: 700,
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
                  SizedBox(
                    height: 190,
                    child: Padding(
                      padding: EdgeInsets.only(
                          top: rows > 0 ? rows * 22.0 : 0,
                          bottom: rows < 0 ? -rows * 22.0 : 0),
                      child: Align(
                        alignment: Alignment(
                            opts.d('fX', 0).clamp(-1.0, 1.0),
                            opts.d('fY', -1).clamp(-1.0, 1.0)),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          closedFolder(76),
                          const SizedBox(height: 6),
                          if (opts.b('fLabel', true))
                            Text('أدواتي',
                                style: TextStyle(
                                    fontSize: 14 * opts.d('fLabelSize', 1).clamp(.6, 1.4),
                                    fontWeight: opts.b('fLabelCond') ? FontWeight.w300 : FontWeight.normal,
                                    letterSpacing: opts.b('fLabelCond') ? -0.5 : 0,
                                    color: text,
                                    shadows: [
                                      if (opts.b('fLabelShadow', true))
                                        const Shadow(color: Colors.black, blurRadius: 4)
                                    ])),
                        ]),
                      ),
                    ),
                  ),
                  if (opts.b('fSwipe', true))
                    Icon(Icons.keyboard_arrow_up, size: 18, color: accent),
                  const SizedBox(height: 8),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 18),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    decoration: BoxDecoration(
                      color: win.withAlpha((255 * (1 - opts.d('fWinClear', .1))).round()),
                      borderRadius: BorderRadius.circular(opts.d('fRadius', 24)),
                      border: Border.all(color: accent.withAlpha(90)),
                      boxShadow: [
                        if (opts.b('fWinShadow', true))
                          const BoxShadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, 10)),
                      ],
                    ),
                    child: Column(children: [
                      if (opts.b('fShowName', true))
                        Row(children: [
                          Text('أدواتي',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: text)),
                          const Spacer(),
                          if (opts.b('fLock')) Icon(Icons.lock, size: 16, color: accent),
                          const SizedBox(width: 6),
                          Icon(Icons.more_vert, size: 18, color: text),
                        ]),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisExtent: explode ? 96 : 84,
                          mainAxisSpacing: explode ? 14 : 4,
                          crossAxisSpacing: explode ? 14 : 4,
                        ),
                        itemCount: cols * 3,
                        itemBuilder: (_, i) {
                          final (icon, color, name) = sampleApps[i % sampleApps.length];
                          return Column(children: [
                            Container(
                              width: 52, height: 52,
                              decoration: BoxDecoration(
                                  color: color, borderRadius: BorderRadius.circular(16)),
                              child: Icon(icon, size: 28, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            if (opts.b('fLabel', true))
                              Text(name,
                                  maxLines: opts.b('fOneLine', true) ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 11 * opts.d('fLabelSize', 1).clamp(.6, 1.4),
                                      color: text)),
                          ]);
                        },
                      ),
                    ]),
                  ),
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

  Widget placeBoard() {
    final x = opts.d('fX', 0).clamp(-1.0, 1.0);
    final y = opts.d('fY', -1).clamp(-1.0, 1.0);
    Widget arrow(IconData icon, VoidCallback onTap) => IconButton.filled(
          icon: Icon(icon, size: 30),
          onPressed: onTap,
        );
    return card(Icons.open_with, const Color(0xFF22C55E), 'تحريك المجلد',
        'بالأسهم: طلوع ونزول ويمين وشمال، والوسط بيرجعو النص',
        child: Column(children: [
          arrow(Icons.keyboard_arrow_up,
              () => opts.set('fY', (y - .25).clamp(-1.0, 1.0))),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            arrow(Icons.keyboard_arrow_left,
                () => opts.set('fX', (x - .25).clamp(-1.0, 1.0))),
            const SizedBox(width: 16),
            arrow(Icons.center_focus_strong, () async {
              await opts.set('fX', 0.0);
              await opts.set('fY', 0.0);
            }),
            const SizedBox(width: 16),
            arrow(Icons.keyboard_arrow_right,
                () => opts.set('fX', (x + .25).clamp(-1.0, 1.0))),
          ]),
          arrow(Icons.keyboard_arrow_down,
              () => opts.set('fY', (y + .25).clamp(-1.0, 1.0))),
          Text('يمين وشمال ${(x * 100).round()}%   فوق وتحت ${(y * 100).round()}%'),
          const SizedBox(height: 8),
          Text(opts.n('fRows', 0) == 0
              ? 'بدون إزاحة صفوف'
              : opts.n('fRows', 0) > 0
                  ? 'بعد ${opts.n('fRows', 0)} صف من فوق'
                  : 'قبل ${-opts.n('fRows', 0)} صف من تحت'),
          Slider(
            value: opts.n('fRows', 0).toDouble(),
            min: -4, max: 4, divisions: 8,
            onChanged: (v) => opts.set('fRows', v.round()),
          ),
        ]));
  }

  Widget sizeBoard() {
    Widget row(String label, String k) {
      final v = opts.d(k, opts.d('fIcon', 1)).clamp(.6, 2.2);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label: ${(v * launcher.size).round()}  (${(v * 100).round()}%)'),
        Slider(value: v, min: .6, max: 2.2, onChanged: (x) => opts.set(k, x)),
      ]);
    }

    return card(Icons.aspect_ratio, const Color(0xFFF97316), 'لوحة المقاس',
        'العرض والطول براهم، مربع أو مستطيل طويل أو عريض',
        child: Column(children: [
          row('العرض', 'fW'),
          row('الطول', 'fH'),
          Row(children: [
            Expanded(child: OutlinedButton(
                onPressed: () async {
                  await opts.set('fW', 1.0);
                  await opts.set('fH', 1.0);
                },
                child: const Text('مربع'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(
                onPressed: () async {
                  await opts.set('fW', 1.8);
                  await opts.set('fH', 1.0);
                },
                child: const Text('عريض'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(
                onPressed: () async {
                  await opts.set('fW', 1.0);
                  await opts.set('fH', 1.8);
                },
                child: const Text('طويل'))),
          ]),
        ]));
  }

  // All the living covers, every option available.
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
            'صورة من الاستوديو لعرض الصور الحي',
            child: FilledButton.icon(
              icon: const Icon(Icons.photo),
              label: const Text('اختر صورة'),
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
            // Keep the weather number in sync with its slider.
            final temp = opts.d('fTempD', 32).round();
            if (opts.n('fTemp', 32) != temp) {
              Future.microtask(() => opts.set('fTemp', temp));
            }
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH + 8, 12, 24),
                    children: [
                      myFolders(context),
                      placeBoard(),
                      sizeBoard(),
                      ...coverCards(context),
                      pick(Icons.category, const Color(0xFFEC4899), 'شكل الخلفية',
                          'دائري، مربع، مستطيل، وباقي الأشكال',
                          folderShapes, opts.n('fShape', 0), (i) => opts.set('fShape', i)),
                      pick(Icons.animation, const Color(0xFF38BDF8), 'حركة الفتح والقفل',
                          'حركة المجلد لما يفتح ويقفل',
                          folderAnims, opts.n('fAnim', 1), (i) => opts.set('fAnim', i)),
                      pick(Icons.folder_open, const Color(0xFFF59E0B), 'مظهر أيقونة المجلد',
                          'شبكة، قائمة، مروحة، خط، إعادة اتصال، أو حي يتبدل براهو',
                          folderLooks, opts.n('fLook', 0), (i) => opts.set('fLook', i)),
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
                  child: preview(),
                ),
              ]),
            );
          },
        ),
      );
}
