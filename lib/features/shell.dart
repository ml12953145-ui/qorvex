import 'package:flutter/material.dart';
import '../data/store.dart';
import '../launcher/home.dart';
import '../launcher/menu_settings.dart';
import '../launcher/settings_screen.dart';
import '../launcher/themes.dart';
import '../launcher/wallpaper.dart';
import '../studios/info.dart';
import 'apps.dart';
import 'onboarding.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.store});
  final Store store;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final pages = PageController();
  Store get store => widget.store;

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void push(BuildContext c, Widget page) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => page));

  Widget menu(BuildContext context, int appsPage) {
    Widget item(IconData icon, String title, VoidCallback? go) => ListTile(
          enabled: go != null,
          leading: Icon(icon),
          title: Text(title),
          subtitle: go == null ? const Text('قريباً') : null,
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.pop(context);
            go?.call();
          },
        );
    return Drawer(
      backgroundColor: const Color(0xF0101013),
      child: SafeArea(
        child: ListView(children: [
          const ListTile(
              leading: Icon(Icons.diamond_outlined, size: 34),
              title: Text('QORVEX LAUNCHER'),
              subtitle: Text('More Than a Launcher')),
          item(Icons.home, 'الشاشة الرئيسية', () => pages.jumpToPage(appsPage - homeData.pages.length)),
          item(Icons.grid_view, 'جميع التطبيقات', () => pages.jumpToPage(appsPage)),
          item(Icons.palette, 'الثيمات والمظاهر',
              () => push(context, Themes(store: store))),
          item(Icons.image, 'الخلفيات',
              () => push(context, LauncherSettings(store: store, initialTab: 6))),
          item(Icons.extension, 'الإضافات', null),
          item(Icons.settings, 'الإعدادات المتقدمة',
              () => push(context, MainSettings(store: store))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([store, homeData]),
          builder: (context, _) {
            if (!store.onboarded) return Onboarding(store: store);
            final homes = homeData.pages.length;
            final appsPage = homes;
            return Scaffold(
              drawer: menu(context, appsPage),
              body: Wallpaper(
                fallback: const [Color(0xFF26262C), Color(0xFF050506)],
                child: SafeArea(
                  child: PageView(
                      controller: pages,
                      children: [
                        for (var h = 0; h < homes; h++)
                          Home(index: h, openApps: () => pages.jumpToPage(appsPage)),
                        Apps(store: store),
                        const InfoPage(),
                      ]),
                ),
              ),
            );
          },
        ),
      );
}
