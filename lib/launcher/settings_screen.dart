import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'config.dart';
import 'home_options.dart';
import 'icon.dart';
import 'search_options.dart';
import 'wallpaper.dart';

class LauncherSettings extends StatelessWidget {
  const LauncherSettings({super.key, required this.store, this.initialTab = 0});
  final int initialTab;
  final Store store;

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

  Widget section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
        child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0EA5A4))),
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

  Widget slide(IconData icon, Color color, String title, String subtitle,
      double value, double min, double max, void Function(double) set,
      String Function(double) show) {
    final x = value.clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(12)),
          child: Text(show(x), style: const TextStyle(fontSize: 13)),
        ),
        child: Slider(value: x, min: min, max: max, onChanged: set));
  }

  Widget toggle(IconData icon, Color color, String title, String subtitle,
          bool value, void Function(bool) set) =>
      card(icon, color, title, subtitle, trailing: Switch(value: value, onChanged: set));

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color = hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max, List<Color> colors) => Row(children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(child: Stack(alignment: Alignment.center, children: [
            Container(
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(7), gradient: LinearGradient(colors: colors)),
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
          bar('التشبع', satKey, sat, 1, [hueColor(opts.d(hueKey, hue), 0, .5), hueColor(opts.d(hueKey, hue), 1, .5)]),
          bar('الإضاءة', lightKey, light, 1, [Colors.black, hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5), Colors.white]),
        ]));
  }

  // Real app if loaded, otherwise a sample so the template is never empty.
  Widget appIcon(int i, double s) {
    if (i < launcher.apps.length) {
      return iconView(launcher.apps[i]['icon'] as Uint8List, s);
    }
    final (icon, color, _) = sampleApps[i % sampleApps.length];
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(s * .3)),
      child: Icon(icon, size: s * .55, color: Colors.white),
    );
  }

  String appName(int i) => i < launcher.apps.length
      ? launcher.apps[i]['name'] as String
      : sampleApps[i % sampleApps.length].$3;

  Widget preview(BuildContext context, Color accent) {
    Widget button(double top, double height, {required bool left}) => Positioned(
        top: top, left: left ? 0 : null, right: left ? null : 0,
        child: Container(width: 5, height: height,
            decoration: BoxDecoration(color: const Color(0xFF5B5B66), borderRadius: BorderRadius.circular(3))));
    return FittedBox(
      child: SizedBox(
        width: 386, height: 824,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [
            button(170, 56, left: true),
            button(240, 90, left: true),
            button(220, 110, left: false),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(56),
                  border: Border.all(color: const Color(0xFF6E6E7A), width: 4)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: Wallpaper(fallback: [accent.withAlpha(90), ink], child: screen(context)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget screen(BuildContext context) {
    final s = launcher.size;
    final place = opts.n('drawerSearch', 0);
    final tint = hueColor(opts.d('drawerHue', 260), opts.d('drawerSat', .5), opts.d('drawerLight', .12));
    final sbSurface = hueColor(opts.d('sbHue', 260), opts.d('sbSat', .25), opts.d('sbLight', .18))
        .withAlpha((255 * (1 - opts.d('sbClear', 0))).round());
    final sbText = hueColor(opts.d('sbTextHue', 0), opts.d('sbTextSat', 0), opts.d('sbTextLight', 1));
    final sbAccent = hueColor(opts.d('sbAccentHue', 280), opts.d('sbAccentSat', .9), opts.d('sbAccentLight', .65));
    final search = Container(
      height: 46, margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: sbSurface,
        borderRadius: BorderRadius.circular(opts.d('sbRadius', 30).clamp(0.0, 40.0)),
        border: opts.b('sbOutline') ? Border.all(color: sbAccent, width: 2) : null,
        boxShadow: [
          if (opts.b('sbShadow', true))
            const BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 5)),
        ],
      ),
      child: Row(children: [
        Icon(Icons.search, size: 20, color: sbAccent),
        const SizedBox(width: 8),
        Text('ابحث عن تطبيق', style: TextStyle(color: sbText, fontSize: 14)),
        const Spacer(),
        Icon(Icons.tune, size: 20, color: sbAccent),
      ]),
    );
    return ColoredBox(
      color: tint.withAlpha((255 * opts.d('drawerTint', .35)).round()),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 0),
          child: Stack(alignment: Alignment.center, children: [
            Row(children: [
              Text(TimeOfDay.now().format(context), style: const TextStyle(fontSize: 13)),
              const Spacer(),
              const Icon(Icons.wifi, size: 15),
              const SizedBox(width: 6),
              const Icon(Icons.battery_full, size: 15),
            ]),
            const CircleAvatar(radius: 9, backgroundColor: Colors.black),
          ]),
        ),
        if (place == 0) search,
        Expanded(child: LiveFx(builder: (t) {
          final zoom = opts.n('drawerZoom', 0);
          final power = opts.d('drawerZoomPower', .12).clamp(0.0, .35);
          var scale = 1.0, angle = 0.0, opacity = 1.0;
          final zt = Curves.easeInOut.transform(t);
          switch (zoom) {
            case 1: scale = 1 + power * zt;
            case 2: scale = 1 - power * zt;
            case 3: scale = 1 + power * sin(zt * pi * 2).abs();
            case 4: angle = (zt - .5) * power;
            case 5: opacity = 1 - .55 * zt; scale = 1 + power * zt;
            case 6: scale = 1 + power * sin(zt * pi);
          }
          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: Transform.rotate(
                angle: angle,
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: launcher.columns, mainAxisExtent: s + 40),
                  itemCount: launcher.columns * 6,
                  itemBuilder: (_, i) {
                    final baseGlow = opts.d('drawerGlow', 0).clamp(0.0, 22.0);
                    final mode = opts.n('drawerGlowMode', 0);
                    final phase = (t + (i ~/ launcher.columns) / 6) % 1;
                    final glow = switch (mode) {
                      1 => baseGlow * (.45 + .55 * t),
                      4 => baseGlow * (.3 + .7 * sin(phase * pi)),
                      _ => baseGlow,
                    };
                    final glowColor = mode == 2
                        ? hueColor(t * 360 + i * 18, .95, .6)
                        : hueColor(opts.d('drawerGlowHue', 280), .9, .6);
                    return Column(children: [
                      Container(
                        width: s, height: s,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(s * .3),
                          boxShadow: [
                            if (glow > 0) BoxShadow(color: glowColor, blurRadius: glow, spreadRadius: glow / 4),
                            if (glow > 0 && opts.b('drawerGlowDouble'))
                              BoxShadow(color: glowColor.withAlpha(150), blurRadius: glow * 2.2, spreadRadius: glow / 2),
                          ],
                        ),
                        child: appIcon(i, s),
                      ),
                      if (launcher.labels)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
                          child: Text(appName(i),
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: launcher.labelSize,
                                  color: hueColor(opts.d('drawerLabelHue', 0), opts.d('drawerLabelSat', 0), opts.d('drawerLabelLight', 1)))),
                        ),
                    ]);
                  },
                ),
              ),
            ),
          );
        })),
        if (place == 1) search,
        Container(width: 120, height: 5, margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(3))),
      ]),
    );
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
                onPressed: () => const MethodChannel('qorvex/apps').invokeMethod('homeSettings'),
              ),
            ]),
        body: ListenableBuilder(
          listenable: Listenable.merge([launcher, store, opts]),
          builder: (context, _) {
            final accent = accents[store.accent];
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
                      section('المظهر'),
                      card(Icons.grid_view, const Color(0xFF0EA5A4), 'شبكة القائمة',
                          'لوحة أرقام: ${launcher.columns} أعمدة',
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            IconButton.filledTonal(icon: const Icon(Icons.remove),
                              onPressed: launcher.columns > 3 ? () => launcher.change(() => launcher.columns--) : null),
                            SizedBox(width: 64, child: Text('${launcher.columns}', textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800))),
                            IconButton.filledTonal(icon: const Icon(Icons.add),
                              onPressed: launcher.columns < 7 ? () => launcher.change(() => launcher.columns++) : null),
                          ])),
                      slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز', 'حجم أيقونات القائمة',
                          launcher.size, 36, 56, (v) => launcher.change(() => launcher.size = v), (x) => '${x.round()}dp'),
                      toggle(Icons.label, const Color(0xFF3B82F6), 'التسمية', 'أسماء التطبيقات تحت الرموز',
                          launcher.labels, (v) => launcher.change(() => launcher.labels = v)),
                      slide(Icons.text_fields, const Color(0xFF3B82F6), 'حجم التسمية', 'حجم خط الأسماء',
                          launcher.labelSize, 9, 15, (v) => launcher.change(() => launcher.labelSize = v), (x) => '${x.round()}'),
                      palette('لون التسمية', 'drawerLabelHue', 'drawerLabelSat', 'drawerLabelLight', 0, 0, 1),
                      pick(Icons.font_download, const Color(0xFF64748B), 'الخط', 'خط أسماء التطبيقات',
                          const ['الأول', 'الثاني', 'الثالث'], launcher.font,
                          (i) => launcher.change(() => launcher.font = i)),
                      palette('لون خلفية القائمة', 'drawerHue', 'drawerSat', 'drawerLight', 260, .5, .12),
                      slide(Icons.opacity, const Color(0xFF38BDF8), 'قوة لون الخلفية', 'قدر ظهور اللون فوق الخلفية',
                          opts.d('drawerTint', .35), 0, 1, (v) => opts.set('drawerTint', v), (x) => '${(x * 100).round()}%'),
                      section('البحث'),
                      card(Icons.palette, const Color(0xFF8B2CF5), 'ألوان شريط البحث',
                          'السطح والنص ولون التمييز، زي نوفا',
                          trailing: const Icon(Icons.chevron_left),
                          child: FilledButton.icon(
                            icon: const Icon(Icons.color_lens),
                            label: const Text('افتح ألوان البحث'),
                            onPressed: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const SearchSettingsPage())),
                          )),
                      pick(Icons.search, const Color(0xFF8B2CF5), 'موضع شريط البحث', 'مكان بحث القائمة',
                          const ['الأعلى', 'الأسفل', 'بدون'], opts.n('drawerSearch', 0),
                          (i) => opts.set('drawerSearch', i)),
                      toggle(Icons.keyboard, const Color(0xFF64748B), 'فتح لوحة المفاتيح تلقائياً', 'عند فتح القائمة',
                          launcher.keyboard, (v) => launcher.change(() => launcher.keyboard = v)),
                      section('الحركة والتأثيرات'),
                      slide(Icons.wb_incandescent, const Color(0xFFFFC53D), 'توهج الرموز', 'هالة ضوئية حول رموز القائمة',
                          opts.d('drawerGlow', 0), 0, 22, (v) => opts.set('drawerGlow', v), (x) => '${x.round()}dp'),
                      pick(Icons.animation, const Color(0xFFFFC53D), 'نمط التوهج', 'نابض، قوس قزح، أو موجة تمشي في الصفوف',
                          glowModes, opts.n('drawerGlowMode', 0), (i) => opts.set('drawerGlowMode', i)),
                      palette('لون التوهج', 'drawerGlowHue', 'drawerGlowSat', 'drawerGlowLight', 280, .9, .6),
                      toggle(Icons.blur_on, const Color(0xFF8B2CF5), 'هالة مزدوجة', 'طبقة توهج ثانية أوسع وأخف',
                          opts.b('drawerGlowDouble'), (v) => opts.set('drawerGlowDouble', v)),
                      pick(Icons.zoom_in, const Color(0xFFEC4899), 'تأثير التكبير والتصغير', 'حركة القائمة عند فتحها وفتح التطبيقات',
                          zoomModes, opts.n('drawerZoom', 0), (i) => opts.set('drawerZoom', i)),
                      slide(Icons.open_in_full, const Color(0xFFEC4899), 'قوة التأثير', 'قدر التكبير أو التصغير',
                          opts.d('drawerZoomPower', .12), 0, .35, (v) => opts.set('drawerZoomPower', v), (x) => '${(x * 100).round()}%'),
                      pick(Icons.waves, const Color(0xFF22C55E), 'تأثير تمرير الصفحات', 'حركة الصفحات داخل القائمة',
                          const ['بدون', 'موجة', 'تكبير', 'ميلان'], launcher.effect,
                          (i) => launcher.change(() => launcher.effect = i)),
                      toggle(Icons.swap_horiz, const Color(0xFF0EA5A4), 'التمرير الأفقي', 'صفحات بدل التمرير العمودي',
                          launcher.horizontal, (v) => launcher.change(() => launcher.horizontal = v)),
                      section('التنظيم'),
                      pick(Icons.sort, const Color(0xFF3B82F6), 'ترتيب التطبيقات', 'كيف تترتب القائمة',
                          const ['أبجدي', 'حسب وقت اليوم', 'الأكثر استخداماً'], launcher.sortMode,
                          (i) => launcher.change(() => launcher.sortMode = i)),
                      toggle(Icons.star, const Color(0xFFFFC53D), 'صف الأكثر استخداماً', 'أكثر تطبيقاتك في الأعلى',
                          launcher.topUsed, (v) => launcher.change(() => launcher.topUsed = v)),
                      for (final id in launcher.hidden)
                        card(Icons.visibility, const Color(0xFF64748B),
                            'إظهار: ${launcher.apps.where((a) => a['package'] == id).map((a) => a['name']).firstOrNull ?? id}',
                            'تطبيق مخفي حالياً',
                            trailing: IconButton(icon: const Icon(Icons.visibility),
                              onPressed: () => launcher.change(() => launcher.hidden.remove(id)))),
                      section('السلوك'),
                      toggle(Icons.close, const Color(0xFFEF4444), 'إغلاق تلقائي', 'إغلاق القائمة بعد فتح تطبيق',
                          opts.b('drawerAutoClose', true), (v) => opts.set('drawerAutoClose', v)),
                      toggle(Icons.history, const Color(0xFF64748B), 'تذكر المكان', 'الرجوع لنفس موضع التمرير',
                          opts.b('drawerRemember'), (v) => opts.set('drawerRemember', v)),
                      toggle(Icons.loop, const Color(0xFF0EA5A4), 'تمرير لا نهائي', 'اسحب بين الصفحة الأولى والأخيرة',
                          opts.b('drawerLoop'), (v) => opts.set('drawerLoop', v)),
                      toggle(Icons.tab, const Color(0xFF8B2CF5), 'تبويبات المجموعات', 'الكل والأكثر استخداماً',
                          opts.b('drawerTabs', true), (v) => opts.set('drawerTabs', v)),
                      toggle(Icons.folder, const Color(0xFFFFC53D), 'المجلدات أولاً', 'المجلدات قبل التطبيقات',
                          opts.b('drawerFoldersFirst', true), (v) => opts.set('drawerFoldersFirst', v)),
                      toggle(Icons.sort_by_alpha, const Color(0xFF22C55E), 'شريط التمرير الأبجدي', 'اقفز لحرف بسرعة من الجنب',
                          opts.b('drawerFastScroll', true), (v) => opts.set('drawerFastScroll', v)),
                      toggle(Icons.swipe_down, const Color(0xFF38BDF8), 'اسحب لتبحث', 'اسحب لتحت في أول القائمة يفتح البحث',
                          opts.b('drawerSwipeSearch', true), (v) => opts.set('drawerSwipeSearch', v)),
                    ],
                  ),
                ),
                Positioned(
                  top: 0, left: 0, right: 0, height: phoneH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [bg, bg, bg.withAlpha(0)], stops: const [0, 0.82, 1]),
                    ),
                    child: Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 26),
                        child: Center(child: preview(context, accent))),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
