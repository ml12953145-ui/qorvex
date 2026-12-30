import 'package:flutter/material.dart';
import '../data/store.dart';
import '../launcher/home.dart';
import '../launcher/menu_settings.dart';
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

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.store, homeData]),
          builder: (context, _) {
            if (!widget.store.onboarded) return Onboarding(store: widget.store);
            final homes = homeData.pages.length;
            return Scaffold(
              body: Wallpaper(
                fallback: const [Color(0xFF26262C), Color(0xFF050506)],
                child: SafeArea(
                  child: PageView(controller: pages, children: [
                    for (var h = 0; h < homes; h++)
                      Home(
                          index: h,
                          openApps: () => pages.jumpToPage(homes),
                          openSettings: () => openSettings(context, widget.store)),
                    Apps(store: widget.store),
                    const InfoPage(),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}
