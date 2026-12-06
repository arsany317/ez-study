import 'dart:math';
import 'package:flutter/material.dart';
import 'math_parser.dart';

/// Graph plotter: type y = f(x), for example sin(x), x^2 - 4, 2x + 1.
class GraphTool extends StatefulWidget {
  const GraphTool({super.key});

  @override
  State<GraphTool> createState() => _GraphToolState();
}

class _GraphToolState extends State<GraphTool> {
  final _controller = TextEditingController(text: 'x^2');
  String _expr = 'x^2';
  String? _error;
  double _range = 10; // the graph shows x from -range to +range

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _plot() {
    final text = _controller.text.trim();
    try {
      MathParser.eval(text, x: 1); // check that it is valid
      setState(() {
        _expr = text;
        _error = null;
      });
    } on FormatException {
      setState(() => _error = 'This is not a valid formula.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              labelText: 'y =',
              hintText: 'sin(x), x^2 - 4, 2x + 1',
              errorText: _error,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Plot',
                icon: const Icon(Icons.show_chart),
                onPressed: _plot,
              ),
            ),
            onSubmitted: (_) => _plot(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Zoom in',
                icon: const Icon(Icons.zoom_in),
                onPressed: () => setState(() => _range = max(1, _range / 2)),
              ),
              IconButton(
                tooltip: 'Zoom out',
                icon: const Icon(Icons.zoom_out),
                onPressed: () => setState(() => _range = min(1000, _range * 2)),
              ),
              TextButton(
                onPressed: () => setState(() => _range = 10),
                child: const Text('Reset'),
              ),
              const Spacer(),
              Text('x: -${_range.toStringAsFixed(0)} to ${_range.toStringAsFixed(0)}'),
            ],
          ),
          Expanded(
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: SizedBox.expand(
                child: CustomPaint(
                  painter: _GraphPainter(
                    expr: _expr,
                    range: _range,
                    lineColor: Theme.of(context).colorScheme.primary,
                    axisColor: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  final String expr;
  final double range;
  final Color lineColor;
  final Color axisColor;
  _GraphPainter({
    required this.expr,
    required this.range,
    required this.lineColor,
    required this.axisColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final scale = w / (2 * range); // pixels per unit, same for x and y

    final grid = Paint()
      ..color = axisColor.withAlpha(50)
      ..strokeWidth = 1;
    final axis = Paint()
      ..color = axisColor
      ..strokeWidth = 1.5;

    // grid lines every 1 unit when zoomed in, or every few units when zoomed out
    final step = range <= 12 ? 1.0 : (range / 10).roundToDouble();
    for (double v = step; v * scale < max(w, h); v += step) {
      canvas.drawLine(Offset(cx + v * scale, 0), Offset(cx + v * scale, h), grid);
      canvas.drawLine(Offset(cx - v * scale, 0), Offset(cx - v * scale, h), grid);
      canvas.drawLine(Offset(0, cy + v * scale), Offset(w, cy + v * scale), grid);
      canvas.drawLine(Offset(0, cy - v * scale), Offset(w, cy - v * scale), grid);
    }
    canvas.drawLine(Offset(0, cy), Offset(w, cy), axis);
    canvas.drawLine(Offset(cx, 0), Offset(cx, h), axis);

    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    var drawing = false;
    Offset? last;
    for (double px = 0; px <= w; px += 1) {
      final x = (px - cx) / scale;
      double y;
      try {
        y = MathParser.eval(expr, x: x);
      } on FormatException {
        return;
      }
      final py = cy - y * scale;
      final bad = y.isNaN || y.isInfinite || py.abs() > h * 20;
      // break the line at gaps and jumps such as tan(x) or 1/x
      if (bad || (last != null && (py - last.dy).abs() > h * 2)) {
        drawing = false;
        last = null;
        continue;
      }
      if (!drawing) {
        path.moveTo(px, py);
        drawing = true;
      } else {
        path.lineTo(px, py);
      }
      last = Offset(px, py);
    }
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(_GraphPainter old) =>
      old.expr != expr || old.range != range || old.lineColor != lineColor;
}
