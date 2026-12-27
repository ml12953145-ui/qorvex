import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/store.dart';
import '../launcher/config.dart';

const native = MethodChannel('qorvex/apps');

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.store});
  final Store store;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with WidgetsBindingObserver {
  int step = 0;
  bool busy = false;
  bool weather = false, music = false, wall = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from Android settings: see whether access was granted.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state != AppLifecycleState.resumed) return;
    try {
      final m = await native.invokeMapMethod('nowPlaying');
      if (mounted) setState(() => music = m?['access'] == true);
    } catch (_) {}
  }

  Widget piece(bool on, double height, IconData icon, String label) =>
      AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        height: height,
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
            color: on ? Colors.white24 : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? Colors.white54 : Colors.white12)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 18, color: on ? Colors.white : Colors.white24),
          if (on) Text('  $label', style: const TextStyle(fontSize: 12)),
        ]),
      );

  Widget phone() => AspectRatio(
        aspectRatio: 9 / 18,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white38, width: 3),
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: wall
                    ? const [Color(0xFF3B1E78), Color(0xFF07122E)]
                    : const [Color(0xFF15151A), Color(0xFF08080A)]),
          ),
          child: FittedBox(
            child: SizedBox(
              width: 170,
              child: Column(children: [
                piece(weather, 44, Icons.wb_sunny, 'طقس مدينتك'),
                piece(music, 52, Icons.music_note, 'أغنيتك'),
                const SizedBox(height: 40),
                Wrap(spacing: 12, runSpacing: 12, children: [
                  for (var i = 0; i < 8; i++)
                    AnimatedContainer(
                      duration: Duration(milliseconds: 200 + i * 90),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                          color: step > 0
                              ? Colors.primaries[i * 2].withAlpha(200)
                              : Colors.white10,
                          borderRadius: BorderRadius.circular(9)),
                    ),
                ]),
                const SizedBox(height: 30),
                piece(step == pages.length - 1, 40, Icons.apps, 'جاهز'),
              ]),
            ),
          ),
        ),
      );

  static const pages = [
    (Icons.rocket_launch, 'مرحباً بك في\nQORVEX Launcher', '', 'بدء الاستخدام'),
    (Icons.location_on, 'الطقس في مكانك', 'نطلب موقعك التقريبي لعرض طقس مدينتك.', 'متابعة'),
    (Icons.notifications_active, 'الأغنية والتنبيهات', 'فعّل QORVEX في شاشة الوصول للإشعارات ثم ارجع. إذا كان رمادياً: معلومات التطبيق ← ⋮ ← السماح بالإعدادات المقيدة.', 'متابعة'),
    (Icons.wallpaper, 'خلفيتك', 'اختر صورة من هاتفك. لا نحتاج الوصول لكل صورك.', 'اختيار صورة'),
    (Icons.diamond, 'أصبح كل شيء جاهزاً الآن', 'يمكنك تغيير كل شيء من إعدادات المشغل.', 'هيا بنا'),
  ];

  void next() => setState(() => step++);

  Future<void> act() async {
    if (busy) return;
    busy = true;
    try {
      if (step == 1) {
        final m = await native.invokeMapMethod('location');
        if (m != null) {
          weather = true;
          final p = await SharedPreferences.getInstance();
          await p.setDouble('lat', (m['lat'] as num).toDouble());
          await p.setDouble('lon', (m['lon'] as num).toDouble());
          await p.setString('city', m['city'] as String);
        }
      } else if (step == 2) {
        await native.invokeMethod('mediaSettings');
      } else if (step == 3) {
        final path = await native.invokeMethod<String>('pickImage');
        if (path != null) {
          await launcher.load();
          await launcher.change(() {
            launcher.wallPath = path;
            launcher.wallpaper = -1;
          });
          wall = true;
        }
      }
    } catch (_) {}
    busy = false;
    if (!mounted) return;
    if (step == pages.length - 1) {
      await widget.store.finishOnboarding();
    } else {
      next();
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, title, text, button) = pages[step];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Expanded(child: Center(child: phone())),
            const SizedBox(height: 16),
            Icon(icon, size: 30),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < pages.length; i++)
                Padding(
                    padding: const EdgeInsets.all(5),
                    child: CircleAvatar(
                        radius: 5,
                        backgroundColor: i == step ? Colors.blueAccent : Colors.white24)),
            ]),
            const SizedBox(height: 16),
            SizedBox(
                width: 220,
                height: 52,
                child: FilledButton(onPressed: act, child: Text(button))),
            if (step > 0 && step < pages.length - 1)
              TextButton(onPressed: next, child: const Text('تخطي'))
            else
              const SizedBox(height: 48),
          ]),
        ),
      ),
    );
  }
}
