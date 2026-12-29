import 'package:flutter/material.dart';
import 'wallpaper.dart';

/// A small realistic phone: bezel, side buttons, camera hole and status bar.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child, this.colors});
  final Widget child;
  final List<Color>? colors; // fixed look; otherwise the chosen wallpaper

  Widget button(double top, double h, bool left) => Positioned(
      top: top,
      left: left ? 0 : null,
      right: left ? null : 0,
      child: Container(width: 4, height: h, color: const Color(0xFF6E6E7A)));

  @override
  Widget build(BuildContext context) {
    final screen = Column(children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Row(textDirection: TextDirection.ltr, children: [
          Text('9:41', style: TextStyle(fontSize: 11)),
          Spacer(),
          CircleAvatar(radius: 6, backgroundColor: Colors.black),
          Spacer(),
          Icon(Icons.wifi, size: 12),
          Icon(Icons.battery_full, size: 12),
        ]),
      ),
      Expanded(child: child),
      Container(
          width: 70,
          height: 3,
          margin: const EdgeInsets.all(6),
          color: Colors.white54),
    ]);
    return FittedBox(
      child: SizedBox(
        width: 230,
        height: 470,
        child: Stack(children: [
          button(90, 30, true),
          button(130, 50, true),
          button(120, 60, false),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(36),
                border: Border.all(color: const Color(0xFF8A8A96), width: 3)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: colors != null
                  ? DecoratedBox(
                      decoration: BoxDecoration(gradient: gradientOf(colors!)),
                      child: screen)
                  : Wallpaper(
                      fallback: const [Color(0xFF26262E), Color(0xFF08080A)],
                      child: screen),
            ),
          ),
        ]),
      ),
    );
  }
}
