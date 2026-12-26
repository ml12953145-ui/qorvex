import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'apps.dart';
import 'dashboard.dart';
import 'projects.dart';
import '../launcher/settings_screen.dart';
import '../launcher/wallpaper.dart';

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
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(appName,
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
          actions: [
            IconButton(
              tooltip: 'الإعدادات',
              icon: const Icon(Icons.settings),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => LauncherSettings(store: s))),
            ),
          ],
        ),
        body: [
          Wallpaper(child: Apps(store: s)),
          Dashboard(store: s, openProjects: () => setState(() => tab = 2)),
          Projects(store: s),
        ][tab],
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.apps), label: 'التطبيقات'),
            NavigationDestination(
                icon: Icon(Icons.auto_awesome), label: 'أبدع'),
            NavigationDestination(icon: Icon(Icons.folder), label: 'تصميماتي'),
          ],
        ),
      ),
    );
  }
}
