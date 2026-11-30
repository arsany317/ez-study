import 'package:flutter/material.dart';
import 'data_store.dart';
import 'file_helpers.dart';
import 'quiz_form_sheet.dart';
import 'question_editor_screen.dart';
import 'quiz_result_screen.dart';

/// Professor: write the questions, publish the quiz, and see the grades.
class QuizScreen extends StatelessWidget {
  final Course course;
  final Quiz quiz;
  const QuizScreen({super.key, required this.course, required this.quiz});

  Future<void> _deleteQuiz(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete quiz?'),
        content: Text('"${quiz.title}", its questions and all the students\' grades will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      store.deleteQuiz(course, quiz);
      Navigator.pop(context);
    }
  }

  Future<void> _deleteQuestion(BuildContext context, QuizQuestion q) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete question?'),
        content: Text('"${q.text}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      store.deleteQuestion(quiz, q);
      // A quiz without questions can not stay published.
      if (!quiz.isReady && quiz.published) store.setPublished(quiz, false);
    }
  }

  void _openEditor(BuildContext context, [QuizQuestion? question]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionEditorScreen(quiz: quiz, question: question),
      ),
    );
  }

  // ------------------------------------------------------------ Questions tab

  Widget _questionsTab(BuildContext context) {
    final theme = Theme.of(context);
    final locked = quiz.hasAttempts;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Published'),
                subtitle: Text(
                  quiz.published
                      ? 'Students can take this quiz now'
                      : 'Students can not see this quiz yet',
                ),
                value: quiz.published,
                onChanged: (v) {
                  if (v && !quiz.isReady) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Add at least one question first.')),
                    );
                    return;
                  }
                  store.setPublished(quiz, v);
                },
              ),
              ListTile(
                leading: const Icon(Icons.event),
                title: Text('Due ${fmtDateTime(quiz.dueDate)}'),
                trailing: quiz.isClosed ? tagChip('Closed', Colors.red) : null,
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text(quiz.timeLabel),
                subtitle: Text(quiz.showAnswers
                    ? 'Students see the correct answers after finishing'
                    : 'Correct answers are hidden from students'),
              ),
            ],
          ),
        ),
        if (locked)
          Card(
            color: Colors.orange.withAlpha(30),
            child: const ListTile(
              leading: Icon(Icons.lock_outline, color: Colors.orange),
              title: Text('Questions are locked'),
              subtitle: Text(
                'Students already took this quiz, so the questions can no longer be changed.',
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.add),
              label: const Text('Add a question'),
              onPressed: () => _openEditor(context),
            ),
          ),
        if (quiz.questions.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No questions yet.')),
          ),
        for (var i = 0; i < quiz.questions.length; i++)
          _questionCard(context, theme, i, locked),
      ],
    );
  }

  Widget _questionCard(BuildContext context, ThemeData theme, int index, bool locked) {
    final q = quiz.questions[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Question ${index + 1}', style: theme.textTheme.titleSmall),
                const Spacer(),
                if (!locked)
                  PopupMenuButton<String>(
                    onSelected: (v) =>
                    v == 'edit' ? _openEditor(context, q) : _deleteQuestion(context, q),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(q.text, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 8),
            for (var j = 0; j < q.choices.length; j++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      j == q.correctIndex ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: j == q.correctIndex ? Colors.green : null,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(
                          q.choices[j],
                          style: TextStyle(
                            color: j == q.correctIndex ? Colors.green : null,
                            fontWeight:
                            j == q.correctIndex ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------- Results tab

  Widget _resultsTab(BuildContext context) {
    final theme = Theme.of(context);
    final students = [...course.students]..sort((a, b) => a.name.compareTo(b.name));
    final taken = course.quizTakenCount(quiz);

    final attempts = [
      for (final s in students)
        if (quiz.attempts[s.id] != null) quiz.attempts[s.id]!,
    ];
    final averagePercent = attempts.isEmpty
        ? null
        : attempts.map((a) => a.percent).reduce((x, y) => x + y) / attempts.length;

    if (students.isEmpty) {
      return const Center(child: Text('No students are enrolled in this course yet.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                _stat(theme, '$taken / ${students.length}', 'Finished'),
                _stat(theme, averagePercent == null ? '-' : fmtPercent(averagePercent),
                    'Average'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        for (final s in students) _studentTile(context, s),
      ],
    );
  }

  Widget _stat(ThemeData theme, String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    ),
  );

  Widget _studentTile(BuildContext context, Student s) {
    final attempt = quiz.attempts[s.id];

    Widget trailing;
    String subtitle;
    if (attempt == null) {
      subtitle = quiz.isClosed ? 'Did not take the quiz' : 'Has not taken the quiz';
      trailing = quiz.isClosed ? tagChip('Missed', Colors.red) : tagChip('Not taken', Colors.grey);
    } else {
      final color = attempt.percent >= 75
          ? Colors.green
          : attempt.percent >= 50
          ? Colors.orange
          : Colors.red;
      subtitle = fmtDateTime(attempt.submittedAt);
      trailing = tagChip('${attempt.score} / ${attempt.total}  (${fmtPercent(attempt.percent)})', color);
    }

    return Card(
      child: ListTile(
        enabled: attempt != null,
        leading: CircleAvatar(child: Text(s.initials)),
        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(subtitle),
            if (attempt != null && attempt.timedOut) tagChip('Time ran out', Colors.red),
          ],
        ),
        trailing: trailing,
        onTap: attempt == null
            ? null
            : () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuizResultScreen(
              quiz: quiz,
              attempt: attempt,
              student: s,
              showCorrect: true,
              forProfessor: true,
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // The quiz was deleted.
          if (!course.quizzes.contains(quiz)) {
            return const Scaffold(body: SizedBox.shrink());
          }
          return Scaffold(
            appBar: AppBar(
              title: Text(quiz.title),
              actions: [
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.tune),
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => QuizFormSheet(course: course, quiz: quiz),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteQuiz(context),
                ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(
                    icon: const Icon(Icons.quiz_outlined),
                    text: 'Questions (${quiz.questions.length})',
                  ),
                  Tab(
                    icon: const Icon(Icons.grading),
                    text: 'Results (${course.quizTakenCount(quiz)})',
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _questionsTab(context),
                _resultsTab(context),
              ],
            ),
          );
        },
      ),
    );
  }
}