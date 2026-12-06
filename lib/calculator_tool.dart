import 'package:flutter/material.dart';
import 'math_parser.dart';

/// Calculator for the study tools. Type or tap an expression, then press =.
class CalculatorTool extends StatefulWidget {
  const CalculatorTool({super.key});

  @override
  State<CalculatorTool> createState() => _CalculatorToolState();
}

class _CalculatorToolState extends State<CalculatorTool> {
  String _expr = '';
  String _result = '';

  static const _keys = [
    ['sin(', 'cos(', 'tan(', 'sqrt('],
    ['(', ')', '^', '/'],
    ['7', '8', '9', '*'],
    ['4', '5', '6', '-'],
    ['1', '2', '3', '+'],
    ['0', '.', 'pi', '='],
  ];

  String _format(double v) {
    if (v.isNaN || v.isInfinite) return 'Error';
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.toStringAsFixed(0);
    return double.parse(v.toStringAsPrecision(12)).toString();
  }

  void _press(String k) {
    setState(() {
      if (k == '=') {
        try {
          _result = _format(MathParser.eval(_expr));
        } on FormatException {
          _result = 'Error';
        }
      } else {
        _expr += k;
        _result = '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_expr.isEmpty ? '0' : _expr,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(_result,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _expr = '';
                    _result = '';
                  }),
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    if (_expr.isEmpty) return;
                    // Remove a whole function name like "sin(" in one tap.
                    final m = RegExp(r'[a-z]+\($').firstMatch(_expr);
                    _expr = m != null
                        ? _expr.substring(0, m.start)
                        : _expr.substring(0, _expr.length - 1);
                    _result = '';
                  }),
                  icon: const Icon(Icons.backspace_outlined),
                  label: const Text('Delete'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Column(
              children: [
                for (final row in _keys)
                  Expanded(
                    child: Row(
                      children: [
                        for (final k in row)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: k == '='
                                  ? FilledButton(
                                      onPressed: () => _press(k),
                                      child: const Text('=', style: TextStyle(fontSize: 20)),
                                    )
                                  : FilledButton.tonal(
                                      onPressed: () => _press(k),
                                      child: Text(k.length > 1 ? k.replaceAll('(', '') : k,
                                          style: const TextStyle(fontSize: 18)),
                                    ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
