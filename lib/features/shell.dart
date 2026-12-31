import 'package:flutter/material.dart';
import '../data/store.dart';
import '../launcher/home.dart';
import '../launcher/home_options.dart';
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
  PageController? pages;
  String shape = '';

  // Endless scrolling starts far from zero and repeats the pages.
  Widget pager(int homes) {
    final count = homes + 2;
    final loop = opts.b('loop');
    if (shape != '$loop$count') {
      shape = '$loop$count';
      pages = PageController(initialPage: loop ? count * 500 : 0);
    }
    final controller = pages!;
    void go(int i) {
      final now = controller.page?.round() ?? 0;
      controller.jumpToPage(now - now % count + i);
    }

    return PageView.builder(
      key: ValueKey(shape),
      controller: controller,
      itemCount: loop ? null : count,
      itemBuilder: (context, index) {
        final i = index % count;
        final child = i < homes
            ? Home(
                index: i,
                openApps: () => go(homes),
                openSettings: () => openSettings(context, widget.store))
            : i == homes
                ? Apps(store: widget.store)
                : const InfoPage();
        return AnimatedBuilder(
          animation: controller,
          child: child,
          builder: (_, c) {
            // Measure the drag in pixels: controller.page can lag behind
            // during a swipe, which made the effect look dead.
            var t = 0.0;
            if (controller.hasClients &&
                controller.position.haveDimensions &&
                controller.position.viewportDimension > 0) {
              t = controller.position.pixels /
                      controller.position.viewportDimension -
                  index;
            }
            return pageEffect(opts.n('effect', 0), t, c!);
          },
        );
      },
    );
  }

  @override
  void dispose() {
    pages?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.store, homeData, opts]),
          builder: (context, _) {
            if (!widget.store.onboarded) return Onboarding(store: widget.store);
            final homes = homeData.pages.length;
            return Scaffold(
              body: Wallpaper(
                fallback: const [Color(0xFF26262C), Color(0xFF050506)],
                child: SafeArea(
                  child: pager(homes),
                ),
              ),
            );
          },
        ),
      );
}
