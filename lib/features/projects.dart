import 'package:flutter/material.dart';
import '../data/store.dart';

Future<String?> askName(BuildContext context, [String initial = '']) {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (c) {
      void done() {
        if (value.trim().isNotEmpty) Navigator.pop(c, value.trim());
      }

      return AlertDialog(
        title: const Text('اسم التصميم'),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          onChanged: (v) => value = v,
          onFieldSubmitted: (_) => done(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(onPressed: done, child: const Text('حفظ')),
        ],
      );
    },
  );
}

class Projects extends StatelessWidget {
  const Projects({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    if (store.projects.isEmpty) {
      return const Center(child: Text('اضغط «إنشاء» لبدء أول تصميم'));
    }
    return ListView(children: [
      for (final p in store.projects)
        ListTile(
          title: Text(p.name),
          subtitle: Text(MaterialLocalizations.of(context)
              .formatMediumDate(p.updatedAt)),
          onTap: () async {
            final n = await askName(context, p.name);
            if (n != null) await store.rename(p, n);
          },
          trailing: IconButton(
            tooltip: 'حذف',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text('حذف «${p.name}»؟'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('إلغاء')),
                    TextButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('حذف')),
                  ],
                ),
              );
              if (yes == true) await store.remove(p);
            },
          ),
        ),
    ]);
  }
}
