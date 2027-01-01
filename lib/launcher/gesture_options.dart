import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../core.dart';
import 'config.dart';
import 'home_options.dart';

const gestureActions = [
  'بدون',
  'درج التطبيقات',
  'البحث',
  'الإعدادات',
  'إظهار التنبيهات',
  'قفل الشاشة',
  'الخلاصة',
  'التطبيقات الأخيرة',
  'معاينات سطح المكتب',
  'صفحة فاضية للتصميم',
  'الصفحة الافتراضية',
  'إعدادات الهاتف',
  'الواي فاي',
  'البلوتوث',
  'الكشاف',
  'وضع الطيران',
  'عدم الإزعاج',
  'تطبيق مخصص',
];

const gestureAnimations = [
  'بدون',
  'انفجار أيقونات',
  'موجة',
  'زوم سريع',
  'قلب صفحة',
  'شلال',
  'دوامة',
  'تلاشي سريع',
  'انزلاق',
  'نبضة',
];

class CustomPicker extends StatefulWidget {
  const CustomPicker({super.key});
  @override
  State<CustomPicker> createState() => _CustomPickerState();
}

class _CustomPickerState extends State<CustomPicker> {
  List<Map> allApps = launcher.apps;
  String query = '';

  @override
  void initState() {
    super.initState();
    if (allApps.isEmpty) load();
  }

  Future<void> load() async {
    try {
      final list = await installedApps();
      if (mounted) setState(() => allApps = list);
    } catch (_) {}
  }

