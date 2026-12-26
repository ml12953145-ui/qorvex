import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';

class Onboarding extends StatelessWidget {
  const Onboarding({super.key, required this.store});
  final Store store;

  Widget item(IconData i, String t, String s) => Card(
      child: ListTile(leading: Icon(i), title: Text(t), subtitle: Text(s)));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            const SizedBox(height: 24),
            const Text('مرحباً بك في QORVEX',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            item(Icons.apps, 'تطبيقاتك',
                'يقرأ المشغل قائمة تطبيقاتك ليعرضها ويفتحها. القائمة تبقى في هاتفك.'),
            item(Icons.photo, 'الصور',
                'لا نطلب الوصول لكل صورك، تختار أنت الصورة التي تريدها.'),
            item(Icons.wifi, 'الإنترنت',
                'للطقس والأخبار فقط. موقعك لا يُطلب، تكتب اسم مدينتك.'),
            const SizedBox(height: 20),
            FilledButton.icon(
                onPressed: () => const MethodChannel('qorvex/apps')
                    .invokeMethod('homeSettings'),
                icon: const Icon(Icons.home),
                label: const Text('اجعل QORVEX المشغل الافتراضي')),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: store.finishOnboarding,
                child: const Text('ابدأ')),
          ]),
        ),
      );
}
