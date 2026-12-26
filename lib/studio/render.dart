import 'dart:io';
import 'package:flutter/material.dart';
import '../data/store.dart';

const palette = [
  Colors.white, Color(0xFFC0C0C8), Color(0xFF55555F), Colors.black,
  Color(0xFF8B5CF6), Color(0xFF3B82F6), Color(0xFFFFC53D), Color(0xFFEF4565),
];

/// Shared by the editor and the launcher, so both show the same thing.
Widget drawElement(DesignElement e, double w) {
  final color = palette[e.color % palette.length];
  final width = e.size * w, height = e.h * w;
  Widget child;
  switch (e.type) {
    case 'text':
      child = FittedBox(child: Text(e.text, style: TextStyle(color: color)));
    case 'clock':
      child = StreamBuilder(
          stream: Stream.periodic(const Duration(seconds: 5)),
          builder: (context, _) {
            final now = DateTime.now();
            return FittedBox(
                child: Column(children: [
              Text(
                  '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(color: color, fontSize: 48)),
              Text(MaterialLocalizations.of(context).formatMediumDate(now),
                  style: TextStyle(color: color, fontSize: 14)),
            ]));
          });
    case 'image':
      child = Image.file(File(e.text),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
    default:
      child = DecoratedBox(
          decoration: BoxDecoration(
              color: color,
              shape: e.type == 'circle' ? BoxShape.circle : BoxShape.rectangle,
              borderRadius:
                  e.type == 'box' ? BorderRadius.circular(16) : null));
  }
  return Transform.rotate(
      angle: e.turn,
      child: Opacity(
          opacity: e.opacity,
          child: SizedBox(width: width, height: height, child: child)));
}

class DesignView extends StatelessWidget {
  const DesignView({super.key, required this.project});
  final Project project;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, box) => Stack(children: [
            for (final e in project.elements)
              if (!e.hidden)
                Positioned(
                    left: e.x * box.maxWidth,
                    top: e.y * box.maxHeight,
                    child: drawElement(e, box.maxWidth)),
          ]));
}
