import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/app.dart';
import '../data/store.dart';
import '../launcher/config.dart';
import '../launcher/phone.dart';
import '../launcher/wallpaper.dart';

const native = MethodChannel('qorvex/apps');

// name, wallpaper, icon shape, backdrop
const looks = [
  ('زجاجي', 2, 6, 6), ('مربعات', 9, 3, 0), ('دوائر', 1, 1, 0),
  ('أسود', 10, 2, 0), ('فاتح', 11, 6, 1), ('زهري', 4, 5, 0),
];

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.store});
  final Store store;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int step = 0;
  bool smartFolders = false;
  List<Map> apps = [];

  @override
  void initState() {
    super.initState();
    launcher.load();
    native.invokeListMethod<Map>('list').then((l) {
      if (mounted) setState(() => apps = l ?? []);
    }).catchError((_) {});
  }

  Future<void> location() async {
    try {
      final m = await native.invokeMapMethod('location');
      if (m == null) return;
      final p = await SharedPreferences.getInstance();
      await p.setDouble('lat', (m['lat'] as num).toDouble());
      await p.setDouble('lon', (m['lon'] as num).toDouble());
      await p.setString('city', m['city'] as String);
    } catch (_) {}
  }

  Future<void> restore() async {
    final data = await Clipboard.getData('text/plain');
    if (await launcher.restore(data?.text ?? '')) {
      await widget.store.finishOnboarding();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('انسخ نص النسخة الاحتياطية أولاً')));
    }
  }

  Future<void> finish() async {
    if (smartFolders) {
      launcher.apps = apps;
      await launcher.organize();
    }
    await widget.store.finishOnboarding();
  }

  Widget toggle(String title, bool value, void Function(bool)? set) => SwitchListTile(
      title: Text(title),
      subtitle: set == null ? const Text('قريباً') : null,
      value: value,
      onChanged: set);

  Widget choice(String label, bool on, VoidCallback set) => ChoiceChip(
      label: Text(label), selected: on, onSelected: (_) => launcher.change(set));

  Widget box(List<Widget> children) => Card(
      child: Padding(padding: const EdgeInsets.all(8), child: Column(children: children)));

  Widget preview() {
    final round = launcher.shape == 1 ? 20.0 : (launcher.shape == 3 ? 3.0 : 11.0);
    Widget icon(Map a, double size) => Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(launcher.shape == 6 ? 4 : 0),
          decoration: BoxDecoration(
              color: launcher.shape == 6
                  ? (launcher.backdrop == 1 ? Colors.white : Colors.white30)
                  : null,
              borderRadius: BorderRadius.circular(round)),
          child: ClipRRect(
              borderRadius: BorderRadius.circular(round),
              child: Image.memory(a['icon'] as Uint8List, gaplessPlayback: true)),
        );
    return SizedBox(
      height: 340,
      child: PhoneFrame(
        child: Column(children: [
          Expanded(
            child: GridView.count(
              crossAxisCount: launcher.columns,
              padding: const EdgeInsets.all(14),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final a in apps.take(launcher.columns * 4))
                  Center(child: icon(a, launcher.size * .65)),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: Colors.white12, borderRadius: BorderRadius.circular(18)),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final a in apps.skip(launcher.columns * 4).take(4))
                    icon(a, 34),
                ]),
          ),
        ]),
      ),
    );
  }

  Future<void> photo() async {
    try {
      final path = await native.invokeMethod<String>('pickImage');
      if (path == null) return;
      await launcher.change(() {
        launcher.wallPath = path;
        launcher.wallpaper = -1;
      });
    } catch (_) {}
  }

  List<Widget> wallpapers() => [
        const Divider(),
        const Text('الخلفية'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          ActionChip(
              avatar: const Icon(Icons.photo), label: const Text('من صورك'), onPressed: photo),
          for (var i = 1; i <= gradients.length; i++)
            GestureDetector(
              onTap: () => launcher.change(() => launcher.wallpaper = i),
              child: Container(
                width: 34,
                height: 48,
                decoration: BoxDecoration(
                    gradient: gradientOf(gradients[i - 1]),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        width: 2,
                        color: launcher.wallpaper == i ? Colors.white : Colors.white24)),
              ),
            ),
        ]),
      ];

  List<Widget> content() => switch (step) {
        0 => const [
            SizedBox(height: 60),
            Icon(Icons.rocket_launch, size: 110),
          ],
        1 => [
            box([
              ListTile(
                  leading: const Icon(Icons.home),
                  title: const Text('المشغل الافتراضي'),
                  trailing: FilledButton(
                      onPressed: () => native.invokeMethod('homeSettings'),
                      child: const Text('تعيين'))),
              ListTile(
                  leading: const Icon(Icons.location_on),
                  title: const Text('الموقع للطقس'),
                  trailing: FilledButton(onPressed: location, child: const Text('سماح'))),
            ])
          ],
        2 => [
            box([
              toggle('إظهار لوحة المفاتيح', launcher.keyboard,
                  (v) => launcher.change(() => launcher.keyboard = v)),
              toggle('أكثر التطبيقات استخداماً', launcher.topUsed,
                  (v) => launcher.change(() => launcher.topUsed = v)),
              toggle('الاختصارات المستخدمة', false, null),
              toggle('المجلدات الذكية', smartFolders,
                  (v) => setState(() => smartFolders = v)),
            ])
          ],
        3 => [
            preview(),
            const SizedBox(height: 12),
            Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
              for (final (name, wall, shape, back) in looks)
                choice(name, launcher.wallpaper == wall, () {
                  launcher.wallpaper = wall;
                  launcher.shape = shape;
                  launcher.backdrop = back;
                  launcher.inset = shape == 6 ? .1 : 0;
                  launcher.radius = .3;
                  launcher.border = 0;
                  launcher.glow = 0;
                  launcher.dim = .1;
                }),
            ]),
            ...wallpapers(),
          ],
        4 => [
            preview(),
            const Text('حجم الأيقونات'),
            Slider(
                min: 36,
                max: 56,
                value: launcher.size,
                onChanged: (v) => launcher.change(() => launcher.size = v)),
            Wrap(spacing: 8, children: [
              for (var i = 3; i <= 6; i++)
                choice('$i أعمدة', launcher.columns == i, () => launcher.columns = i),
              for (final (l, v) in const [('أصلي', 0), ('دائري', 1), ('مربع', 3), ('انسيابي', 5)])
                choice(l, launcher.shape == v, () => launcher.shape = v),
            ]),
            const Divider(),
            const Text('الخط'),
            Wrap(spacing: 8, children: [
              for (final (i, f) in fonts.indexed)
                choice(f.$1, launcher.font == i, () => launcher.font = i),
            ]),
            const Divider(),
            const Text('درج التطبيقات'),
            Wrap(spacing: 8, children: [
              choice('عمودي', !launcher.horizontal, () => launcher.horizontal = false),
              choice('أفقي', launcher.horizontal, () => launcher.horizontal = true),
            ]),
          ],
        _ => const [
            SizedBox(height: 60),
            Icon(Icons.auto_awesome, size: 110),
          ],
      };

  static const titles = [
    'مرحباً بك في QORVEX', 'الصلاحيات', 'قائمة التطبيقات',
    'اختر السمة', 'شكل هاتفك', 'كل شيء جاهز',
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: launcher,
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                LinearProgressIndicator(value: (step + 1) / titles.length),
                const SizedBox(height: 14),
                Text(titles[step],
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                Expanded(child: ListView(key: ValueKey(step), children: content())),
                Row(children: [
                  if (step > 0)
                    TextButton(
                        onPressed: () => setState(() => step--), child: const Text('السابق')),
                  if (step == 0)
                    TextButton(onPressed: restore, child: const Text('استعادة نسخة')),
                  const Spacer(),
                  if (step == 0)
                    TextButton(
                        onPressed: widget.store.finishOnboarding, child: const Text('تخطي')),
                  FilledButton(
                      onPressed: step == titles.length - 1
                          ? finish
                          : () => setState(() => step++),
                      child: Text(step == titles.length - 1 ? 'الشاشة الرئيسية' : 'التالي')),
                ]),
              ]),
            ),
          ),
        ),
      );
}
