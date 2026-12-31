import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../app/theme.dart';
import 'config.dart';
import 'icon.dart';
import 'wallpaper.dart';

/// A settings section with the phone template fixed on top.
/// Every section uses this, so the template is written once.
class SectionPage extends StatelessWidget {
  const SectionPage({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: const BackButton(), title: Text(title)),
        body: ListenableBuilder(
          listenable: launcher,
          builder: (context, _) {
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: children,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: phoneH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [bg, bg, bg.withAlpha(0)],
                        stops: const [0, 0.82, 1],
                      ),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(8, 4, 8, 26),
                      child: Center(child: PhonePreview()),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}

/// The phone itself: frame, buttons, clock, apps and dock.
class PhonePreview extends StatelessWidget {
  const PhonePreview({super.key});

  Widget appIcon(int i, double s) {
    if (i < launcher.apps.length) {
      return iconView(launcher.apps[i]['icon'] as Uint8List, s);
    }
    const icons = [
      Icons.call, Icons.camera_alt, Icons.photo, Icons.music_note,
      Icons.chat, Icons.language, Icons.mail, Icons.map,
      Icons.shopping_bag, Icons.settings, Icons.play_circle, Icons.cloud,
    ];
    return Container(
      width: s,
      height: s,
      decoration: ShapeDecoration(
          shape: iconShape(s, BorderSide.none),
          color: Colors.primaries[i % Colors.primaries.length]),
      child: Icon(icons[i % icons.length], size: s * 0.55, color: Colors.white),
    );
  }

  String appName(int i) =>
      i < launcher.apps.length ? launcher.apps[i]['name'] as String : 'تطبيق';

  @override
  Widget build(BuildContext context) {
    final s = launcher.size;
    final now = DateTime.now();
    Widget button(double top, double height, {required bool left}) => Positioned(
        top: top,
        left: left ? 0 : null,
        right: left ? null : 0,
        child: Container(
            width: 5,
            height: height,
            decoration: BoxDecoration(
                color: const Color(0xFF5B5B66),
                borderRadius: BorderRadius.circular(3))));
    return FittedBox(
      child: SizedBox(
        width: 386,
        height: 824,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [
            button(170, 56, left: true),
            button(240, 90, left: true),
            button(220, 110, left: false),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(56),
                border: Border.all(color: const Color(0xFF6E6E7A), width: 4),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: Wallpaper(
                  fallback: const [Color(0xFF3B1D6E), ink],
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 12, 28, 0),
                      child: Stack(alignment: Alignment.center, children: [
                        Row(children: [
                          Text(TimeOfDay.now().format(context),
                              style: const TextStyle(fontSize: 13)),
                          const Spacer(),
                          const Icon(Icons.wifi, size: 15),
                          const SizedBox(width: 6),
                          const Icon(Icons.battery_full, size: 15),
                        ]),
                        const CircleAvatar(radius: 9, backgroundColor: Colors.black),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 18, 28, 4),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      '${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                          fontSize: 52, fontWeight: FontWeight.w300)),
                                  Text('${now.day}/${now.month}/${now.year}',
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white.withAlpha(180))),
                                ]),
                            const Spacer(),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.wb_sunny,
                                        color: Color(0xFFFFC53D), size: 30),
                                    SizedBox(width: 6),
                                    Text('18°',
                                        style: TextStyle(
                                            fontSize: 40,
                                            fontWeight: FontWeight.w300)),
                                  ]),
                                  Text('غائم جزئياً',
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white.withAlpha(180))),
                                ]),
                          ]),
                    ),
                    Container(
                      height: 46,
                      margin: const EdgeInsets.all(14),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(30)),
                      child: const Row(children: [
                        Icon(Icons.search, size: 20),
                        Spacer(),
                        Icon(Icons.tune, size: 20),
                      ]),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: launcher.columns,
                            mainAxisExtent: s + 40),
                        itemCount: launcher.columns * 4,
                        itemBuilder: (_, i) => Column(children: [
                          appIcon(i, s),
                          if (launcher.labels)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
                              child: Text(appName(i),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: launcher.labelSize)),
                            ),
                        ]),
                      ),
                    ),
                    if (launcher.dockOn)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(24)),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (var i = 0; i < launcher.dockMax; i++)
                                appIcon(i, 44)
                            ]),
                      ),
                    Container(
                        width: 120,
                        height: 5,
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: Colors.white54,
                            borderRadius: BorderRadius.circular(3))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