  Widget tile(IconData icon, String label, String id, Color color,
          {bool big = false}) =>
      Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.pop(context, (id, label)),
          child: Container(
            padding: EdgeInsets.all(big ? 12 : 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                color.withAlpha(big ? 90 : 45),
                color.withAlpha(18),
              ]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withAlpha(90)),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: big ? 44 : 36,
                height: big ? 44 : 36,
                decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(big ? 14 : 11)),
                child: Icon(icon, color: Colors.white, size: big ? 24 : 19),
              ),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: big ? 13 : 10, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
      );

  Widget dressRow() {
    final hues = [260.0, 320.0, 190.0, 150.0, 40.0, 0.0];
    final image = opts.v['pickerImage'] as String? ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
      child: Row(children: [
        for (final h in hues)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () async {
                await opts.set('pickerHue', h);
                await opts.set('pickerImage', '');
                if (mounted) setState(() {});
              },
              child: CircleAvatar(
                  radius: 13, backgroundColor: hueColor(h, .8, .5)),
            ),
          ),
        const Spacer(),
        IconButton(
          tooltip: 'صورة من الاستوديو',
          icon: const Icon(Icons.photo_library),
          onPressed: () async {
            final path =
                await designChannel.invokeMethod<String>('pickImage');
            if (path != null) {
              await opts.set('pickerImage', path);
              if (mounted) setState(() {});
            }
          },
        ),
        if (image.isNotEmpty)
          IconButton(
            tooltip: 'مسح الصورة',
            icon: const Icon(Icons.image_not_supported_outlined),
            onPressed: () async {
              await opts.set('pickerImage', '');
              if (mounted) setState(() {});
            },
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shortcuts = <(IconData, String, String, Color)>[
      (Icons.wifi, 'الواي فاي', 'phone:wifi', const Color(0xFF38BDF8)),
      (Icons.bluetooth, 'البلوتوث', 'phone:bluetooth', const Color(0xFF3B82F6)),
      (Icons.flashlight_on, 'الكشاف', 'phone:torch', const Color(0xFFFFC53D)),
      (Icons.airplanemode_active, 'وضع الطيران', 'phone:airplane', const Color(0xFFF97316)),
      (Icons.do_not_disturb, 'عدم الإزعاج', 'phone:dnd', const Color(0xFFEF4444)),
      (Icons.brightness_6, 'السطوع', 'phone:brightness', const Color(0xFFFFC53D)),
      (Icons.volume_up, 'الصوت', 'phone:volume', const Color(0xFF22C55E)),
      (Icons.battery_full, 'البطارية', 'phone:battery', const Color(0xFF22C55E)),
      (Icons.location_on, 'الموقع', 'phone:location', const Color(0xFFEC4899)),
      (Icons.camera_alt, 'الكاميرا', 'phone:camera', const Color(0xFF8B2CF5)),
      (Icons.lock, 'قفل الشاشة', 'phone:lock', const Color(0xFF64748B)),
      (Icons.search, 'البحث', 'phone:search', const Color(0xFF0EA5A4)),
    ];
    final apps = allApps
        .where((a) =>
            query.isEmpty ||
            (a['name'] as String).toLowerCase().contains(query.toLowerCase()))
        .toList();
    final size = MediaQuery.sizeOf(context);
    final hue = opts.d('pickerHue', 260);
    final image = opts.v['pickerImage'] as String? ?? '';
    final clear = opts.d('pickerClear', .05).clamp(0.0, .8);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Container(
        width: size.width * .92,
        height: size.height * .68,
        decoration: BoxDecoration(
          gradient: image.isEmpty
              ? LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    hueColor(hue, .55, .16)
                        .withAlpha((255 * (1 - clear)).round()),
                    hueColor(hue + 50, .6, .08)
                        .withAlpha((255 * (1 - clear)).round()),
                  ])
              : null,
          image: image.isEmpty
              ? null
              : DecorationImage(
                  image: FileImage(File(image)),
                  fit: BoxFit.cover,
                  opacity: 1 - clear,
                  colorFilter: ColorFilter.mode(
                      Colors.black.withAlpha(120), BlendMode.darken),
                ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: hueColor(hue, .8, .6).withAlpha(120)),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 12)),
          ],
        ),
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(3))),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 2),
            child: Text('اختار بحريتك',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          dressRow(),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
            child: Row(children: [
              const Icon(Icons.opacity, size: 18),
              Expanded(
                child: Slider(
                    value: clear,
                    min: 0,
                    max: .8,
                    onChanged: (v) async {
                      await opts.set('pickerClear', v);
                      if (mounted) setState(() {});
                    }),
              ),
              const Text('شفافية', style: TextStyle(fontSize: 12)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن تطبيق أو اختصار',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                filled: true,
                fillColor: Colors.black.withAlpha(90),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(14), children: [
              Row(children: [
                Expanded(
                    child: tile(Icons.settings, 'إعدادات الهاتف',
                        'phone:settings', const Color(0xFF0EA5A4),
                        big: true)),
                const SizedBox(width: 10),
                Expanded(
                    child: tile(Icons.apps, 'درج التطبيقات', 'phone:drawer',
                        const Color(0xFF8B2CF5),
                        big: true)),
              ]),
              const Padding(
                padding: EdgeInsets.fromLTRB(2, 16, 2, 8),
                child: Text('اختصارات الهاتف',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF0EA5A4))),
              ),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: .85,
                children: [
                  for (final (icon, label, id, color) in shortcuts)
                    tile(icon, label, id, color),
                ],
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(2, 16, 2, 8),
                child: Text('التطبيقات',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFFEC4899))),
              ),
              if (apps.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('جاري تحميل التطبيقات...',
                      textAlign: TextAlign.center),
                ),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: .85,
                children: [
                  for (final a in apps)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.pop(context,
                            (a['package'] as String, a['name'] as String)),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(70),
                            borderRadius: BorderRadius.circular(18),
                            border:
                                Border.all(color: Colors.white.withAlpha(20)),
                          ),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: hueColor(
                                          (a['name'] as String).hashCode %
                                              360
                                                  .toDouble(),
                                          .6,
                                          .45)
                                      .withAlpha(210),
                                  child: Text(
                                      (a['name'] as String)
                                          .characters
                                          .first
                                          .toUpperCase(),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(height: 5),
                                Text(a['name'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 10)),
                              ]),
                        ),
                      ),
                    ),
                ],
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class GestureSettingsPage extends StatelessWidget {
  const GestureSettingsPage({super.key});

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

  Widget chips(List<String> labels, int value, ValueChanged<int> pick) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (i, label) in labels.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => pick(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: i == value
                          ? const Color(0xFF0EA5A4)
                          : Colors.white.withAlpha(16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: i == value
                              ? const Color(0xFF0EA5A4)
                              : Colors.white.withAlpha(28)),
                    ),
                    child: Text(label,
                        style: TextStyle(
                            color: i == value ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ),
        ]),
      );

  Future<void> pickCustom(BuildContext context, String k) async {
    final chosen = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const CustomPicker(),
    );
    if (chosen != null) {
      await opts.set('$k:app', chosen.$1);
      await opts.set('$k:appName', chosen.$2);
    }
  }

  Widget toggle(IconData icon, Color color, String title, String subtitle,
          String k) =>
      card(icon, color, title, subtitle,
          trailing:
              Switch(value: opts.b(k), onChanged: (v) => opts.set(k, v)));

  Widget gesture(BuildContext context, IconData icon, Color color,
      String title, String k,
      [String? hint]) {
    final value = opts.n(k, 0).clamp(0, gestureActions.length - 1);
    final customName = opts.v['$k:appName'] as String? ?? '';
    final subtitle = value == 17 && customName.isNotEmpty
        ? customName
        : (hint ?? gestureActions[value]);
    return card(icon, color, title, subtitle,
        trailing: IconButton(
          icon: const Icon(Icons.play_circle_outline),
          tooltip: 'تجربة في المعاينة',
          onPressed: () => opts.set('gPreview', k),
        ),
        child: chips(gestureActions, value, (i) async {
          opts.set(k, i);
          opts.set('gPreview', k);
          opts.set('gAnimFor', i);
          if (i == 17) await pickCustom(context, k);
        }));
  }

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

  Widget customBox(BuildContext context) {
    final previewKey = opts.v['gPreview'] as String? ?? 'gUp';
    final target = opts.n(previewKey, 0).clamp(0, gestureActions.length - 1);
    final customName = opts.v['$previewKey:appName'] as String? ?? '';
    return card(
      Icons.tune,
      const Color(0xFF0EA5A4),
      'التخصيص',
      target == 17 && customName.isNotEmpty
          ? customName
          : gestureActions[target],
      child: chips(gestureActions, target, (i) async {
        opts.set(previewKey, i);
        opts.set('gAnimFor', i);
        if (i == 17) await pickCustom(context, previewKey);
      }),
    );
  }

  // Animation in its own box, first right after the template.
  Widget animationBox() {
    final previewKey = opts.v['gPreview'] as String? ?? 'gUp';
    final target = opts.n(previewKey, 0).clamp(0, gestureActions.length - 1);
    final anim = opts.n('anim:$target', 0)
        .clamp(0, gestureAnimations.length - 1);
    final speed = opts.d('gAnimSpeed', .18).clamp(.08, .6);
    return card(
      Icons.animation,
      const Color(0xFFEC4899),
      'الأنميشن',
      gestureAnimations[anim],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        chips(gestureAnimations, anim, (i) {
          opts.set('anim:$target', i);
          opts.set('gAnimPlay', DateTime.now().millisecondsSinceEpoch);
        }),
        const SizedBox(height: 10),
        Row(children: [
          const Text('السرعة', style: TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          Text(speed <= .15
              ? 'لمحة بصر'
              : speed <= .3
                  ? 'سريعة'
                  : 'هادية'),
        ]),
        Slider(
            value: speed,
            min: .08,
            max: .6,
            onChanged: (v) => opts.set('gAnimSpeed', v)),
      ]),
    );
  }

  (String, IconData, Offset) previewInfo() {
    final k = opts.v['gPreview'] as String? ?? 'gUp';
    return switch (k) {
      'gDown' => ('مرر للأسفل', Icons.arrow_downward, const Offset(0, 1)),
      'gLeft' => ('مرر يساراً', Icons.arrow_back, const Offset(-1, 0)),
      'gRight' => ('مرر يميناً', Icons.arrow_forward, const Offset(1, 0)),
      'gEdgeLeft' => ('من الحافة اليسرى', Icons.arrow_forward, const Offset(1, 0)),
      'gEdgeRight' => ('من الحافة اليمنى', Icons.arrow_back, const Offset(-1, 0)),
      'gDouble' => ('نقرة مزدوجة', Icons.touch_app, Offset.zero),
      'gTriple' => ('نقرة ثلاثية', Icons.touch_app, Offset.zero),
      'gPinchIn' => ('قرصة للداخل', Icons.pinch, Offset.zero),
      'gPinchOut' => ('قرصة للخارج', Icons.open_in_full, Offset.zero),
      'gDiagonal' => ('سحب قطري', Icons.north_east, const Offset(1, -1)),
      'gCorner' => ('سحب من الركن', Icons.north_west, const Offset(-1, -1)),
      'gLetter' => ('رسم حرف', Icons.draw, const Offset(1, 1)),
      'gSecret' => ('سلسلة سرية', Icons.lock_outline, Offset.zero),
      'gAppUp' => ('سحب أيقونة لفوق', Icons.swipe_up, const Offset(0, -1)),
      'gAppDown' => ('سحب أيقونة لتحت', Icons.swipe_down, const Offset(0, 1)),
      'gSwipeHold' => ('سحب وانتظار', Icons.hourglass_empty, const Offset(0, -1)),
      'gCircleApp' => ('دائرة حول تطبيق', Icons.circle_outlined, Offset.zero),
      'gDay' => ('إيماءة النهار', Icons.wb_sunny, const Offset(0, -1)),
      'gNight' => ('إيماءة الليل', Icons.nightlight_round, const Offset(0, -1)),
      'gOpposite' => ('إصبعين عكس بعض', Icons.swap_vert, Offset.zero),
      'gLongLevels' => ('ضغطة متدرجة', Icons.layers, Offset.zero),
      'gMirror' => ('إيماءة مرآة', Icons.flip, const Offset(1, 0)),
      'gEdgeTop' => ('نقرة جنب الكاميرا', Icons.flashlight_on, Offset.zero),
      'gEdgeBottom' => ('نقرة تحت', Icons.account_balance_wallet, Offset.zero),
      'gShape' => ('رسم شكل', Icons.star_outline, Offset.zero),
      'gShake' => ('هزة خفيفة', Icons.vibration, Offset.zero),
      _ => ('مرر للأعلى', Icons.arrow_upward, const Offset(0, -1)),
    };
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
    final (name, arrow, dir) = previewInfo();
    final k = opts.v['gPreview'] as String? ?? 'gUp';
    final actionIndex =
        opts.n(k, 0).clamp(0, gestureActions.length - 1);
    final customName = opts.v['$k:appName'] as String? ?? '';
    final action = actionIndex == 17 && customName.isNotEmpty
        ? customName
        : gestureActions[actionIndex];
    final anim = opts.n('anim:$actionIndex', 0)
        .clamp(0, gestureAnimations.length - 1);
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
                  child: LiveFx(builder: (t) {
                    final move = Curves.easeInOut.transform(t);
                    (double, double, Offset, double) fx(int i) {
                      final wave = sin(t * pi * 2 + i * .7);
                      return switch (anim) {
                        1 => (1 + .5 * sin(t * pi), 0,
                            Offset((i % 4 - 1.5) * 26 * sin(t * pi),
                                (i ~/ 4 - 1.5) * 26 * sin(t * pi)), 1),
                        2 => (1, 0, Offset(0, wave * 16), 1),
                        3 => (.6 + .4 * move, 0, Offset.zero, move),
                        4 => (1, (1 - move) * .5,
                            Offset((1 - move) * 120, 0), move),
                        5 => (1, 0,
                            Offset(0, (1 - move) * (60 + i * 18)), move),
                        6 => (1, (1 - move) * 3.14, Offset.zero, move),
                        7 => (1, 0, Offset.zero, .25 + .75 * move),
                        8 => (1, 0, Offset(0, (1 - move) * 180), move),
                        9 => (1 + .18 * sin(t * pi * 2), 0, Offset.zero, 1),
                        _ => (1, 0, Offset.zero, 1),
                      };
                    }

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
                          const CircleAvatar(
                              radius: 9, backgroundColor: Colors.black),
                        ]),
                      ),
                      Expanded(
                        child: Stack(alignment: Alignment.center, children: [
                          GridView.builder(
                            padding: const EdgeInsets.fromLTRB(8, 28, 8, 0),
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4, mainAxisExtent: 92),
                            itemCount: 16,
                            itemBuilder: (_, i) {
                              final (icon, color, label) =
                                  sampleApps[i % sampleApps.length];
                              final (scale, angle, offset, opacity) = fx(i);
                              return Opacity(
                                opacity: opacity.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: offset,
                                  child: Transform.rotate(
                                    angle: angle,
                                    child: Transform.scale(
                                      scale: scale,
                                      child: Column(children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                              color: color.withAlpha(190),
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                          child: Icon(icon,
                                              size: 29, color: Colors.white),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(top: 5),
                                          child: Text(label,
                                              style: const TextStyle(fontSize: 11)),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          Transform.translate(
                            offset: dir * (move * 150 - 75),
                            child: Container(
                              width: 86,
                              height: 86,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white
                                    .withAlpha((90 + 90 * sin(t * pi)).round()),
                                border: Border.all(
                                    color: Colors.white, width: 2),
                              ),
                              child: Icon(arrow,
                                  size: 44, color: Colors.white),
                            ),
                          ),
                          Positioned(
                            bottom: 26,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(170),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Text(
                                  '$name ← $action\n${gestureAnimations[anim]}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ]),
                      ),
                      Container(
                          width: 120,
                          height: 5,
                          margin: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: Colors.white54,
                              borderRadius: BorderRadius.circular(3))),
                    ]);
                  }),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإيماءات والمدخلات')),
        body: ListenableBuilder(
          listenable: Listenable.merge([opts, launcher]),
          builder: (context, _) {
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            Widget g(IconData icon, Color color, String title, String k,
                    [String? hint]) =>
                gesture(context, icon, color, title, k, hint);
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
                      section('الأنميشن والتخصيص'),
                      animationBox(),
                      customBox(context),
                      section('زر الشاشة الرئيسية'),
                      toggle(Icons.home, const Color(0xFF22C55E),
                          'فقط على الشاشة الافتراضية',
                          'انقر زر الرئيسية مرة للصفحة الافتراضية، ومرة أخرى لتنفيذ الإجراء',
                          'gHomeOnly'),
                      g(Icons.home, const Color(0xFF22C55E),
                          'زر الشاشة الرئيسية', 'gHome'),
                      section('الإيماءات'),
                      g(Icons.arrow_upward, const Color(0xFF0EA5A4),
                          'مرر للأعلى', 'gUp'),
                      g(Icons.arrow_downward, const Color(0xFF3B82F6),
                          'مرر للأسفل', 'gDown'),
                      g(Icons.arrow_back, const Color(0xFF64748B),
                          'مرر يساراً', 'gLeft'),
                      g(Icons.arrow_forward, const Color(0xFF64748B),
                          'مرر يميناً', 'gRight'),
                      g(Icons.border_left, const Color(0xFF8B2CF5),
                          'التمرير من الحافة اليسرى', 'gEdgeLeft'),
                      g(Icons.border_right, const Color(0xFF8B2CF5),
                          'التمرير من الحافة اليمنى', 'gEdgeRight'),
                      g(Icons.touch_app, const Color(0xFFEC4899),
                          'نقرة مزدوجة', 'gDouble'),
                      g(Icons.swipe_up, const Color(0xFFEC4899),
                          'نقرة مزدوجة للسحب لأعلى', 'gDoubleUp'),
                      g(Icons.swipe_down, const Color(0xFFEC4899),
                          'نقرة مزدوجة للسحب لأسفل', 'gDoubleDown'),
                      g(Icons.fingerprint, const Color(0xFFF97316),
                          'مرر للأعلى بإصبعين', 'gTwoUp'),
                      g(Icons.fingerprint, const Color(0xFFF97316),
                          'مرر للأسفل بإصبعين', 'gTwoDown'),
                      g(Icons.pinch, const Color(0xFF0EA5A4),
                          'قرصة للداخل', 'gPinchIn'),
                      g(Icons.open_in_full, const Color(0xFF0EA5A4),
                          'قرصة للخارج', 'gPinchOut'),
                      g(Icons.rotate_right, const Color(0xFF64748B),
                          'تدوير بإصبعين', 'gRotate'),
                      g(Icons.autorenew, const Color(0xFF64748B),
                          'استدارة بإصبعين', 'gCircle'),
                      section('أفكارنا المجنونة'),
                      g(Icons.touch_app, const Color(0xFFFFC53D),
                          'نقرة ثلاثية', 'gTriple'),
                      g(Icons.north_east, const Color(0xFFFFC53D),
                          'سحب قطري', 'gDiagonal'),
                      g(Icons.north_west, const Color(0xFFFFC53D),
                          'سحب من الركن', 'gCorner'),
                      g(Icons.back_hand, const Color(0xFFEF4444),
                          'ضغط مطول على مكان فاضي', 'gLongEmpty'),
                      g(Icons.draw, const Color(0xFF8B2CF5),
                          'رسم حرف', 'gLetter',
                          'ارسم C أو W أو أي حرف واربطو بفعل'),
                      g(Icons.lock_outline, const Color(0xFF8B2CF5),
                          'سلسلة سرية', 'gSecret',
                          'فوق، فوق، نقرتين = فعل مخفي'),
                      g(Icons.swipe_up, const Color(0xFF22C55E),
                          'سحب أيقونة لفوق', 'gAppUp',
                          'نفس التطبيق، فعل تاني من أيقونتو'),
                      g(Icons.swipe_down, const Color(0xFF22C55E),
                          'سحب أيقونة لتحت', 'gAppDown',
                          'نفس التطبيق، فعل تالت من أيقونتو'),
                      g(Icons.hourglass_empty, const Color(0xFF38BDF8),
                          'سحب وانتظار', 'gSwipeHold',
                          'اسحب وقيف، تظهر أفعال وتكمل تختار'),
                      g(Icons.circle_outlined, const Color(0xFFEC4899),
                          'دائرة حول تطبيق', 'gCircleApp',
                          'ارسم دائرة حول أيقونة لتنفيذ فعل عليها'),
                      g(Icons.wb_sunny, const Color(0xFFFFC53D),
                          'إيماءة النهار', 'gDay',
                          'نفس السحب بالنهار يعمل ده'),
                      g(Icons.nightlight_round, const Color(0xFF64748B),
                          'إيماءة الليل', 'gNight',
                          'ونفس السحب بالليل يعمل ده'),
                      g(Icons.swap_vert, const Color(0xFFF97316),
                          'إصبعين عكس بعض', 'gOpposite',
                          'إصبع لفوق وإصبع لتحت'),
                      g(Icons.layers, const Color(0xFFEF4444),
                          'ضغطة طويلة متدرجة', 'gLongLevels',
                          'كل ما طولت الضغطة تفتح طبقة أعمق'),
                      g(Icons.flip, const Color(0xFF0EA5A4),
                          'إيماءة مرآة', 'gMirror',
                          'حسب جهة بداية السحب يتغير الفعل'),
                      g(Icons.flashlight_on, const Color(0xFFFFC53D),
                          'نقرة جنب الكاميرا', 'gEdgeTop',
                          'نقرتين فوق جنب الكاميرا'),
                      g(Icons.account_balance_wallet, const Color(0xFF22C55E),
                          'نقرة تحت', 'gEdgeBottom',
                          'نقرتين في أسفل الشاشة'),
                      g(Icons.star_outline, const Color(0xFFEC4899),
                          'رسم شكل', 'gShape',
                          'نجمة أو قلب أو مثلث، كل شكل بفعل'),
                      g(Icons.vibration, const Color(0xFF8B2CF5),
                          'هزة خفيفة', 'gShake',
                          'هز التلفون هزة خفيفة في الشاشة'),
                      section('الحساسية وردود الفعل'),
                      slide(Icons.straighten, const Color(0xFF38BDF8),
                          'مسافة السحب', 'قدر السحب قبل تنفيذ الإيماءة',
                          'gDistance', 120, 50, 260, (x) => '${x.round()}'),
                      toggle(Icons.vibration, const Color(0xFF8B2CF5),
                          'ردود الفعل بالاهتزاز',
                          'اهتزاز خفيف عند تنفيذ الإيماءة', 'gVibrate'),
                      toggle(Icons.visibility, const Color(0xFF22C55E),
                          'إظهار أثر الإصبع', 'خط مضيء يمشي ورا صباعك',
                          'gTrail'),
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
