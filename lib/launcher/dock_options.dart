import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core.dart';
import 'config.dart';
import 'home_options.dart';
import 'icon.dart';

// Dock settings, Nova style, plus our wave, mirror and floating dock.
class DockSettingsPage extends StatelessWidget {
  const DockSettingsPage({super.key});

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
                  ])),
              if (trailing != null) trailing,
            ]),
            if (child != null) ...[const SizedBox(height: 12), child],
          ]),
        ),
      );

  Widget section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
        child: Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0EA5A4))),
      );

  Widget toggle(IconData icon, Color color, String title, String subtitle,
          String k,
          [bool def = false]) =>
      card(icon, color, title, subtitle,
          trailing:
              Switch(value: opts.b(k, def), onChanged: (v) => opts.set(k, v)));

  Widget chips(List<String> labels, int value, void Function(int) set) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (i, l) in labels.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                  label: Text(l),
                  selected: i == value,
                  onSelected: (_) => set(i)),
            ),
        ]),
      );

  Widget slide(IconData icon, Color color, String title, String subtitle,
      String k, double def, double min, double max,
      String Function(double) show) {
    final x = opts.d(k, def).clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(12)),
          child: Text(show(x), style: const TextStyle(fontSize: 13)),
        ),
        child: Slider(
            value: x, min: min, max: max, onChanged: (v) => opts.set(k, v)));
  }

  String percent(double x) => '${(x * 100).round()}%';

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color =
        hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max,
            List<Color> colors) =>
        Row(children: [
          SizedBox(
              width: 52,
              child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Stack(alignment: Alignment.center, children: [
              Container(
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: LinearGradient(colors: colors)),
              ),
              Slider(
                  value: opts.d(k, def).clamp(0.0, max),
                  min: 0,
                  max: max,
                  activeColor: Colors.transparent,
                  inactiveColor: Colors.transparent,
                  onChanged: (v) => opts.set(k, v)),
            ]),
          ),
        ]);
    return card(Icons.color_lens, color, title, 'لوحة ألوان حرة، اختر أي لون',
        trailing: CircleAvatar(radius: 18, backgroundColor: color),
        child: Column(children: [
          bar('اللون', hueKey, hue, 360,
              [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
          bar('التشبع', satKey, sat, 1, [
            hueColor(opts.d(hueKey, hue), 0, .5),
            hueColor(opts.d(hueKey, hue), 1, .5),
          ]),
          bar('الإضاءة', lightKey, light, 1, [
            Colors.black,
            hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5),
            Colors.white,
          ]),
        ]));
  }

  String get bgImage => opts.v['dkBgImage'] as String? ?? '';

  Widget dockBar() {
    final count = launcher.dockMax.clamp(3, 6);
    final base = 52 * opts.d('dkSize', 1).clamp(.7, 1.3);
    final bg = hueColor(opts.d('dkHue', 260), opts.d('dkSat', .3),
            opts.d('dkLight', .18))
        .withAlpha((255 * (1 - opts.d('dkClear', .35))).round());
    final accent = hueColor(opts.d('dkAccentHue', 280), .9, .65);
    return LiveFx(builder: (t) {
      final wave = opts.b('dkWave', true);
      final breathe = opts.b('dkBreathe');
      return Container(
        margin: EdgeInsets.fromLTRB(
            opts.b('dkFloat', true) ? 18 : 0,
            0,
            opts.b('dkFloat', true) ? 18 : 0,
            opts.b('dkFloat', true) ? 18 : 0),
        padding: EdgeInsets.symmetric(
            horizontal: 10, vertical: opts.d('dkPad', 10).clamp(2.0, 24.0)),
        decoration: BoxDecoration(
          color: opts.b('dkBg', true) ? bg : Colors.transparent,
          image: bgImage.isEmpty
              ? null
              : DecorationImage(
                  image: FileImage(File(bgImage)),
                  fit: BoxFit.cover,
                  opacity: 1 - opts.d('dkClear', .35).clamp(0.0, 1.0),
                ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(opts.d('dkRtl', 28).clamp(0.0, 48.0)),
            topRight: Radius.circular(opts.d('dkRtr', 28).clamp(0.0, 48.0)),
            bottomLeft: Radius.circular(opts.d('dkRbl', 28).clamp(0.0, 48.0)),
            bottomRight: Radius.circular(opts.d('dkRbr', 28).clamp(0.0, 48.0)),
          ),
          border: opts.b('dkOutline')
              ? Border.all(color: accent, width: 2)
              : null,
          boxShadow: [
            if (opts.b('dkShadow', true))
              const BoxShadow(
                  color: Colors.black54, blurRadius: 16, offset: Offset(0, 6)),
            if (opts.b('dkGlow'))
              BoxShadow(color: accent, blurRadius: 26, spreadRadius: 2),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < count; i++)
              Builder(builder: (_) {
                final (icon, color, name) = sampleApps[i];
                final mid = (count - 1) / 2;
                final lift = wave
                    ? (1 - ((i - mid).abs() / count)) * 14 * t
                    : 0.0;
                final s = base *
                    (wave ? 1 + (1 - (i - mid).abs() / count) * .22 * t : 1) *
                    (breathe ? 1 + .04 * sin(t * pi * 2 + i) : 1);
                return Transform.translate(
                  offset: Offset(0, -lift),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: s,
                      height: s,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(s * .3),
                        boxShadow: [
                          if (opts.b('dkIconGlow'))
                            BoxShadow(
                                color: color, blurRadius: 18, spreadRadius: 2),
                        ],
                      ),
                      child: Icon(icon, size: s * .55, color: Colors.white),
                    ),
                    if (opts.b('dkMirror'))
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationX(pi),
                        child: Opacity(
                          opacity: .28,
                          child: Container(
                            width: s,
                            height: s * .45,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(s * .3),
                            ),
                            child: Icon(icon,
                                size: s * .4, color: Colors.white),
                          ),
                        ),
                      ),
                    if (opts.b('dkLabels'))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(name,
                            style: TextStyle(
                                fontSize: 11 * opts.d('dkLabelSize', 1),
                                fontWeight: opts.b('dkLabelBold')
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                shadows: [
                                  if (opts.b('dkLabelShadow', true))
                                    const Shadow(
                                        color: Colors.black, blurRadius: 4),
                                ])),
                      ),
                  ]),
                );
              }),
          ],
        ),
      );
    });
  }

  Widget preview(BuildContext context) {
    Widget button(double top, double height, {required bool left}) =>
        Positioned(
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
                  border:
                      Border.all(color: const Color(0xFF6E6E7A), width: 4)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          hueColor(260, .6, .22),
                          hueColor(320, .7, .3),
                        ]),
                  ),
                  child: Column(children: [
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
                        const CircleAvatar(
                            radius: 9, backgroundColor: Colors.black),
                      ]),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4, mainAxisExtent: 92),
                        itemCount: 16,
                        itemBuilder: (_, i) {
                          final (icon, color, name) =
                              sampleApps[(i + 5) % sampleApps.length];
                          return Column(children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(16)),
                              child: Icon(icon,
                                  size: 29, color: Colors.white),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(name,
                                  style: const TextStyle(fontSize: 11)),
                            ),
                          ]);
                        },
                      ),
                    ),
                    if (launcher.dockOn) dockBar(),
                    Container(
                        width: 120,
                        height: 5,
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: Colors.white54,
                            borderRadius: BorderRadius.circular(3))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget appPicker() {
    final apps = launcher.apps;
    return card(Icons.apps, const Color(0xFF22C55E), 'تطبيقات الشريط',
        'اختر ${launcher.dock.length} من ${launcher.dockMax}',
        child: apps.isEmpty
            ? const Text('افتح درج التطبيقات مرة واحدة وارجع هنا',
                style: TextStyle(color: Colors.white70))
            : SizedBox(
                height: 320,
                child: ListView(children: [
                  for (final a in apps)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      secondary: iconView(a['icon'] as Uint8List, 42),
                      title: Text(a['name'] as String, maxLines: 1),
                      value: launcher.dock.contains(a['package']),
                      onChanged: (v) => launcher.change(() {
                        if (v == true) {
                          if (launcher.dock.length < launcher.dockMax) {
                            launcher.dock.add(a['package'] as String);
                          }
                        } else {
                          launcher.dock.remove(a['package']);
                        }
                      }),
                    ),
                ]),
              ));
  }

  Widget bgImageCard() => card(
        Icons.photo_library,
        const Color(0xFFEC4899),
        'صورة خلفية الشريط',
        bgImage.isEmpty ? 'اختر صورة من الاستوديو' : 'الصورة شغالة، الشفافية بتتحكم فيها',
        trailing: bgImage.isEmpty
            ? null
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(bgImage),
                    width: 52, height: 40, fit: BoxFit.cover)),
        child: Row(children: [
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.image),
              label: Text(bgImage.isEmpty ? 'اختيار صورة' : 'تغيير الصورة'),
              onPressed: () async {
                final path =
                    await designChannel.invokeMethod<String>('pickImage');
                if (path != null) await opts.set('dkBgImage', path);
              },
            ),
          ),
          if (bgImage.isNotEmpty) ...[
            const SizedBox(width: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: const Text('إزالة'),
              onPressed: () => opts.set('dkBgImage', ''),
            ),
          ],
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الشريط السفلي')),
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
                      section('التفعيل والمحتوى'),
                      card(Icons.dock, const Color(0xFF22C55E), 'تفعيل',
                          'إظهار الشريط السفلي',
                          trailing: Switch(
                              value: launcher.dockOn,
                              onChanged: (v) =>
                                  launcher.change(() => launcher.dockOn = v))),
                      card(Icons.grid_view, const Color(0xFF0EA5A4),
                          'عدد رموز الشريط', 'من 3 إلى 6 رموز',
                          child: chips(const ['3', '4', '5', '6'],
                              launcher.dockMax - 3,
                              (i) => launcher.change(
                                  () => launcher.dockMax = i + 3))),
                      appPicker(),
                      card(Icons.auto_awesome, const Color(0xFF8B2CF5),
                          'شريط ذكي حسب الوقت',
                          'تطبيقاتك الأكثر استخداماً في الوقت ده',
                          trailing: Switch(
                              value: launcher.smartDock,
                              onChanged: (v) => launcher
                                  .change(() => launcher.smartDock = v))),
                      section('المظهر الخارجي'),
                      slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز',
                          'حجم رموز الشريط', 'dkSize', 1, .7, 1.3, percent),
                      toggle(Icons.copy, const Color(0xFF64748B),
                          'تطابق حجم سطح المكتب', 'نفس حجم رموز الشاشة',
                          'dkMatchHome', true),
                      toggle(Icons.label, const Color(0xFF3B82F6), 'التسمية',
                          'أسماء تحت رموز الشريط', 'dkLabels'),
                      slide(Icons.text_fields, const Color(0xFF3B82F6),
                          'حجم التسمية', 'حجم خط الأسماء', 'dkLabelSize', 1,
                          .7, 1.4, percent),
                      toggle(Icons.format_bold, const Color(0xFF64748B),
                          'خط مكثف', 'تسمية عريضة', 'dkLabelBold'),
                      toggle(Icons.layers, const Color(0xFF1F2937), 'ظل التسمية',
                          'ظل خلف الأسماء', 'dkLabelShadow', true),
                      slide(Icons.padding, const Color(0xFF64748B), 'الحشو',
                          'المسافة حول الرموز', 'dkPad', 10, 2, 24,
                          (x) => '${x.round()}dp'),
                      section('خلفية الشريط'),
                      toggle(Icons.format_color_fill, const Color(0xFF8B2CF5),
                          'خلفية الشريط', 'لوحة خلف الرموز', 'dkBg', true),
                      bgImageCard(),
                      palette('لون الخلفية', 'dkHue', 'dkSat', 'dkLight', 260,
                          .3, .18),
                      slide(Icons.opacity, const Color(0xFF38BDF8), 'الشفافية',
                          'قدر شفافية الخلفية والصورة', 'dkClear', .35, 0, 1, percent),
                      slide(Icons.rounded_corner, const Color(0xFF8B2CF5),
                          'استدارة أعلى اليسار', 'ركن براهو', 'dkRtl', 28, 0,
                          48, (x) => '${x.round()}'),
                      slide(Icons.rounded_corner, const Color(0xFF8B2CF5),
                          'استدارة أعلى اليمين', 'ركن براهو', 'dkRtr', 28, 0,
                          48, (x) => '${x.round()}'),
                      slide(Icons.rounded_corner, const Color(0xFF8B2CF5),
                          'استدارة أسفل اليسار', 'ركن براهو', 'dkRbl', 28, 0,
                          48, (x) => '${x.round()}'),
                      slide(Icons.rounded_corner, const Color(0xFF8B2CF5),
                          'استدارة أسفل اليمين', 'ركن براهو', 'dkRbr', 28, 0,
                          48, (x) => '${x.round()}'),
                      toggle(Icons.crop_square, const Color(0xFFEC4899),
                          'إطار بلون التمييز', 'خط حول الشريط', 'dkOutline'),
                      palette('لون التمييز والتوهج', 'dkAccentHue',
                          'dkAccentSat', 'dkAccentLight', 280, .9, .65),
                      toggle(Icons.layers, const Color(0xFF64748B), 'ظل',
                          'ظل تحت الشريط', 'dkShadow', true),
                      section('الصفحات والسلوك'),
                      card(Icons.view_carousel, const Color(0xFF0EA5A4),
                          'عدد صفحات الشريط', 'اسحب بين صفحات الشريط',
                          child: chips(const ['1', '2', '3'],
                              opts.n('dkPages', 1) - 1,
                              (i) => opts.set('dkPages', i + 1))),
                      toggle(Icons.loop, const Color(0xFF0EA5A4),
                          'تمرير لا نهائي', 'اسحب بين الأولى والأخيرة',
                          'dkLoop'),
                      toggle(Icons.layers, const Color(0xFF3B82F6),
                          'الشريط فوق سطح المكتب',
                          'يظهر فوق الصفحات ما جواها', 'dkOverlay', true),
                      toggle(Icons.visibility_off, const Color(0xFFEF4444),
                          'إغلاق تلقائي', 'إخفاء الشريط عند تشغيل تطبيق',
                          'dkAutoClose'),
                      toggle(Icons.history, const Color(0xFF64748B),
                          'تذكر المكان', 'الرجوع لنفس صفحة الشريط',
                          'dkRemember'),
                      section('أفكارنا المجنونة'),
                      toggle(Icons.waves, const Color(0xFFEC4899), 'موجة ماك',
                          'الرمز الوسط يكبر ويرتفع وجيرانو معاهو', 'dkWave',
                          true),
                      toggle(Icons.flip, const Color(0xFF38BDF8), 'انعكاس مرآة',
                          'انعكاس الرموز تحتها زي الموية', 'dkMirror'),
                      toggle(Icons.cloud, const Color(0xFF0EA5A4), 'شريط عائم',
                          'الشريط طافي فوق الشاشة ما لاصق تحت', 'dkFloat',
                          true),
                      toggle(Icons.favorite, const Color(0xFFEF4444),
                          'تنفس حي', 'الرموز تكبر وتصغر بنبض هادي',
                          'dkBreathe'),
                      toggle(Icons.wb_incandescent, const Color(0xFFFFC53D),
                          'توهج الشريط', 'هالة بلون التمييز حول الشريط',
                          'dkGlow'),
                      toggle(Icons.auto_awesome, const Color(0xFFFFC53D),
                          'توهج الرموز', 'كل رمز يتوهج بلونو', 'dkIconGlow'),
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
                        child: Center(child: preview(context))),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
