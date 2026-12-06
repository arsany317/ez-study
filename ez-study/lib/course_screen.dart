import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data_store.dart';
import 'add_material_sheet.dart';
import 'material_screen.dart';
import 'file_helpers.dart';
import 'assignment_form_sheet.dart';
import 'assignment_screen.dart';
import 'quiz_form_sheet.dart';
import 'quiz_screen.dart';

class CourseScreen extends StatelessWidget {
  final Course course;
  const CourseScreen({super.key, required this.course});

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Future<void> _delete(BuildContext context, StudyMaterial m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete material?'),
        content: Text('"${m.title}" will be removed for all students.'),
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
    if (ok == true) store.deleteMaterial(course, m);
  }

  Widget _materialsTab(BuildContext context) {
    final items = course.materials;
    if (items.isEmpty) {
      return const Center(child: Text('No materials yet. Tap "Add material".'));
    }
    final total = course.students.length;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final m = items[i];
        return Card(
          child: ListTile(
            leading: Icon(m.kind.icon, color: m.kind.color, size: 32),
            title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${m.kind.label}  •  ${_date(m.addedAt)}  •  '
                  '${m.hasFile ? "File attached" : m.hasLink ? "Has link" : "⚠ Empty"}\n'
                  'Studied by ${m.viewedBy.length} of $total student(s)',
            ),
            isThreeLine: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MaterialScreen(course: course, material: m),
              ),
            ),
            trailing: IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, m),
            ),
          ),
        );
      },
    );
  }

  Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withAlpha(30),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withAlpha(120)),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
    ),
  );

  void _markResult(BuildContext context, Student s, {required bool failed}) {
    final messenger = ScaffoldMessenger.of(context);
    final removed = !failed && course.isCarryOver(s);
    store.setFailed(course, s, failed);
    final text = failed
        ? '${s.name} marked as failed. He keeps access to this course.'
        : removed
        ? '${s.name} passed and was removed from this course.'
        : '${s.name} marked as passed.';
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _studentsTab(BuildContext context) {
    final students = [...course.students]..sort((a, b) => a.name.compareTo(b.name));
    if (students.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No students yet.\nShare the course code: ${course.code}',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final totalMaterials = course.materials.length;
    final carry = students.where(course.isCarryOver).length;
    final regular = students.length - carry;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.groups, size: 36),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${students.length} student(s) enrolled',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text('$regular in ${course.gradeLabel}  •  $carry carry-over'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Text(
            'Only ${course.gradeLabel} students can study this course, plus '
                'students from higher grades who failed it (carry-over).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        for (final s in students)
          Card(
            child: ListTile(
              isThreeLine: true,
              leading: CircleAvatar(child: Text(s.initials)),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s.email}\n'
                      'Studied ${course.viewedCountFor(s)} of $totalMaterials material(s)'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _tag(s.gradeLabel, Colors.indigo),
                      if (course.isCarryOver(s)) _tag('Carry-over', Colors.orange),
                      if (s.failedCourseIds.contains(course.id)) _tag('Failed', Colors.red),
                    ],
                  ),
                ],
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (v) => _markResult(context, s, failed: v == 'fail'),
                itemBuilder: (_) => s.failedCourseIds.contains(course.id)
                    ? [
                  PopupMenuItem(
                    value: 'pass',
                    child: Text(course.isCarryOver(s)
                        ? 'Mark as passed (remove from course)'
                        : 'Mark as passed'),
                  ),
                ]
                    : const [
                  PopupMenuItem(value: 'fail', child: Text('Mark as failed')),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _assignmentsTab(BuildContext context) {
    final items = course.assignments;
    if (items.isEmpty) {
      return const Center(child: Text('No assignments yet. Tap "New assignment".'));
    }
    final total = course.students.length;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final a = items[i];
        final submitted = course.submittedCount(a);
        final graded = course.gradedCount(a);
        final toGrade = submitted - graded;
        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.assignment)),
            title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            isThreeLine: true,
            subtitle: Text(
              'Due ${fmtDate(a.dueDate)}  •  Max ${fmtGrade(a.maxGrade)}\n'
                  '$submitted of $total submitted  •  $graded graded',
            ),
            trailing: (toGrade > 0 || a.alerts.isNotEmpty)
                ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (a.alerts.isNotEmpty)
                  const Icon(Icons.warning_amber, color: Colors.red),
                if (a.alerts.isNotEmpty && toGrade > 0) const SizedBox(width: 6),
                if (toGrade > 0) tagChip('$toGrade to grade', Colors.orange),
              ],
            )
                : null,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AssignmentScreen(course: course, assignment: a),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _quizzesTab(BuildContext context) {
    final items = course.quizzes;
    if (items.isEmpty) {
      return const Center(child: Text('No quizzes yet. Tap "New quiz".'));
    }
    final total = course.students.length;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final q = items[i];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.quiz)),
            title: Text(q.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            isThreeLine: true,
            subtitle: Text(
              '${q.questions.length} question(s)  •  ${q.timeLabel}  •  Due ${fmtDate(q.dueDate)}\n'
                  'Finished by ${course.quizTakenCount(q)} of $total student(s)',
            ),
            trailing: q.published
                ? tagChip('Published', Colors.green)
                : tagChip('Draft', Colors.grey),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => QuizScreen(course: course, quiz: q)),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final tabs = DefaultTabController.of(context);
          return Scaffold(
            appBar: AppBar(
              title: Text(course.title),
              actions: [
                TextButton.icon(
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(course.code),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: course.code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Course code copied')),
                    );
                  },
                ),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(icon: const Icon(Icons.folder_open), text: 'Materials (${course.materials.length})'),
                  Tab(icon: const Icon(Icons.groups), text: 'Students (${course.students.length})'),
                  Tab(icon: const Icon(Icons.assignment), text: 'Assignments (${course.assignments.length})'),
                  Tab(icon: const Icon(Icons.quiz), text: 'Quizzes (${course.quizzes.length})'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _materialsTab(context),
                _studentsTab(context),
                _assignmentsTab(context),
                _quizzesTab(context),
              ],
            ),
            // The button changes with the tab: materials / none / assignments.
            floatingActionButton: AnimatedBuilder(
              animation: tabs,
              builder: (context, _) {
                if (tabs.index == 0) {
                  return FloatingActionButton.extended(
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Add material'),
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => AddMaterialSheet(course: course),
                    ),
                  );
                }
                if (tabs.index == 2) {
                  return FloatingActionButton.extended(
                    icon: const Icon(Icons.add_task),
                    label: const Text('New assignment'),
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => AssignmentFormSheet(course: course),
                    ),
                  );
                }
                if (tabs.index == 3) {
                  return FloatingActionButton.extended(
                    icon: const Icon(Icons.add),
                    label: const Text('New quiz'),
                    onPressed: () async {
                      final quiz = await showModalBottomSheet<Quiz>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => QuizFormSheet(course: course),
                      );
                      // Go straight to adding the questions.
                      if (quiz != null && context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QuizScreen(course: course, quiz: quiz),
                          ),
                        );
                      }
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          );
        },
      ),
    );
  }
}