import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import '../studio/render.dart';
import 'projects.dart';

const panel = Color(0xFF17171C), purple = Color(0xFF8B5CF6);

class Editor extends StatefulWidget {
  const Editor({super.key, required this.store, required this.project});
  final Store store;
  final Project project;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  DesignElement? sel;
  final undoStack = <String>[], redoStack = <String>[];
  bool preview = false;
  double baseW = 0, baseH = 0, baseTurn = 0;

  List<DesignElement> get items => widget.project.elements;
  String snap() => jsonEncode([for (final e in items) e.toJson()]);
  void mark() {
    undoStack.add(snap());
    redoStack.clear();
  }

  void save() => widget.store.touch(widget.project);
  void change(VoidCallback f) {
    mark();
    setState(f);
    save();
  }

  void travel(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    to.add(snap());
    setState(() {
      items
        ..clear()
        ..addAll([
          for (final j in jsonDecode(from.removeLast()))
            DesignElement.fromJson(j)
        ]);
      sel = null;
    });
    save();
  }

  void add(DesignElement e) => change(() {
        items.add(e);
        sel = e;
      });

  Future<void> pick(String type) async {
    if (type == 'text') {
      final t = await askName(context, '', 'النص');
      if (t != null) add(DesignElement('text', text: t));
    } else if (type == 'image') {
      final path = await const MethodChannel('qorvex/apps')
          .invokeMethod<String>('pickImage', 'el_');
      if (path != null && mounted) add(DesignElement('image', text: path));
    } else {
      add(DesignElement(type));
    }
  }

