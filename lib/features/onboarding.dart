import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import '../launcher/config.dart';
import '../launcher/wallpaper.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.store});
  final Store store;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  static const native = MethodChannel('qorvex/apps');
  static const count = 6;
  int step = 0;

  @override
  void initState() {
    super.initState();
    launcher.load();
  }

  Widget action(IconData icon, String label, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: FilledButton.tonalIcon(
          onPressed: onTap, icon: Icon(icon), label: Text(label)));

  Widget chip(String label, bool on, VoidCallback set) => ChoiceChip(
      label: Text(label),
      selected: on,
      onSelected: (_) => launcher.change(set));

  Future<void> photo() async {
    final path = await native.invokeMethod<String>('pickImage');
    if (path == null) return;
    await launcher.change(() {
      launcher.wallPath = path;
      launcher.wallpaper = -1;
    });
  }

  (IconData, String, String, List<Widget>) get page => switch (step) {
        0 => (
            Icons.rocket_launch,
            'مرحباً بك في QORVEX',
            'مشغل تطبيقات، واستديو لتصميم هاتفك',
            const [
              ListTile(leading: Icon(Icons.apps), title: Text('مشغل تطبيقات متطور')),
              ListTile(leading: Icon(Icons.palette), title: Text('تصميم شاشة احترافي')),
              ListTile(leading: Icon(Icons.star), title: Text('أدوات مميزة')),
            ]
          ),
        1 => (
            Icons.home,
            'اجعله مشغلك الافتراضي',
            'ليفتح QORVEX عند الضغط على زر الشاشة الرئيسية',
            [action(Icons.home, 'اختيار المشغل', () => native.invokeMethod('homeSettings'))]
          ),
        2 => (
            Icons.notifications_active,
            'إذن الإشعارات',
            'لعرض اسم الأغنية وصورتها ونقاط التنبيه. إذا ظهر الخيار رمادياً: معلومات التطبيق ← ⋮ ← السماح بالإعدادات المقيدة.',
            [
              action(Icons.check_circle, 'منح الإذن', () => native.invokeMethod('mediaSettings')),
              action(Icons.info, 'معلومات التطبيق', () => native.invokeMethod('appInfo', 'com.qorvex.qorvex')),
            ]
          ),
        3 => (
            Icons.wallpaper,
            'اختر الخلفية',
            'صورة من هاتفك أو تدرج جاهز',
            [
              action(Icons.photo, 'اختيار صورة', photo),
              const SizedBox(height: 16),
              Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                for (var i = 1; i <= gradients.length; i++)
                  GestureDetector(
                    onTap: () => launcher.change(() => launcher.wallpaper = i),
                    child: Container(
                      width: 46,
                      height: 74,
                      decoration: BoxDecoration(
                          gradient: gradientOf(gradients[i - 1]),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              width: 2,
                              color: launcher.wallpaper == i ? Colors.white : Colors.white24)),
                    ),
                  ),
              ]),
            ]
          ),
        4 => (
            Icons.grid_view,
            'شكل التطبيقات',
            'عدد الأعمدة وشكل الأيقونات',
            [
              Wrap(spacing: 8, children: [
                for (var i = 3; i <= 6; i++)
                  chip('$i', launcher.columns == i, () => launcher.columns = i),
              ]),
              const SizedBox(height: 16),
              Wrap(spacing: 8, children: [
                for (final (label, v) in const [('الأصلي', 0), ('دائري', 1), ('مستدير', 2)])
                  chip(label, launcher.shape == v, () => launcher.shape = v),
              ]),
            ]
          ),
        _ => (
            Icons.check_circle,
            'كل شيء جاهز',
            'يمكنك تغيير أي إعداد لاحقاً',
            const <Widget>[]
          ),
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListenableBuilder(
          listenable: launcher,
          builder: (_, __) {
            final (icon, title, text, children) = page;
            return Wallpaper(
              fallback: const [Color(0xFF23232B), Color(0xFF050507)],
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    Expanded(
                      child: ListView(children: [
                        const SizedBox(height: 40),
                        Icon(icon, size: 90),
                        const SizedBox(height: 20),
                        Text(title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(text, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        ...children,
                      ]),
                    ),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < count; i++)
                        Padding(
                            padding: const EdgeInsets.all(4),
                            child: CircleAvatar(
                                radius: 4,
                                backgroundColor: i == step ? Colors.white : Colors.white30)),
                    ]),
                    Row(children: [
                      if (step > 0)
                        TextButton(
                            onPressed: () => setState(() => step--),
                            child: const Text('السابق')),
                      const Spacer(),
                      FilledButton(
                          onPressed: step == count - 1
                              ? widget.store.finishOnboarding
                              : () => setState(() => step++),
                          child: Text(step == 0
                              ? 'لنبدأ الآن'
                              : step == count - 1
                                  ? 'ابدأ الاستخدام'
                                  : 'التالي')),
                    ]),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}
