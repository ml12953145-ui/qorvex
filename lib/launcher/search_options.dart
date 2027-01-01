import 'package:flutter/material.dart';
import '../core.dart';
import 'config.dart';
import 'home_options.dart';

// Search bar colours, Nova style: surface, text, accent.
class SearchSettingsPage extends StatefulWidget {
  const SearchSettingsPage({super.key});
  @override
  State<SearchSettingsPage> createState() => _SearchSettingsPageState();
}

class _SearchSettingsPageState extends State<SearchSettingsPage> {
  int tab = 0; // 0 surface, 1 text, 2 accent

  // Each part: hue, saturation, lightness keys and defaults.
  static const parts = [
    ('السطح', 'sbHue', 'sbSat', 'sbLight', 260.0, .25, .18),
    ('النص', 'sbTextHue', 'sbTextSat', 'sbTextLight', 0.0, 0.0, 1.0),
    ('لون التمييز', 'sbAccentHue', 'sbAccentSat', 'sbAccentLight', 280.0, .9, .65),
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

  Widget preview() {
    final surface = colorOf(0)
        .withAlpha((255 * (1 - opts.d('sbClear', 0))).round());
    final text = colorOf(1);
    final accent = colorOf(2);
    final radius = opts.d('sbRadius', 30).clamp(0.0, 40.0);
    return Container(
      height: 150,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          hueColor(260, .6, .25),
          hueColor(320, .7, .35),
        ]),
        borderRadius: BorderRadius.circular(24),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(radius),
          border: opts.b('sbOutline')
              ? Border.all(color: accent, width: 2)
              : null,
          boxShadow: [
            if (opts.b('sbShadow', true))
              const BoxShadow(
                  color: Colors.black54, blurRadius: 12, offset: Offset(0, 5)),
          ],
        ),
        child: Row(children: [
          Icon(Icons.search, color: accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text('ابحث عن تطبيق',
                style: TextStyle(color: text, fontSize: 16)),
          ),
          Icon(Icons.mic, color: accent, size: 22),
          const SizedBox(width: 12),
          Icon(Icons.tune, color: accent, size: 22),
        ]),
      ),
    );
  }

  Widget swatches() {
    // Ready colours: greys first, then the full wheel in two rows.
    final presets = <(double, double, double)>[
      (0, 0, 1), (0, 0, .85), (0, 0, .6), (0, 0, .35),
      (0, 0, .18), (0, 0, .08), (0, 0, 0),
      for (var i = 0; i < 12; i++) (i * 30.0, .85, .55),
      for (var i = 0; i < 12; i++) (i * 30.0, .45, .75),
      for (var i = 0; i < 12; i++) (i * 30.0, .6, .3),
    ];
    final (_, hk, sk, lk, dh, ds, dl) = parts[tab];
    final curH = opts.d(hk, dh), curS = opts.d(sk, ds), curL = opts.d(lk, dl);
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
                  color: (h - curH).abs() < 1 &&
                          (s - curS).abs() < .01 &&
                          (l - curL).abs() < .01
                      ? Colors.white
                      : Colors.white24,
                  width: (h - curH).abs() < 1 &&
                          (s - curS).abs() < .01 &&
                          (l - curL).abs() < .01
                      ? 3
                      : 1,
                ),
              ),
              child: (h - curH).abs() < 1 &&
                      (s - curS).abs() < .01 &&
                      (l - curL).abs() < .01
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

  Widget card(String title, String subtitle, Widget child) => Container(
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
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: TextStyle(
                    fontSize: 13, color: Colors.white.withAlpha(150))),
            const SizedBox(height: 12),
            child,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('شريط البحث')),
        body: ListenableBuilder(
          listenable: opts,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(12),
            children: [
              preview(),
              const SizedBox(height: 12),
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
              card('ألوان ${parts[tab].$1}', 'اضغط أي لون جاهز', swatches()),
              card('لون حر', 'لو عاوز درجة براك', freePalette()),
              card(
                'شكل الشريط',
                'شفافية واستدارة وظل وإطار',
                Column(children: [
                  Text(
                      'الشفافية ${(opts.d('sbClear', 0) * 100).round()}%'),
                  Slider(
                    value: opts.d('sbClear', 0).clamp(0.0, 1.0),
                    min: 0,
                    max: 1,
                    onChanged: (v) => opts.set('sbClear', v),
                  ),
                  Text(
                      'استدارة الأركان ${opts.d('sbRadius', 30).round()}'),
                  Slider(
                    value: opts.d('sbRadius', 30).clamp(0.0, 40.0),
                    min: 0,
                    max: 40,
                    onChanged: (v) => opts.set('sbRadius', v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('ظل'),
                    value: opts.b('sbShadow', true),
                    onChanged: (v) => opts.set('sbShadow', v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إطار بلون التمييز'),
                    value: opts.b('sbOutline'),
                    onChanged: (v) => opts.set('sbOutline', v),
                  ),
                ]),
              ),
            ],
          ),
        ),
      );
}
