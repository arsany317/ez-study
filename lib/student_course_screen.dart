import 'package:flutter/material.dart';
import 'data_store.dart';
import 'file_helpers.dart';
import 'student_assignment_screen.dart';
import 'quiz_result_screen.dart';
import 'quiz_take_screen.dart';
import 'study_tools_bar.dart';

class StudentCourseScreen extends StatelessWidget {
  final Course course;
  final Student me;
  const StudentCourseScreen({super.key, required this.course, required this.me});

  /// Opens a material and records that this student studied it.
  Future<void> _openMaterial(BuildContext context, StudyMaterial m) async {
    if (!m.hasContent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your professor has not attached anything yet.')),
      );
      return;
    }
    store.markViewed(course, m, me);
    if (m.hasFile) {
      await openLocalFile(context, m.filePath);
    } else {
      await openWebLink(context, m.link);
    }
  }

  Widget _materialsTab(BuildContext context) {
    final items = course.materials;
    if (items.isEmpty) {
      return const Center(child: Text('No materials yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final m = items[i];
        final studied = m.viewedBy.contains(me.id);
        return Card(
          child: ListTile(
            leading: Icon(m.kind.icon, color: m.kind.color, size: 32),
            title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${m.kind.label}  •  ${fmtDate(m.addedAt)}'),
            trailing: studied
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.chevron_right),
            onTap: () => _openMaterial(context, m),
          ),
        );
      },
    );
  }

  Widget _assignmentsTab(BuildContext context) {
    final items = course.assignments;
    if (items.isEmpty) {
      return const Center(child: Text('No assignments yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final a = items[i];
        final sub = a.submissions[me.id];

        Widget status;
        if (sub == null) {
          status = a.isPastDue
              ? tagChip('Missing', Colors.red)
              : tagChip('To do', Colors.orange);
        } else if (sub.isGraded) {
          status = tagChip('${fmtGrade(sub.grade!)} / ${fmtGrade(a.maxGrade)}', Colors.green);
        } else {
          status = tagChip('Submitted', Colors.blue);
        }

        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.assignment)),
            title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('Due ${fmtDate(a.dueDate)}  •  Max ${fmtGrade(a.maxGrade)}'),
            trailing: status,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StudentAssignmentScreen(course: course, assignment: a, me: me),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _startQuiz(BuildContext context, Quiz quiz) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.quiz, size: 36),
        title: Text(quiz.title),
        content: Text(
          '${quiz.questions.length} question(s)  •  ${quiz.timeLabel}\n'
              'Due ${fmtDateTime(quiz.dueDate)}\n\n'
              'You can only take this quiz once. '
              '${quiz.timeLimitMinutes == null ? "" : "The timer starts now and the quiz is submitted automatically when time runs out. "}'
              'Screenshots and screen recording are disabled during the quiz. '
              'The system will give you your grade as soon as you finish.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Start quiz'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizTakeScreen(course: course, quiz: quiz, me: me),
        ),
      );
    }
  }

  Widget _quizzesTab(BuildContext context) {
    // Students only see published quizzes that have questions.
    final items = course.quizzes.where((q) => q.published && q.isReady).toList();
    if (items.isEmpty) {
      return const Center(child: Text('No quizzes yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final q = items[i];
        final attempt = q.attempts[me.id];

        Widget status;
        if (attempt == null) {
          status = q.isClosed ? tagChip('Closed', Colors.red) : tagChip('Start', Colors.indigo);
        } else {
          final color = attempt.percent >= 75
              ? Colors.green
              : attempt.percent >= 50
              ? Colors.orange
              : Colors.red;
          status = tagChip('${attempt.score} / ${attempt.total}', color);
        }

        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.quiz)),
            title: Text(q.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            isThreeLine: true,
            subtitle: Text(
              '${q.questions.length} question(s)  •  ${q.timeLabel}\n'
                  'Due ${fmtDateTime(q.dueDate)}',
            ),
            trailing: status,
            onTap: () {
              if (attempt == null) {
                if (q.isClosed) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('This quiz is closed. The due date has passed.')),
                  );
                  return;
                }
                _startQuiz(context, q);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuizResultScreen(
                      quiz: q,
                      attempt: attempt,
                      student: me,
                      showCorrect: q.showAnswers,
                    ),
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // The student can no longer see this course (for example he passed it).
          if (!course.students.any((s) => s.id == me.id)) {
            return const Scaffold(body: Center(child: Text('You are no longer in this course.')));
          }
          return Scaffold(
            appBar: AppBar(
              title: Text(course.title),
              bottom: TabBar(
                tabs: [
                  Tab(
                    icon: const Icon(Icons.folder_open),
                    text: 'Materials (${course.materials.length})',
                  ),
                  Tab(
                    icon: const Icon(Icons.assignment),
                    text: 'Assignments (${course.assignments.length})',
                  ),
                  Tab(
                    icon: const Icon(Icons.quiz),
                    text: 'Quizzes (${course.quizzes.where((q) => q.published && q.isReady).length})',
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _materialsTab(context),
                _assignmentsTab(context),
                _quizzesTab(context),
              ],
            ),
            bottomNavigationBar: const StudyToolsBar(),
          );
        },
      ),
    );
  }
}
