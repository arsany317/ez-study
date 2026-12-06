import 'dart:math';

/// A small expression evaluator used by the calculator and the graph plotter.
/// Supports + - * / ^ ( ), pi, e, x and the functions
/// sin cos tan asin acos atan sqrt abs ln log exp floor ceil.
/// Throws FormatException when the text is not a valid expression.
class MathParser {
  final String _s;
  final double _x;
  int _i = 0;

  MathParser._(String src, this._x) : _s = src.replaceAll(' ', '').toLowerCase();

  static double eval(String src, {double x = 0}) {
    final p = MathParser._(src, x);
    if (p._s.isEmpty) throw const FormatException('Empty');
    final v = p._expr();
    if (p._i != p._s.length) throw FormatException('Unexpected ${p._s[p._i]}');
    return v;
  }

  bool _eat(String c) {
    if (_i < _s.length && _s[_i] == c) {
      _i++;
      return true;
    }
    return false;
  }

  double _expr() {
    var v = _term();
    while (true) {
      if (_eat('+')) {
        v += _term();
      } else if (_eat('-')) {
        v -= _term();
      } else {
        return v;
      }
    }
  }

  double _term() {
    var v = _unary();
    while (true) {
      if (_eat('*')) {
        v *= _unary();
      } else if (_eat('/')) {
        v /= _unary();
      } else if (_i < _s.length && (_s[_i] == '(' || _isLetter(_s[_i]))) {
        v *= _unary(); // 2x, 3(4+1), 2pi
      } else {
        return v;
      }
    }
  }

  double _unary() {
    if (_eat('-')) return -_unary();
    if (_eat('+')) return _unary();
    return _power();
  }

  double _power() {
    final base = _atom();
    if (_eat('^')) return pow(base, _unary()).toDouble();
    return base;
  }

  bool _isLetter(String c) => c.codeUnitAt(0) >= 97 && c.codeUnitAt(0) <= 122;
  bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

  double _atom() {
    if (_i >= _s.length) throw const FormatException('Unexpected end');
    if (_eat('(')) {
      final v = _expr();
      if (!_eat(')')) throw const FormatException('Missing )');
      return v;
    }
    final c = _s[_i];
    if (_isDigit(c) || c == '.') {
      final start = _i;
      while (_i < _s.length && (_isDigit(_s[_i]) || _s[_i] == '.')) {
        _i++;
      }
      return double.parse(_s.substring(start, _i));
    }
    if (_isLetter(c)) {
      final start = _i;
      while (_i < _s.length && _isLetter(_s[_i])) {
        _i++;
      }
      final name = _s.substring(start, _i);
      if (name == 'x') return _x;
      if (name == 'pi') return pi;
      if (name == 'e') return e;
      if (!_eat('(')) throw FormatException('Missing ( after $name');
      final a = _expr();
      if (!_eat(')')) throw const FormatException('Missing )');
      return switch (name) {
        'sin' => sin(a),
        'cos' => cos(a),
        'tan' => tan(a),
        'asin' => asin(a),
        'acos' => acos(a),
        'atan' => atan(a),
        'sqrt' => sqrt(a),
        'abs' => a.abs(),
        'ln' => log(a),
        'log' => log(a) / ln10,
        'exp' => exp(a),
        'floor' => a.floorToDouble(),
        'ceil' => a.ceilToDouble(),
        _ => throw FormatException('Unknown $name'),
      };
    }
    throw FormatException('Unexpected $c');
  }
}
