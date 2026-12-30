import 'package:flutter/material.dart';
import '../data/store.dart';
import 'config.dart';
import 'wallpaper.dart';

// name, shape, columns, accent, frame width, glow, backdrop, frame colour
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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الثيمات')),
        body: GridView.count(
          crossAxisCount: 3,
          padding: const EdgeInsets.all(12),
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
                      border: Border.all(color: Colors.white30)),
                  child: Center(
                      child: Text(themes[i].$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12))),
                ),
              ),
          ],
        ),
      );
}
