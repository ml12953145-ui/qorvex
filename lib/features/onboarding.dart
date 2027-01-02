import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/app.dart';
import '../data/store.dart';
import 'brand.dart';
import '../launcher/art.dart';
import '../launcher/config.dart';
import '../launcher/home_options.dart';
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
  bool triedSwipe = false;
  bool located = false;
  List<Map> apps = [];

  static const titles = ['أهلاً بيك', 'شكل هاتفك', 'طريقة الاستخدام', 'آخر خطوة'];
  static const hints = [
    'ده هاتفك الجديد، حنبنيهو مع بعض في دقيقة',
    'اختار، وشوف النتيجة طوالي في الهاتف الفوق',
    'جرّب السحب بإصبعك على الهاتف ذاتو',
    'صلاحيتين بس، وكل واحدة ممكن تأجلها',
  ];

  @override
  void initState() {
    super.initState();
    launcher.load();
    opts.load();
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
      if (mounted) setState(() => located = true);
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

  Widget choice(String label, bool on, VoidCallback set) => ChoiceChip(
      label: Text(label), selected: on, onSelected: (_) => launcher.change(set));

  Widget toggle(IconData icon, String title, String subtitle, bool value,
          void Function(bool) set) =>
      SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: set,
      );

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
    return GestureDetector(
      onVerticalDragEnd: (d) {
        if (step != 2 || !opts.swipeDrawer) return;
        final v = d.primaryVelocity ?? 0;
        final dir = opts.swipeDir;
        if ((v < -200 && dir != 1) || (v > 200 && dir != 0)) {
          setState(() => triedSwipe = true);
        }
      },
      child: SizedBox(
        height: 300,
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
            if (step == 2 && opts.swipeDrawer && !triedSwipe)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.keyboard_arrow_up, color: Colors.white70),
              ),
            if (step == 2 && triedSwipe)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.check_circle, color: Colors.greenAccent, size: 18),
                  SizedBox(width: 4),
                  Text('كده بالضبط', style: TextStyle(fontSize: 12)),
                ]),
              ),
            Container(
              height: 34,
              margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                  color: Colors.black.withAlpha(150),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24)),
              child: const Row(children: [
                Text('G',
                    style: TextStyle(
                        color: Color(0xFF4285F4), fontWeight: FontWeight.bold)),
                SizedBox(width: 8),
                Expanded(
                    child: Text('البحث هنا...',
                        style: TextStyle(color: Colors.white70, fontSize: 12))),
                Icon(Icons.mic, color: Colors.white, size: 16),
              ]),
            ),
          ]),
        ),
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
        const ArtPicker(),
      ];

  Widget permission(IconData icon, String title, String why, bool done,
          String action, VoidCallback onTap) =>
      Card(
        child: ListTile(
          leading: Icon(done ? Icons.check_circle : icon,
              color: done ? Colors.greenAccent : null),
          title: Text(title),
          subtitle: Text(why),
          trailing: done
              ? const Text('تم')
              : FilledButton(onPressed: onTap, child: Text(action)),
        ),
      );

  List<Widget> content() => switch (step) {
        0 => [
            const Brand(),
            const SizedBox(height: 24),
            permission(Icons.home, 'المشغل الافتراضي',
                'عشان زر الهوم يجيبك هنا ما للانشر القديم', false, 'تعيين',
                () => native.invokeMethod('homeSettings')),
          ],
        1 => [
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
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
            const SizedBox(height: 8),
            const Text('حجم الأيقونات'),
            Slider(
                min: 36,
                max: 56,
                value: launcher.size,
                onChanged: (v) => launcher.change(() => launcher.size = v)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 3; i <= 6; i++)
                choice('$i أعمدة', launcher.columns == i, () => launcher.columns = i),
              for (final (l, v) in const [('أصلي', 0), ('دائري', 1), ('مربع', 3), ('انسيابي', 5)])
                choice(l, launcher.shape == v, () => launcher.shape = v),
            ]),
            const Divider(),
            const Text('الخط'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final (i, f) in fonts.indexed)
                choice(f.$1, launcher.font == i, () => launcher.font = i),
            ]),
            ...wallpapers(),
          ],
        2 => [
            SwitchListTile(
              secondary: const Icon(Icons.swipe_up),
              title: const Text('السحب لإظهار التطبيقات'),
              subtitle: const Text('مافي زر درج، اسحب بس'),
              value: opts.swipeDrawer,
              onChanged: (v) => opts.set('swipeDrawer', v),
            ),
            if (opts.swipeDrawer)
              Wrap(spacing: 8, children: [
                for (final (i, l) in swipeDirs.indexed)
                  ChoiceChip(
                      label: Text(l),
                      selected: opts.swipeDir == i,
                      onSelected: (_) => opts.set('swipeDir', i)),
              ]),
            const Divider(),
            toggle(Icons.keyboard, 'إظهار لوحة المفاتيح',
                'تفتح طوالي لما تفتح التطبيقات', launcher.keyboard,
                (v) => launcher.change(() => launcher.keyboard = v)),
            toggle(Icons.trending_up, 'أكثر التطبيقات استخداماً',
                'تظهر فوق في قائمة التطبيقات', launcher.topUsed,
                (v) => launcher.change(() => launcher.topUsed = v)),
            toggle(Icons.folder, 'المجلدات الذكية',
                'نرتب تطبيقاتك في مجلدات برانا', smartFolders,
                (v) => setState(() => smartFolders = v)),
            const Divider(),
            const Text('اتجاه قائمة التطبيقات'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              choice('عمودي', !launcher.horizontal, () => launcher.horizontal = false),
              choice('أفقي', launcher.horizontal, () => launcher.horizontal = true),
            ]),
          ],
        _ => [
            permission(Icons.location_on, 'الموقع للطقس',
                'عشان نعرض طقس مدينتك في الشاشة الرئيسية، ممكن تأجلها',
                located, 'سماح', location),
            permission(Icons.home, 'المشغل الافتراضي',
                'لو ما عينتو في الأول، عينو هسي', false, 'تعيين',
                () => native.invokeMethod('homeSettings')),
            const SizedBox(height: 16),
            const Center(
              child: Column(children: [
                Icon(Icons.auto_awesome, size: 60),
                SizedBox(height: 8),
                Text('هاتفك جاهز، وده شكلو الفوق ده ذاتو'),
              ]),
            ),
          ],
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([launcher, opts]),
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Row(children: [
                  for (var i = 0; i < titles.length; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                            color: i <= step ? Colors.white : Colors.white24,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                ]),
                const SizedBox(height: 14),
                Text(titles[step],
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                Text(hints[step], style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                if (step > 0) preview(),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(key: ValueKey(step), children: content()),
                ),
                Row(children: [
                  if (step > 0)
                    TextButton(
                        onPressed: () => setState(() => step--),
                        child: const Text('السابق')),
                  if (step == 0)
                    TextButton(onPressed: restore, child: const Text('استعادة نسخة')),
                  const Spacer(),
                  if (step == 0)
                    TextButton(
                        onPressed: widget.store.finishOnboarding,
                        child: const Text('تخطي')),
                  FilledButton(
                      onPressed: step == titles.length - 1
                          ? finish
                          : () => setState(() => step++),
                      child: Text(
                          step == titles.length - 1 ? 'الشاشة الرئيسية' : 'التالي')),
                ]),
              ]),
            ),
          ),
        ),
      );
}
