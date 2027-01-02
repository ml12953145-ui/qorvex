import 'package:flutter/material.dart';
import 'apps_options.dart';
import 'design_options.dart';
import 'dock_options.dart';
import 'gesture_options.dart';
import 'home_options.dart';
import 'icon_options.dart';
import 'search_options.dart';

class MenuSettingsPage extends StatelessWidget {
  const MenuSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    void push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    final items = <(IconData, String, VoidCallback)>[
      (Icons.apps, 'قائمة التطبيقات', () => push(const AppsSettingsPage())),
      (Icons.home, 'الشاشة الرئيسية', () => push(const HomeSettingsPage())),
      (Icons.dock, 'المرسى', () => push(const DockSettingsPage())),
      (Icons.search, 'بحث', () => push(const SearchSettingsPage())),
      (Icons.grid_view, 'رموز', () => push(const IconSettingsPage())),
      (Icons.gesture, 'إيماءات', () => push(const GestureSettingsPage())),
      (Icons.palette, 'تصميم', () => push(const DesignSettingsPage())),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final (icon, title, onTap) = items[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1B26).withAlpha(220),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withAlpha(18)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B2CF5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                title: Text(title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_left),
                onTap: onTap,
              ),
            ),
          );
        },
      ),
    );
  }
}
