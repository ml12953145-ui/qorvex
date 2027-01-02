import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../data/store.dart';

class Settings extends StatelessWidget {
  const Settings({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListenableBuilder(
          listenable: store,
          builder: (_, __) => ListView(children: [
            const ListTile(title: Text('لون التطبيق')),
            for (final (i, name) in ['بنفسجي', 'أزرق', 'ذهبي'].indexed)
              ListTile(
                leading: CircleAvatar(backgroundColor: accents[i]),
                title: Text(name),
                trailing: store.accent == i ? const Icon(Icons.check) : null,
                onTap: () => store.setAccent(i),
              ),
            const AboutListTile(
              applicationName: appName,
              applicationVersion: '0.1.0',
              child: Text('حول التطبيق'),
            ),
          ]),
        ),
      );
}
