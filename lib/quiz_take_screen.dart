import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'data_store.dart';
import 'quiz_result_screen.dart';
import 'secure_screen.dart';

/// Student: answer the questions. The system grades the quiz when he finishes.
/// Questions and choices are shuffled for every student.
class QuizTakeScreen extends StatefulWidget {
  final Course course;
  final Quiz quiz;
  final Student me;
  const QuizTakeScreen({
    super.key,
    required this.course,
    required this.quiz,
    required this.me,
  });

  @override
  State<QuizTakeScreen> createState() => _QuizTakeScreenState();
}

class _QuizTakeScreenState extends State<QuizTakeScreen> {
  late final List<QuizQuestion> _questions; // shuffled order
  late final Map<String, List<int>> _choiceOrder; // questionId -> shuffled choice indexes
  final Map<String, int> _answers = {}; // questionId -> chosen ORIGINAL choice index

  Timer? _timer;
  DateTime? _endsAt;
  int _remaining = 0;

  bool _done = false;
  bool _dialogOpen = false;
  QuizAttempt? _attempt;

  Quiz get quiz => widget.quiz;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _questions = [...quiz.questions]..shuffle(random);
    _choiceOrder = {
      for (final q in _questions)
        q.id: List<int>.generate(q.choices.length, (i) => i)..shuffle(random),
    };

    // The quiz ends when the time limit runs out or at the due date,
    // whichever comes first.
    var end = quiz.dueDate;
    final minutes = quiz.timeLimitMinutes;
    if (minutes != null) {
      final byLimit = DateTime.now().add(Duration(minutes: minutes));
      if (byLimit.isBefore(end)) end = byLimit;
    }
    _endsAt = end;
    _remaining = max(0, end.difference(DateTime.now()).inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());

    // No screenshots while taking the quiz.
    SecureScreen.enable();
  }

  @override
  void dispose() {
    _timer?.cancel();
    SecureScreen.disable();
    super.dispose();
  }

  void _tick() {
    if (!mounted || _done) return;
    final left = _endsAt!.difference(DateTime.now()).inSeconds;
    if (left <= 0) {
      setState(() => _remaining = 0);
      _finish(timedOut: true);
    } else {
      setState(() => _remaining = left);
    }
  }

  /// Submits the answers; the store calculates the grade.
  void _finish({bool timedOut = false}) {
    if (_done) return;
    _done = true;
    _timer?.cancel();

    // Close a confirmation dialog that may still be open.
    if (_dialogOpen && mounted) Navigator.of(context).pop();

    final error = store.submitQuiz(
      widget.course,
      quiz,
      widget.me,
      _answers,
      timedOut: timedOut,
    );
    if (!mounted) return;

    final attempt = quiz.attempts[widget.me.id];
    if (attempt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Could not submit the quiz.')),
      );
      Navigator.pop(context);
      return;
    }
    setState(() => _attempt = attempt);
  }

  Future<bool> _confirm(String title, String message, String action) async {
    _dialogOpen = true;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    return ok == true;
  }

  Future<void> _submitPressed() async {
    final unanswered = _questions.length - _answers.length;
    final ok = await _confirm(
      'Submit your quiz?',
      unanswered > 0
          ? 'You left $unanswered question(s) unanswered. '
          'You cannot change your answers after you submit.'
          : 'You cannot change your answers after you submit.',
      'Submit',
    );
    if (ok) _finish();
  }

  Future<void> _leavePressed() async {
    final ok = await _confirm(
      'Leave the quiz?',
      'Your quiz will be submitted now with the answers you gave so far. '
          'You can only take it once.',
      'Submit and leave',
    );
    if (ok) _finish();
  }

  String get _clock {
    final h = _remaining ~/ 3600;
    final m = ((_remaining % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  /// Show the clock when there is a time limit, or when the due date is near.
  bool get _showClock => quiz.timeLimitMinutes != null || _remaining <= 6 * 3600;

  @override
  Widget build(BuildContext context) {
    // After finishing, this screen shows the result.
    final attempt = _attempt;
    if (attempt != null) {
      return QuizResultScreen(
        quiz: quiz,
        attempt: attempt,
        student: widget.me,
        showCorrect: quiz.showAnswers,
      );
    }

    final theme = Theme.of(context);
    final lowTime = _remaining <= 60;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leavePressed();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(quiz.title),
          actions: [
            if (_showClock)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Chip(
                    avatar: Icon(Icons.timer_outlined,
                        size: 18, color: lowTime ? Colors.red : null),
                    label: Text(
                      _clock,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: lowTime ? Colors.red : null,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: _questions.length,
          itemBuilder: (_, i) => _questionCard(i),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Text('Answered ${_answers.length} / ${_questions.length}',
                    style: theme.textTheme.titleSmall),
                const Spacer(),
                FilledButton.icon(
                  icon: const Icon(Icons.send),
                  label: const Text('Submit'),
                  onPressed: _submitPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _questionCard(int position) {
    final theme = Theme.of(context);
    final q = _questions[position];
    final order = _choiceOrder[q.id]!;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Question ${position + 1} of ${_questions.length}',
                style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(q.text,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            for (final originalIndex in order)
              _choiceTile(q, originalIndex),
          ],
        ),
      ),
    );
  }

  Widget _choiceTile(QuizQuestion q, int originalIndex) {
    final selected = _answers[q.id] == originalIndex;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _answers[q.id] = originalIndex),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: selected ? scheme.primary : null,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(q.choices[originalIndex])),
            ],
          ),
        ),
      ),
    );
  }
}