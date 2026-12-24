import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'dashboard.dart';
import 'projects.dart';
import 'settings.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.store});
  final Store store;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final pages = [
      Dashboard(store: s, openProjects: () => setState(() => tab = 1)),
      Projects(store: s),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(appName,
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => Settings(store: s))),
          ),
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab == 0 ? 0 : 1,
        onDestinationSelected: (i) {
          if (i == 2) {
            askName(context).then((n) {
              if (n != null) s.create(n);
            });
          } else {
            setState(() => tab = i);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.folder), label: 'تصميماتي'),
          NavigationDestination(icon: Icon(Icons.add_circle), label: 'إنشاء'),
          NavigationDestination(
              icon: Icon(Icons.shopping_bag), label: 'المتجر', enabled: false),
          NavigationDestination(
              icon: Icon(Icons.person), label: 'حسابي', enabled: false),
        ],
      ),
    );
  }
}