  void library() => showModalBottomSheet(
        context: context,
        backgroundColor: panel,
        builder: (c) => SafeArea(
          child: GridView.count(
            shrinkWrap: true,
            crossAxisCount: 3,
            padding: const EdgeInsets.all(12),
            children: [
              for (final (type, label, icon) in const [
                ('text', 'نص', Icons.text_fields),
                ('image', 'صورة', Icons.image),
                ('clock', 'ساعة', Icons.schedule),
                ('box', 'مربع', Icons.square_rounded),
                ('circle', 'دائرة', Icons.circle),
              ])
                InkWell(
                  onTap: () {
                    Navigator.pop(c);
                    pick(type);
                  },
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Icon(icon, size: 32), Text(label)]),
                ),
            ],
          ),
        ),
      );

  void layers() => showModalBottomSheet(
        context: context,
        backgroundColor: panel,
        builder: (c) => StatefulBuilder(builder: (c, refresh) {
          void apply(VoidCallback f) {
            change(f);
            refresh(() {});
          }

          return SafeArea(
            child: ListView(children: [
              const ListTile(title: Text('الطبقات (الأعلى أولاً)')),
              for (final e in items.reversed.toList())
                ListTile(
                  selected: e == sel,
                  title: Text(e.type == 'text' ? e.text : e.type, maxLines: 1),
                  onTap: () {
                    setState(() => sel = e);
                    Navigator.pop(c);
                  },
                  leading: IconButton(
                      icon: Icon(e.hidden
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () => apply(() => e.hidden = !e.hidden)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        icon: Icon(e.locked ? Icons.lock : Icons.lock_open),
                        onPressed: () => apply(() => e.locked = !e.locked)),
                    IconButton(
                        icon: const Icon(Icons.arrow_upward),
                        onPressed: () {
                          final i = items.indexOf(e);
                          if (i < items.length - 1) {
                            apply(() => items.insert(i + 1, items.removeAt(i)));
                          }
                        }),
                  ]),
                ),
            ]),
          );
        }),
      );

  Widget slide(String label, double value, double min, double max,
          void Function(double) set) =>
      Row(children: [
        SizedBox(width: 62, child: Text(label)),
        Expanded(
          child: Slider(
              min: min,
              max: max,
              value: value.clamp(min, max),
              onChangeStart: (_) => mark(),
              onChanged: (v) => setState(() => set(v)),
              onChangeEnd: (_) => save()),
        ),
      ]);

  Widget tool(IconData icon, String label, VoidCallback? f) => InkWell(
        onTap: f,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Opacity(
            opacity: f == null ? 0.35 : 1,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon),
              Text(label, style: const TextStyle(fontSize: 11)),
            ]),
          ),
        ),
      );

  Widget canvas() {
    final screen = MediaQuery.sizeOf(context);
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFF8A8A96), width: 2)),
      child: AspectRatio(
        aspectRatio: screen.width / screen.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: LayoutBuilder(builder: (_, box) {
            final w = box.maxWidth, h = box.maxHeight;
            return GestureDetector(
              onTap: () => setState(() => sel = null),
              child: ColoredBox(
                color: const Color(0xFF101014),
                child: Stack(children: [
                  for (final e in items)
                    if (!e.hidden)
                      Positioned(
                        key: ObjectKey(e),
                        left: e.x * w,
                        top: e.y * h,
                        child: GestureDetector(
                          onTap: () => setState(() => sel = e),
                          onScaleStart: (_) {
                            setState(() => sel = e);
                            mark();
                            baseW = e.size;
                            baseH = e.h;
                            baseTurn = e.turn;
                          },
                          onScaleUpdate: (d) {
                            if (e.locked) return;
                            setState(() {
                              e.x += d.focalPointDelta.dx / w;
                              e.y += d.focalPointDelta.dy / h;
                              e.x = e.x.clamp(-0.3, 0.95);
                              e.y = e.y.clamp(-0.2, 0.95);
                              if (d.pointerCount > 1) {
                                e.size = (baseW * d.scale).clamp(0.05, 1.5);
                                e.h = (baseH * d.scale).clamp(0.05, 2.5);
                                e.turn = baseTurn + d.rotation;
                              }
                            });
                          },
                          onScaleEnd: (_) => save(),
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(
                                border: e == sel && !preview
                                    ? Border.all(color: purple, width: 1.5)
                                    : null),
                            child: drawElement(e, w),
                          ),
                        ),
                      ),
                ]),
              ),
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = sel;
    return Theme(
      data: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: purple,
          scaffoldBackgroundColor: const Color(0xFF0B0B0E)),
      child: Scaffold(
        appBar: AppBar(title: Text(widget.project.name), actions: [
          IconButton(
              tooltip: 'معاينة',
              icon: Icon(preview ? Icons.edit : Icons.play_arrow),
              onPressed: () => setState(() {
                    preview = !preview;
                    sel = null;
                  })),
          TextButton(
              onPressed: () async {
                await widget.store.apply(widget.project.id);
                if (context.mounted) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
              },
              child: const Text('تطبيق التصميم')),
        ]),
        body: SafeArea(
          child: Column(children: [
            Expanded(child: Center(child: canvas())),
            if (!preview && e != null)
              Container(
                height: 190,
                color: panel,
                child: ListView(padding: const EdgeInsets.all(8), children: [
                  Wrap(spacing: 10, children: [
                    for (var i = 0; i < palette.length; i++)
                      GestureDetector(
                          onTap: () => change(() => e.color = i),
                          child: CircleAvatar(
                              radius: 14, backgroundColor: palette[i])),
                  ]),
                  slide('العرض', e.size, 0.05, 1.5, (v) => e.size = v),
                  slide('الارتفاع', e.h, 0.05, 2.5, (v) => e.h = v),
                  slide('الدوران', e.turn, -3.15, 3.15, (v) => e.turn = v),
                  slide('الشفافية', e.opacity, 0.05, 1, (v) => e.opacity = v),
                  TextButton.icon(
                      onPressed: () => change(() {
                            items.remove(e);
                            sel = null;
                          }),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('حذف العنصر')),
                ]),
              ),
            if (!preview)
              Container(
                color: panel,
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      tool(Icons.add_circle, 'إضافة', library),
                      tool(Icons.layers, 'الطبقات', layers),
                      tool(
                          Icons.undo,
                          'تراجع',
                          undoStack.isEmpty
                              ? null
                              : () => travel(undoStack, redoStack)),
                      tool(
                          Icons.redo,
                          'إعادة',
                          redoStack.isEmpty
                              ? null
                              : () => travel(redoStack, undoStack)),
                      tool(
                          Icons.copy,
                          'نسخ',
                          e == null
                              ? null
                              : () => add(DesignElement.fromJson(e.toJson())
                                ..x += 0.04
                                ..y += 0.03)),
                    ]),
              ),
          ]),
        ),
      ),
    );
  }
}
