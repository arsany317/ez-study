import 'dart:async';
import 'package:flutter/material.dart';

/// One item of the study to-do list.
class TodoItem {
  final String id;
  String text;
  bool done;
  TodoItem({required this.id, required this.text, this.done = false});
}

/// One sticky note.
class StickyNote {
  final String id;
  String text;
  Color color;
  StickyNote({required this.id, required this.text, required this.color});
}

/// One line drawn on the painter canvas.
class Stroke {
  final List<Offset> points;
  final Color color;
  final double width;
  Stroke({required this.points, required this.color, required this.width});
}

/// Colors for sticky notes.
const noteColors = [
  Color(0xFFFFF59D),
  Color(0xFFFFCCBC),
  Color(0xFFC8E6C9),
  Color(0xFFB3E5FC),
  Color(0xFFE1BEE7),
];

/// Keeps the data of the study tools while the app is open.
/// Like DataStore, it lives in memory for now. Save it to Firebase later.
class StudyToolsStore extends ChangeNotifier {
  int _nextId = 1;
  String _newId() => 'st${_nextId++}';

  /// Used when the saved data is restored, so new ids never collide.
  int get nextIdCounter => _nextId;
  set nextIdCounter(int value) => _nextId = value;

  // ---- To-do list ----
  final List<TodoItem> todos = [];

  void addTodo(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    todos.add(TodoItem(id: _newId(), text: t));
    notifyListeners();
  }

  void toggleTodo(TodoItem item) {
    item.done = !item.done;
    notifyListeners();
  }

  void removeTodo(TodoItem item) {
    todos.remove(item);
    notifyListeners();
  }

  void clearDoneTodos() {
    todos.removeWhere((t) => t.done);
    notifyListeners();
  }

  int get openTodoCount => todos.where((t) => !t.done).length;

  // ---- Sticky notes ----
  final List<StickyNote> notes = [];

  void addNote(String text, Color color) {
    final t = text.trim();
    if (t.isEmpty) return;
    notes.add(StickyNote(id: _newId(), text: t, color: color));
    notifyListeners();
  }

  void updateNote(StickyNote note, String text, Color color) {
    final t = text.trim();
    if (t.isEmpty) return;
    note.text = t;
    note.color = color;
    notifyListeners();
  }

  void removeNote(StickyNote note) {
    notes.remove(note);
    notifyListeners();
  }

  // ---- Painter ----
  final List<Stroke> strokes = [];

  void addStroke(Stroke s) {
    strokes.add(s);
    notifyListeners();
  }

  void undoStroke() {
    if (strokes.isEmpty) return;
    strokes.removeLast();
    notifyListeners();
  }

  void clearStrokes() {
    strokes.clear();
    notifyListeners();
  }

  // ---- Stopwatch ----
  // The time is kept as "time before the current run" plus when the run
  // started, so it can be saved and put back when the app opens again.
  final List<Duration> laps = [];
  Duration _elapsedBefore = Duration.zero;
  DateTime? _startedAt; // null = paused
  Timer? _ticker;

  bool get running => _startedAt != null;

  Duration get elapsed {
    final start = _startedAt;
    if (start == null) return _elapsedBefore;
    return _elapsedBefore + DateTime.now().difference(start);
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => notifyListeners());
  }

  void startStopwatch() {
    if (_startedAt != null) return;
    _startedAt = DateTime.now();
    _startTicker();
    notifyListeners();
  }

  void pauseStopwatch() {
    final start = _startedAt;
    if (start == null) return;
    _elapsedBefore = _elapsedBefore + DateTime.now().difference(start);
    _startedAt = null;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
  }

  void resetStopwatch() {
    _elapsedBefore = Duration.zero;
    _startedAt = null;
    _ticker?.cancel();
    _ticker = null;
    laps.clear();
    notifyListeners();
  }

  void lap() {
    if (_startedAt == null) return;
    laps.insert(0, elapsed);
    notifyListeners();
  }

  /// Puts back what was saved on the device when the app starts.
  void restoreStopwatch({
    required Duration elapsed,
    required bool running,
    required List<Duration> savedLaps,
  }) {
    _elapsedBefore = elapsed;
    _startedAt = running ? DateTime.now() : null;
    laps
      ..clear()
      ..addAll(savedLaps);
    _ticker?.cancel();
    _ticker = null;
    if (_startedAt != null) _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

/// 01:05:09 or 05:09
String fmtDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

final studyTools = StudyToolsStore();
