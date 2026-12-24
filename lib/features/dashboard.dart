import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'projects.dart';

const sections = [
  ('استوديو الشاشات', Icons.phone_android),
  ('مكتبة العناصر', Icons.widgets),
  ('الأيقونات', Icons.apps),
  ('المجلدات', Icons.folder_special),
  ('الأخبار', Icons.newspaper),
  ('الموسيقى', Icons.music_note),
  ('الطقس', Icons.wb_sunny),
  ('الفيديو', Icons.movie),
  ('الخلفيات', Icons.wallpaper),
  ('الأنيميشن', Icons.auto_fix_high),
  ('شاشة القفل', Icons.lock),
  ('الصفحات', Icons.layers),
  ('المتجر', Icons.shopping_bag),
  ('أدوات إضافية', Icons.build),
];

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.store, required this.openProjects});
  final Store store;
  final VoidCallback openProjects;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final last = store.projects.firstOrNull;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('صمم هاتفك بالطريقة التي تحبها',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () async {
            final n = await askName(context);
            if (n != null) await store.create(n);
          },
          child: Ink(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [violet, blue]),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: violet.withAlpha(120), blurRadius: 24)],
            ),
            child: const Row(children: [
              Icon(Icons.palette, size: 34),
              SizedBox(width: 14),
              Text('إنشاء تصميم جديد',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: glass(accent),
          child: Material(
            type: MaterialType.transparency,
            child: ListTile(
              title: Text(last?.name ?? 'لا توجد تصميمات بعد'),
              subtitle: Text(last == null
                  ? 'أنشئ أول تصميم من الزر أعلاه'
                  : 'تصميمك الأخير'),
              trailing: last == null
                  ? null
                  : TextButton(
                      onPressed: openProjects, child: const Text('عرض')),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('أقسام التطبيق (قريباً)', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width < 340 ? 3 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.82,
          children: [
            for (final (label, icon) in sections)
              Opacity(
                opacity: 0.45,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: glass(accent),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: gold, size: 28),
                      const SizedBox(height: 6),
                      Text(label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
