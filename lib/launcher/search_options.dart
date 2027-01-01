import 'package:flutter/material.dart';
import '../core.dart';
import 'config.dart';
import 'home_options.dart';

// All search settings live here, Nova style, plus our radar and magnet.
class SearchSettingsPage extends StatefulWidget {
  const SearchSettingsPage({super.key});
  @override
  State<SearchSettingsPage> createState() => _SearchSettingsPageState();
}

class _SearchSettingsPageState extends State<SearchSettingsPage> {
  int tab = 0; // 0 surface, 1 text, 2 accent

  static const parts = [
    ('السطح', 'sbHue', 'sbSat', 'sbLight', 260.0, .25, .18),
    ('النص', 'sbTextHue', 'sbTextSat', 'sbTextLight', 0.0, 0.0, 1.0),
    ('لون التمييز', 'sbAccentHue', 'sbAccentSat', 'sbAccentLight', 280.0, .9, .65),
  ];

  static const logos = ['عدسة', 'قوقل', 'نجمة', 'برق', 'قلب', 'بدون'];
  static const logoIcons = [
    Icons.search, Icons.g_mobiledata, Icons.star,
    Icons.bolt, Icons.favorite, Icons.circle_outlined,
  ];

  Color colorOf(int i) {
    final (_, h, s, l, dh, ds, dl) = parts[i];
    return hueColor(opts.d(h, dh), opts.d(s, ds), opts.d(l, dl));
  }

  Future<void> setColor(int i, double h, double s, double l) async {
    final (_, hk, sk, lk, _, _, _) = parts[i];
    await opts.set(hk, h);
    await opts.set(sk, s);
    await opts.set(lk, l);
  }

  Widget searchBar() {
    final surface = colorOf(0)
        .withAlpha((255 * (1 - opts.d('sbClear', 0))).round());
    final text = colorOf(1);
    final accent = colorOf(2);
    final radius = opts.d('sbRadius', 30).clamp(0.0, 40.0);
    final height = opts.d('sbHeight', 56).clamp(42.0, 76.0);
    final width = opts.d('sbWidth', 1).clamp(.6, 1.0);
    final logo = opts.n('sbLogo', 0).clamp(0, 5);
    final hint = (opts.v['sbHint'] as String?)?.isNotEmpty == true
        ? opts.v['sbHint'] as String
        : 'ابحث عن تطبيق';
    return Padding(
      padding: const EdgeInsets.all(14),
      child: FractionallySizedBox(
        widthFactor: width,
        child: LiveFx(builder: (t) {
          final radar = opts.b('sbRadar', true);
          return Stack(clipBehavior: Clip.none, children: [
            if (radar)
              for (var i = 0; i < 3; i++)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1 + ((t + i / 3) % 1) * .18,
                    child: Opacity(
                      opacity: (1 - ((t + i / 3) % 1)) * .5,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(radius + 14),
                          border: Border.all(color: accent, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
            Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(radius),
                border: opts.b('sbOutline')
                    ? Border.all(color: accent, width: 2)
                    : null,
                boxShadow: [
                  if (opts.b('sbShadow', true))
                    const BoxShadow(
                        color: Colors.black54,
                        blurRadius: 12,
                        offset: Offset(0, 5)),
                  if (opts.b('sbGlow'))
                    BoxShadow(color: accent, blurRadius: 22, spreadRadius: 2),
                ],
              ),
              child: Row(children: [
                if (logo < 5) Icon(logoIcons[logo], color: accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(hint,
                      style: TextStyle(color: text, fontSize: 16)),
                ),
                if (opts.b('sbWeather')) ...[
                  Icon(Icons.wb_sunny, color: accent, size: 20),
                  const SizedBox(width: 10),
                ],
                if (opts.b('sbVoice', true)) ...[
                  Icon(Icons.mic, color: accent, size: 22),
                  const SizedBox(width: 10),
                ],
                Icon(Icons.tune, color: accent, size: 22),
              ]),
            ),
          ]);
        }),
      ),
    );
  }

