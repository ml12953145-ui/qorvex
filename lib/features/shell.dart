import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../data/store.dart';
import '../launcher/settings_screen.dart';
import '../launcher/wallpaper.dart';
import '../studio/render.dart';
import '../studio/studio.dart';
import '../studios/info.dart';
import 'apps.dart';
import 'onboarding.dart';

class Shell extends StatelessWidget {
  const Shell({super.key, required this.store});
  final Store store;

  void push(BuildContext c, Widget page) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            if (!store.onboarded) return Onboarding(store: store);
            final design = store.appliedProject;
            return Scaffold(
              appBar: AppBar(title: const Text(appName), actions: [
                FilledButton.icon(
                    onPressed: () => push(context, Studio(store: store)),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('أبدع')),
                IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: () =>
                        push(context, LauncherSettings(store: store))),
              ]),
              body: Wallpaper(
                child: PageView(
                    key: ValueKey(store.applied),
                    children: [
                      if (design != null)
                        GestureDetector(
                            onLongPress: () => store.apply(''),
                            behavior: HitTestBehavior.opaque,
                            child: DesignView(project: design)),
                      Apps(store: store),
                      const InfoPage(),
                    ]),
              ),
            );
          },
        ),
      );
}
