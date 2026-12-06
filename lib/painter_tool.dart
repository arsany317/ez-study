import 'package:flutter/material.dart';
import 'study_tools_store.dart';

/// Painter: draw or write with your finger. Strokes stay while the app is open.
class PainterTool extends StatefulWidget {
  const PainterTool({super.key});

  @override
  State<PainterTool> createState() => _PainterToolState();
}

class _PainterToolState extends State<PainterTool> {
  static const _colors = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
  ];

  Color _color = Colors.black;
  double _width = 4;
  Stroke? _current;

  void _start(Offset p) {
    setState(() => _current = Stroke(points: [p], color: _color, width: _width));
  }

  void _move(Offset p) {
    setState(() => _current?.points.add(p));
  }

  void _end() {
    final s = _current;
    if (s != null) studyTools.addStroke(s);
    setState(() => _current = null);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: studyTools,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  for (final c in _colors)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _color = c),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == c
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Undo',
                    icon: const Icon(Icons.undo),
                    onPressed: studyTools.strokes.isEmpty ? null : studyTools.undoStroke,
                  ),
                  IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: studyTools.strokes.isEmpty ? null : studyTools.clearStrokes,
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.brush, size: 18),
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: 20,
                      value: _width,
                      onChanged: (v) => setState(() => _width = v),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  color: Colors.white,
                  child: GestureDetector(
                    onPanStart: (d) => _start(d.localPosition),
                    onPanUpdate: (d) => _move(d.localPosition),
                    onPanEnd: (_) => _end(),
                    onTapDown: (d) => _start(d.localPosition),
                    onTapUp: (_) => _end(),
                    child: SizedBox.expand(
                      child: CustomPaint(
                        painter: _CanvasPainter([
                          ...studyTools.strokes,
                          if (_current != null) _current!,
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CanvasPainter extends CustomPainter {
  final List<Stroke> strokes;
  _CanvasPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (s.points.length == 1) {
        canvas.drawCircle(s.points.first, s.width / 2, paint..style = PaintingStyle.fill);
        continue;
      }
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (final p in s.points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_CanvasPainter old) => true;
}
