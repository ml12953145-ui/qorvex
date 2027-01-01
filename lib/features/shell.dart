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

  void openApps(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => Scaffold(
          body: Wallpaper(
            fallback: const [Color(0xFF26262C), Color(0xFF050506)],
            child: SafeArea(
              child: Apps(
                store: widget.store,
                onClose: () => Navigator.pop(c),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget pager(int homes) {
    final empty = opts.b('homeEmpty');
    final news = opts.b('newsOn', true);
    final homeCount = empty ? 1 : homes;
    final count = homeCount + (news ? 1 : 0);
    final loop = opts.b('loop') && !empty;
    if (shape != '$loop$count$empty$news') {
      shape = '$loop$count$empty$news';
      pages = PageController(initialPage: loop ? count * 500 : 0);
    }
    final controller = pages!;

    return PageView.builder(
      key: ValueKey(shape),
      controller: controller,
      itemCount: loop ? null : count,
      itemBuilder: (context, index) {
        final i = index % count;
        final child = i < homeCount
            ? Home(
                index: i,
                openApps: () => openApps(context),
                openSettings: () => openSettings(context, widget.store))
            : const InfoPage();
        return AnimatedBuilder(
          animation: controller,
          child: child,
          builder: (_, c) {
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
                child: SafeArea(child: pager(homes)),
              ),
            );
          },
        ),
      );
}
