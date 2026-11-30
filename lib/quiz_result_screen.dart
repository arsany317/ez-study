import 'package:flutter/material.dart';
import 'data_store.dart';
import 'file_helpers.dart';
import 'secure_screen.dart';

/// The grade of a finished quiz, with an answer-by-answer review.
/// Used by the student (after finishing) and by the professor (per student).
class QuizResultScreen extends StatelessWidget {
  final Quiz quiz;
  final QuizAttempt attempt;
  final Student student;
  final bool showCorrect; // show the right answers in the review
  final bool forProfessor;

  const QuizResultScreen({
    super.key,
    required this.quiz,
    required this.attempt,
    required this.student,
    required this.showCorrect,
    this.forProfessor = false,
  });

  Color get _gradeColor {
    final p = attempt.percent;
    if (p >= 75) return Colors.green;
    if (p >= 50) return Colors.orange;
    return Colors.red;
  }

  String get _message {
    final p = attempt.percent;
    if (p >= 90) return 'Excellent work!';
    if (p >= 75) return 'Very good!';
    if (p >= 50) return 'Good, keep practicing.';
    return 'You need to study this topic again.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final page = Scaffold(
      appBar: AppBar(title: Text(forProfessor ? student.name : 'Quiz result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- The grade
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(quiz.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 140,
                          height: 140,
                          child: CircularProgressIndicator(
                            value: attempt.percent / 100,
                            strokeWidth: 12,
                            color: _gradeColor,
                            backgroundColor: _gradeColor.withAlpha(40),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${attempt.score} / ${attempt.total}',
                              style: theme.textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(fmtPercent(attempt.percent), style: theme.textTheme.titleMedium),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!forProfessor)
                    Text(_message,
                        style: theme.textTheme.titleMedium?.copyWith(color: _gradeColor)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      tagChip(fmtDateTime(attempt.submittedAt), Colors.indigo),
                      if (attempt.timedOut) tagChip('Time ran out', Colors.red),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ---- The review
          if (!showCorrect)
            const Card(
              child: ListTile(
                leading: Icon(Icons.visibility_off_outlined),
                title: Text('The correct answers are hidden'),
                subtitle: Text('Your professor chose not to show them.'),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Text('Review', style: theme.textTheme.titleMedium),
            ),
            for (var i = 0; i < quiz.questions.length; i++) _questionReview(context, i),
          ],
        ],
      ),
    );
    // Students can not take screenshots of the result and the correct answers.
    return forProfessor ? page : SecureScreenGuard(child: page);
  }

  Widget _questionReview(BuildContext context, int index) {
    final theme = Theme.of(context);
    final q = quiz.questions[index];
    final picked = attempt.answers[q.id];
    final correct = picked == q.correctIndex;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(correct ? Icons.check_circle : Icons.cancel,
                    color: correct ? Colors.green : Colors.red),
                const SizedBox(width: 8),
                Text('Question ${index + 1}', style: theme.textTheme.titleSmall),
                const Spacer(),
                if (picked == null) tagChip('No answer', Colors.grey),
              ],
            ),
            const SizedBox(height: 8),
            Text(q.text, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (var j = 0; j < q.choices.length; j++) _choiceRow(q, j, picked),
          ],
        ),
      ),
    );
  }

  Widget _choiceRow(QuizQuestion q, int j, int? picked) {
    final isCorrect = j == q.correctIndex;
    final isPicked = picked == j;

    IconData icon = Icons.radio_button_unchecked;
    Color? color;
    if (isCorrect) {
      icon = Icons.check_circle;
      color = Colors.green;
    } else if (isPicked) {
      icon = Icons.cancel;
      color = Colors.red;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              q.choices[j],
              style: TextStyle(
                color: color,
                fontWeight: (isCorrect || isPicked) ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          if (isPicked) Text(' your answer', style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}