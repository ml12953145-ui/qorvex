import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/dashboard.dart';
import '../features/editor.dart';
import '../features/projects.dart';

class Studio extends StatefulWidget {
  const Studio({super.key, required this.store});
  final Store store;
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Theme(
        data: ThemeData(
            brightness: Brightness.dark,
            colorSchemeSeed: purple,
            scaffoldBackgroundColor: const Color(0xFF0B0B0E)),
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (_, __) => Scaffold(
            appBar: AppBar(title: const Text('QORVEX Creative Studio')),
            body: tab == 0
                ? Dashboard(
                    store: widget.store,
                    openProjects: () => setState(() => tab = 1))
                : Projects(store: widget.store),
            bottomNavigationBar: NavigationBar(
              backgroundColor: panel,
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.brush), label: 'الاستديو'),
                NavigationDestination(
                    icon: Icon(Icons.folder), label: 'تصميماتي'),
              ],
            ),
          ),
        ),
      );
}
