import 'dart:math';
import 'package:flutter/material.dart';
import '../core.dart';
import 'config.dart';
import 'gesture_options.dart';
import 'home_options.dart';

class AnimOverlay extends StatefulWidget {
  final Widget child;
  const AnimOverlay({super.key, required this.child});
  @override
  State<AnimOverlay> createState() => _AnimOverlayState();
}

class _AnimOverlayState extends State<AnimOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController c;
  int lastPlay = 0;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) {
          setState(() => playing = false);
        }
      });
    lastPlay = opts.n('gAnimPlay', 0);
    opts.addListener(check);
  }

  void check() {
    final play = opts.n('gAnimPlay', 0);
    if (play == lastPlay || play == 0) return;
    lastPlay = play;
    final action = opts.n('gAnimFor', 0).clamp(0, gestureActions.length - 1);
    final anim =
        opts.n('anim:$action', 0).clamp(0, gestureAnimations.length - 1);
    if (anim == 0) return;
    final speed = opts.d('gAnimSpeed', .18).clamp(.08, .6);
    c.duration = Duration(milliseconds: (speed * 1000).round());
    if (mounted) setState(() => playing = true);
    c.forward(from: 0);
  }

  @override
  void dispose() {
    opts.removeListener(check);
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = opts.n('gAnimFor', 0).clamp(0, gestureActions.length - 1);
    final anim =
        opts.n('anim:$action', 0).clamp(0, gestureAnimations.length - 1);
    return Stack(children: [
      widget.child,
      if (playing && anim != 0)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: c,
              builder: (_, __) {
                final t = c.value;
                final move = Curves.easeOut.transform(t);
                (double, double, Offset, double) fx(int i) {
                  final wave = sin(t * pi * 2 + i * .7);
                  return switch (anim) {
                    1 => (
                        1 + .6 * sin(t * pi),
                        0,
                        Offset((i % 4 - 1.5) * 34 * sin(t * pi),
                            (i ~/ 4 - 1.5) * 34 * sin(t * pi)),
                        1
                      ),
                    2 => (1, 0, Offset(0, wave * 20), 1),
                    3 => (.5 + .5 * move, 0, Offset.zero, move),
                    4 => (
                        1,
                        (1 - move) * .5,
                        Offset((1 - move) * 140, 0),
                        move
                      ),
                    5 => (
                        1,
                        0,
                        Offset(0, (1 - move) * (70 + i * 20)),
                        move
                      ),
                    6 => (1, (1 - move) * 3.14, Offset.zero, move),
                    7 => (1, 0, Offset.zero, .2 + .8 * move),
                    8 => (1, 0, Offset(0, (1 - move) * 220), move),
                    9 => (1 + .22 * sin(t * pi * 2), 0, Offset.zero, 1),
                    _ => (1, 0, Offset.zero, 1),
                  };
                }

                return Container(
                  color: Colors.black.withAlpha((70 * sin(t * pi)).round()),
                  padding: const EdgeInsets.fromLTRB(24, 120, 24, 0),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4, mainAxisExtent: 96),
                    itemCount: 16,
                    itemBuilder: (_, i) {
                      final (icon, color, label) =
                          sampleApps[i % sampleApps.length];
                      final (scale, angle, offset, opacity) = fx(i);
                      return Opacity(
                        opacity: opacity.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: offset,
                          child: Transform.rotate(
                            angle: angle,
                            child: Transform.scale(
                              scale: scale,
                              child: Column(children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                      color: color.withAlpha(220),
                                      borderRadius: BorderRadius.circular(17)),
                                  child: Icon(icon,
                                      size: 31, color: Colors.white),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(label,
                                      style: const TextStyle(fontSize: 11)),
                                ),
                              ]),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
    ]);
  }
}
