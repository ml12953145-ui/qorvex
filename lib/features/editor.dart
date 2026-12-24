import 'package:flutter/material.dart';
import '../data/store.dart';
import 'projects.dart';

const palette = [
  Colors.white, Color(0xFF8B2CF5), Color(0xFF1D5BFF),
  Color(0xFFFFC53D), Color(0xFFEF4565), Color(0xFF2CB67D),
];

class Editor extends StatefulWidget {
  const Editor({super.key, required this.store, required this.project});
  final Store store;
  final Project project;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  DesignElement? selected;

  void change(VoidCallback f) {
    setState(f);
    widget.store.touch(widget.project);
  }

  void add(DesignElement e) => change(() {
        widget.project.elements.add(e);
        selected = e;
      });

  Future<void> addText() async {
    final t = await askName(context, '', 'النص');
    if (t != null) add(DesignElement('text', text: t));
  }

  Widget draw(DesignElement e, double w) {
    final color = palette[e.color % palette.length];
    if (e.type == 'text') {
      return Text(e.text, style: TextStyle(color: color, fontSize: e.size * w / 4));
    }
    return Container(
      width: e.size * w,
      height: e.size * w,
      decoration: BoxDecoration(
        color: color,
        shape: e.type == 'circle' ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: e.type == 'box' ? BorderRadius.circular(16) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sel = selected;
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.name)),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 19.5,
                child: LayoutBuilder(builder: (_, box) {
                  final w = box.maxWidth, h = box.maxHeight;
                  return GestureDetector(
                    onTap: () => setState(() => selected = null),
                    child: Container(
                      clipBehavior: Clip.hardEdge,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        border: Border.all(color: Colors.white38),
                      ),
                      child: Stack(children: [
                        for (final e in widget.project.elements)
                          Positioned(
                            key: ObjectKey(e),
                            left: e.x * w,
                            top: e.y * h,
                            child: GestureDetector(
                              onTap: () => setState(() => selected = e),
                              onPanStart: (_) => setState(() => selected = e),
                              onPanUpdate: (d) => setState(() {
                                e.x = (e.x + d.delta.dx / w).clamp(0.0, 0.92);
                                e.y = (e.y + d.delta.dy / h).clamp(0.0, 0.95);
                              }),
                              onPanEnd: (_) => change(() {}),
                              child: DecoratedBox(
                                position: DecorationPosition.foreground,
                                decoration: BoxDecoration(
                                  border: e == sel
                                      ? Border.all(color: Colors.cyanAccent, width: 2)
                                      : null,
                                ),
                                child: draw(e, w),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  );
                }),
              ),
            ),
          ),
          if (sel != null) ...[
            Slider(
              min: 0.1,
              max: 1,
              value: sel.size.clamp(0.1, 1.0),
              onChanged: (v) => setState(() => sel.size = v),
              onChangeEnd: (_) => change(() {}),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (var i = 0; i < palette.length; i++)
                GestureDetector(
                  onTap: () => change(() => sel.color = i),
                  child: CircleAvatar(radius: 15, backgroundColor: palette[i]),
                ),
              IconButton(
                tooltip: 'حذف العنصر',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => change(() {
                  widget.project.elements.remove(sel);
                  selected = null;
                }),
              ),
            ]),
          ],
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            TextButton.icon(
                onPressed: addText,
                icon: const Icon(Icons.text_fields),
                label: const Text('نص')),
            TextButton.icon(
                onPressed: () => add(DesignElement('box')),
                icon: const Icon(Icons.square_rounded),
                label: const Text('مربع')),
            TextButton.icon(
                onPressed: () => add(DesignElement('circle')),
                icon: const Icon(Icons.circle),
                label: const Text('دائرة')),
          ]),
        ]),
      ),
    );
  }
}