  // Phone template, same as the other sections.
  Widget preview(BuildContext context) {
    final place = opts.n('drawerSearch', 0);
    final accent = colorOf(2);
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
                    if (place == 0) searchBar(),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4, mainAxisExtent: 92),
                        itemCount: 24,
                        itemBuilder: (_, i) {
                          final (icon, color, name) =
                              sampleApps[i % sampleApps.length];
                          final magnet = opts.b('sbMagnet', true) && i == 0;
                          final s = magnet ? 62.0 : 52.0;
                          return Opacity(
                            opacity: opts.b('sbMagnet', true) && i > 3
                                ? .55
                                : 1,
                            child: Column(children: [
                              Container(
                                width: s,
                                height: s,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius:
                                      BorderRadius.circular(s * .3),
                                  boxShadow: [
                                    if (magnet)
                                      BoxShadow(
                                          color: accent,
                                          blurRadius: 24,
                                          spreadRadius: 3),
                                  ],
                                ),
                                child: Icon(icon,
                                    size: s * .55, color: Colors.white),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(3, 5, 3, 0),
                                child: Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11)),
                              ),
                            ]),
                          );
                        },
                      ),
                    ),
                    if (place == 1) searchBar(),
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

  Widget swatches() {
    final presets = <(double, double, double)>[
      (0, 0, 1), (0, 0, .85), (0, 0, .6), (0, 0, .35),
      (0, 0, .18), (0, 0, .08), (0, 0, 0),
      for (var i = 0; i < 12; i++) (i * 30.0, .85, .55),
      for (var i = 0; i < 12; i++) (i * 30.0, .45, .75),
      for (var i = 0; i < 12; i++) (i * 30.0, .6, .3),
    ];
    final (_, hk, sk, lk, dh, ds, dl) = parts[tab];
    final curH = opts.d(hk, dh), curS = opts.d(sk, ds), curL = opts.d(lk, dl);
    bool chosen(double h, double s, double l) =>
        (h - curH).abs() < 1 && (s - curS).abs() < .01 && (l - curL).abs() < .01;
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        for (final (h, s, l) in presets)
          GestureDetector(
            onTap: () => setColor(tab, h, s, l),
            child: Container(
              decoration: BoxDecoration(
                color: hueColor(h, s, l),
                shape: BoxShape.circle,
                border: Border.all(
                  color: chosen(h, s, l) ? Colors.white : Colors.white24,
                  width: chosen(h, s, l) ? 3 : 1,
                ),
              ),
              child: chosen(h, s, l)
                  ? Icon(Icons.check,
                      color: l > .6 ? Colors.black : Colors.white)
                  : null,
            ),
          ),
      ],
    );
  }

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
              onChanged: (v) => opts.set(k, v),
            ),
          ]),
        ),
      ]);

  Widget freePalette() {
    final (_, hk, sk, lk, dh, ds, dl) = parts[tab];
    return Column(children: [
      bar('اللون', hk, dh, 360,
          [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
      bar('التشبع', sk, ds, 1, [
        hueColor(opts.d(hk, dh), 0, .5),
        hueColor(opts.d(hk, dh), 1, .5),
      ]),
      bar('الإضاءة', lk, dl, 1, [
        Colors.black,
        hueColor(opts.d(hk, dh), opts.d(sk, ds), .5),
        Colors.white,
      ]),
    ]);
  }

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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('البحث')),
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
              section('مكان الشريط وسلوكه'),
              card(Icons.search, const Color(0xFF8B2CF5), 'موضع شريط البحث',
                  'مكان بحث القائمة',
                  child: chips(const ['الأعلى', 'الأسفل', 'بدون'],
                      opts.n('drawerSearch', 0),
                      (i) => opts.set('drawerSearch', i))),
              card(Icons.keyboard, const Color(0xFF64748B),
                  'فتح لوحة المفاتيح تلقائياً', 'عند فتح القائمة',
                  trailing: Switch(
                      value: launcher.keyboard,
                      onChanged: (v) =>
                          launcher.change(() => launcher.keyboard = v))),
              toggle(Icons.swipe_down, const Color(0xFF38BDF8), 'اسحب لتبحث',
                  'اسحب لتحت في أول القائمة يفتح البحث', 'drawerSwipeSearch',
                  true),
              section('ألوان الشريط'),
              Row(children: [
                for (final (i, p) in parts.indexed)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(end: i < 2 ? 8 : 0),
                      child: ChoiceChip(
                        label: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                  radius: 8, backgroundColor: colorOf(i)),
                              const SizedBox(width: 6),
                              Text(p.$1),
                            ]),
                        selected: tab == i,
                        onSelected: (_) => setState(() => tab = i),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 12),
              card(Icons.palette, const Color(0xFF8B2CF5),
                  'ألوان ${parts[tab].$1}', 'اضغط أي لون جاهز',
                  child: swatches()),
              card(Icons.color_lens, const Color(0xFFEC4899), 'لون حر',
                  'لو عاوز درجة براك',
                  child: freePalette()),
              section('شكل الشريط'),
              slide(Icons.opacity, const Color(0xFF38BDF8), 'الشفافية',
                  'قدر شفافية سطح الشريط', 'sbClear', 0, 0, 1, percent),
              slide(Icons.rounded_corner, const Color(0xFF38BDF8),
                  'استدارة الأركان', 'من مربع لدائري كامل', 'sbRadius', 30,
                  0, 40, (x) => '${x.round()}'),
              slide(Icons.height, const Color(0xFF22C55E), 'ارتفاع الشريط',
                  'طول الشريط عمودياً', 'sbHeight', 56, 42, 76,
                  (x) => '${x.round()}'),
              slide(Icons.width_normal, const Color(0xFF22C55E), 'عرض الشريط',
                  'قدر ما يملأ الشاشة', 'sbWidth', 1, .6, 1, percent),
              toggle(Icons.layers, const Color(0xFF64748B), 'ظل',
                  'ظل تحت الشريط', 'sbShadow', true),
              toggle(Icons.crop_square, const Color(0xFF8B2CF5),
                  'إطار بلون التمييز', 'خط حول الشريط', 'sbOutline'),
              toggle(Icons.wb_incandescent, const Color(0xFFFFC53D),
                  'توهج الشريط', 'هالة بلون التمييز حول الشريط', 'sbGlow'),
              card(Icons.emoji_emotions, const Color(0xFFF59E0B), 'شعار الشريط',
                  'الأيقونة البتظهر في الشريط',
                  child: chips(logos, opts.n('sbLogo', 0),
                      (i) => opts.set('sbLogo', i))),
              card(Icons.text_fields, const Color(0xFF3B82F6), 'نص الشريط',
                  'الكلام البظهر والشريط فاضي',
                  child: FilledButton.icon(
                    icon: const Icon(Icons.edit),
                    label: Text((opts.v['sbHint'] as String?)?.isNotEmpty == true
                        ? opts.v['sbHint'] as String
                        : 'ابحث عن تطبيق'),
                    onPressed: () async {
                      final v = await askName(context,
                          opts.v['sbHint'] as String? ?? '', 'نص الشريط');
                      if (v != null) await opts.set('sbHint', v);
                    },
                  )),
              section('إجراءات الشريط'),
              toggle(Icons.mic, const Color(0xFFEF4444), 'بحث صوتي',
                  'زر مايك في الشريط', 'sbVoice', true),
              toggle(Icons.wb_sunny, const Color(0xFFFFC53D), 'الطقس',
                  'أيقونة طقس في الشريط', 'sbWeather'),
              toggle(Icons.clear, const Color(0xFF64748B), 'زر المسح',
                  'إكس يمسح البحث بسرعة', 'sbClearBtn', true),
              section('نتائج البحث'),
              toggle(Icons.view_agenda, const Color(0xFF0EA5A4),
                  'النتائج في صف واحد', 'بدل شبكة كاملة', 'sbOneRow'),
              toggle(Icons.folder, const Color(0xFFF59E0B),
                  'المجلدات في البحث', 'المجلدات تظهر مع النتائج',
                  'sbFolders', true),
              toggle(Icons.calculate, const Color(0xFF22C55E), 'آلة حاسبة',
                  'اكتب عملية حسابية والنتيجة تظهر', 'sbCalc', true),
              toggle(Icons.swap_horiz, const Color(0xFF38BDF8), 'تحويل وحدات',
                  'كيلو، متر، دولار، ودرجة حرارة', 'sbUnits', true),
              toggle(Icons.spellcheck, const Color(0xFF8B2CF5), 'بحث تقريبي',
                  'يلقى التطبيق حتى لو غلطت في حرف', 'sbFuzzy', true),
              toggle(Icons.open_in_new, const Color(0xFFEC4899),
                  'فتح النتيجة الوحيدة', 'لو باقي تطبيق واحد يفتح براهو',
                  'sbAutoOpen'),
              toggle(Icons.history, const Color(0xFF64748B), 'عمليات بحث سابقة',
                  'آخر كلمات بحثت بيها', 'sbHistory', true),
              section('البحث باستخدام'),
              toggle(Icons.search, const Color(0xFF3B82F6), 'قوقل',
                  'ابحث في قوقل', 'sbGoogle', true),
              toggle(Icons.play_circle, const Color(0xFFEF4444), 'يوتيوب',
                  'ابحث في يوتيوب', 'sbYoutube', true),
              toggle(Icons.shop, const Color(0xFF22C55E), 'متجر بلاي',
                  'ابحث في المتجر', 'sbPlay', true),
              toggle(Icons.menu_book, const Color(0xFF64748B), 'ويكيبيديا',
                  'ابحث في ويكيبيديا', 'sbWiki'),
              toggle(Icons.map, const Color(0xFF0EA5A4), 'الخرائط',
                  'ابحث في الخرائط', 'sbMaps'),
              toggle(Icons.music_note, const Color(0xFF22C55E), 'سبوتيفاي',
                  'ابحث في سبوتيفاي', 'sbSpotify'),
              section('أفكارنا المجنونة'),
              toggle(Icons.radar, const Color(0xFFEC4899), 'رادار البحث',
                  'حلقات سونار تطلع من الشريط وانت بتكتب', 'sbRadar', true),
              toggle(Icons.attractions, const Color(0xFF8B2CF5),
                  'مغناطيس النتائج',
                  'أقرب نتيجة تكبر وتتوهج والباقي يبهت', 'sbMagnet', true),
              toggle(Icons.auto_awesome, const Color(0xFFFFC53D),
                  'حروف طائرة', 'حروف كلمتك تطير فوق النتائج', 'sbLetters'),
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
