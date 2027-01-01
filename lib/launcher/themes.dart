import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import 'config.dart';
import 'look_studio.dart';
import 'preview.dart';
import 'wallpaper.dart';

const themes = [
  ('ليل بنفسجي', 2, 4, 0, 0.0, 0.0, 0, 3),
  ('محيط', 1, 4, 1, 0.0, 0.0, 0, 4),
  ('ذهبي فاخر', 6, 4, 2, 2.0, 8.0, 2, 5),
  ('وردي', 5, 4, 0, 0.0, 0.0, 0, 3),
  ('زمردي', 4, 4, 1, 0.0, 0.0, 0, 4),
  ('غروب', 2, 5, 2, 0.0, 0.0, 0, 5),
  ('نيون', 6, 4, 1, 2.0, 14.0, 2, 4),
  ('زجاج', 6, 4, 1, 1.0, 0.0, 6, 1),
  ('بسيط', 3, 5, 0, 0.0, 0.0, 0, 1),
  ('فضاء', 1, 5, 0, 1.5, 10.0, 2, 3),
];

class Themes extends StatelessWidget {
  const Themes({super.key, required this.store});
  final Store store;

  Future<void> apply(BuildContext context, int i) async {
    final (name, shape, columns, accent, border, glow, backdrop, frame) =
        themes[i];
    await launcher.change(() {
      launcher.wallpaper = i + 1;
      launcher.shape = shape;
      launcher.columns = columns;
      launcher.border = border;
      launcher.glow = glow;
      launcher.backdrop = backdrop;
      launcher.borderColor = frame;
      launcher.radius = 0.3;
      launcher.inset = shape == 6 ? 0.1 : 0;
      launcher.dim = 0.1;
    });
    await store.setAccent(accent);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تم تطبيق ثيم $name')));
    }
  }

  int get byTime => switch (DateTime.now().hour) {
        >= 5 && < 11 => 1,
        >= 11 && < 17 => 8,
        >= 17 && < 20 => 5,
        _ => 0,
      };

  Widget card(IconData icon, Color color, String title, String subtitle,
          {VoidCallback? onTap, Widget? child}) =>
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
          child: InkWell(
            onTap: onTap,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 48,
                  height: 48,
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
                      ]),
                ),
              ]),
              if (child != null) ...[const SizedBox(height: 14), child],
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SectionPage(
        title: 'السمات',
        children: [
          card(Icons.auto_awesome, const Color(0xFF8B2CF5), 'استوديو الشكل',
              'أيقونات آيفون 18 وأندرويد 18 و3D وبارزة، وخلفيات جديدة',
              onTap: () => showLookStudio(context)),
          card(Icons.schedule, const Color(0xFF8B2CF5), 'ثيم حسب وقتك',
              'يختار الثيم المناسب لساعتك: ${themes[byTime].$1}',
              onTap: () => apply(context, byTime)),
          card(
            Icons.style,
            const Color(0xFFEC4899),
            'السمات الجاهزة',
            'اضغط أي سمة وتتطبق طوالي في القالب فوق',
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
              children: [
                for (var i = 0; i < themes.length; i++)
                  InkWell(
                    onTap: () => apply(context, i),
                    child: Ink(
                      decoration: BoxDecoration(
                          gradient: gradientOf(gradients[i]),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: launcher.wallpaper == i + 1
                                  ? Colors.white
                                  : Colors.white30,
                              width: launcher.wallpaper == i + 1 ? 2 : 1)),
                      child: Center(
                          child: Text(themes[i].$1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12))),
                    ),
                  ),
              ],
            ),
          ),
          card(Icons.photo, const Color(0xFF22C55E), 'خلفية من الهاتف',
              'اختر صورة من صورك كخلفية', onTap: () async {
            try {
              final path = await const MethodChannel('qorvex/apps')
                  .invokeMethod<String>('pickImage');
              if (path != null) {
                await launcher.change(() {
                  launcher.wallPath = path;
                  launcher.wallpaper = -1;
                });
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تعذر فتح الصورة')));
              }
            }
          }),
          card(
            Icons.brightness_6,
            const Color(0xFF64748B),
            'تعتيم الخلفية',
            'تعتيم الخلفية خلف الأيقونات',
            child: Slider(
              value: launcher.dim,
              min: 0,
              max: 0.8,
              onChanged: (v) => launcher.change(() => launcher.dim = v),
            ),
          ),
          if (launcher.wallpaper == -1)
            card(
              Icons.blur_on,
              const Color(0xFF38BDF8),
              'ضبابية الخلفية',
              'ضبابية صورة الخلفية',
              child: Slider(
                value: launcher.blur,
                min: 0,
                max: 15,
                onChanged: (v) => launcher.change(() => launcher.blur = v),
              ),
            ),
        ],
      );
}
