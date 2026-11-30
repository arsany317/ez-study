import 'package:flutter/material.dart';
import 'data_store.dart';
import 'file_helpers.dart';
import 'assignment_form_sheet.dart';
import 'submission_screen.dart';

enum _Filter { all, toGrade, missing }

/// Professor: the assignment, and who submitted a solution.
class AssignmentScreen extends StatefulWidget {
  final Course course;
  final Assignment assignment;
  const AssignmentScreen({super.key, required this.course, required this.assignment});

  @override
  State<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends State<AssignmentScreen> {
  _Filter _filter = _Filter.all;

  Course get course => widget.course;
  Assignment get a => widget.assignment;

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete assignment?'),
        content: Text('"${a.title}" and all submitted solutions and grades will be deleted.'),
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
    if (ok == true && mounted) {
      store.deleteAssignment(course, a);
      Navigator.pop(context);
    }
  }

  void _edit() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AssignmentFormSheet(course: course, assignment: a),
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // The assignment was deleted.
        if (!course.assignments.contains(a)) {
          return const Scaffold(body: SizedBox.shrink());
        }

        final theme = Theme.of(context);
        final students = [...course.students]..sort((x, y) => x.name.compareTo(y.name));
        final submitted = course.submittedCount(a);
        final graded = course.gradedCount(a);

        final grades = [
          for (final s in students)
            if (a.submissions[s.id]?.grade != null) a.submissions[s.id]!.grade!,
        ];
        final average = grades.isEmpty ? null : grades.reduce((x, y) => x + y) / grades.length;

        final shown = students.where((s) {
          final sub = a.submissions[s.id];
          switch (_filter) {
            case _Filter.all:
              return true;
            case _Filter.toGrade:
              return sub != null && !sub.isGraded;
            case _Filter.missing:
              return sub == null;
          }
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Assignment'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _edit,
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ---- Details
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.title,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          tagChip('Due ${fmtDate(a.dueDate)}',
                              a.isPastDue ? Colors.red : Colors.indigo),
                          if (a.isPastDue) tagChip('Past due', Colors.red),
                          tagChip('Max ${fmtGrade(a.maxGrade)}', Colors.teal),
                        ],
                      ),
                      if (a.description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(a.description),
                      ],
                    ],
                  ),
                ),
              ),

              // ---- Numbers
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      _stat('$submitted / ${students.length}', 'Submitted'),
                      _stat('$graded / $submitted', 'Graded'),
                      _stat(
                        average == null ? '-' : '${fmtGrade(double.parse(average.toStringAsFixed(1)))} / ${fmtGrade(a.maxGrade)}',
                        'Average',
                      ),
                    ],
                  ),
                ),
              ),

              // ---- Possible cheating
              if (a.alerts.isNotEmpty)
                Card(
                  color: Colors.red.withAlpha(25),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.warning_amber, color: Colors.red, size: 32),
                          title: Text('Possible cheating (${a.alerts.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: const Text(
                            'These students tried to upload a file identical to another student\'s.',
                          ),
                        ),
                        for (final alert in a.alerts)
                          ListTile(
                            dense: true,
                            title: Text(
                              '${store.studentById(alert.attemptStudentId)?.name ?? "A student"} '
                                  'uploaded the same file as '
                                  '${store.studentById(alert.originalStudentId)?.name ?? "another student"}',
                            ),
                            subtitle: Text('${alert.fileName}  •  ${fmtDateTime(alert.time)}'),
                            trailing: TextButton(
                              onPressed: () => store.dismissAlert(a, alert),
                              child: const Text('Dismiss'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

              // ---- Filter
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _filter == _Filter.all,
                      onSelected: (_) => setState(() => _filter = _Filter.all),
                    ),
                    ChoiceChip(
                      label: Text('To grade (${submitted - graded})'),
                      selected: _filter == _Filter.toGrade,
                      onSelected: (_) => setState(() => _filter = _Filter.toGrade),
                    ),
                    ChoiceChip(
                      label: Text('Not submitted (${students.length - submitted})'),
                      selected: _filter == _Filter.missing,
                      onSelected: (_) => setState(() => _filter = _Filter.missing),
                    ),
                  ],
                ),
              ),

              // ---- Students
              if (students.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No students are enrolled in this course yet.')),
                )
              else if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('Nobody in this list.')),
                )
              else
                for (final s in shown) _studentTile(s),
            ],
          ),
        );
      },
    );
  }

  Widget _studentTile(Student s) {
    final sub = a.submissions[s.id];

    Widget trailing;
    String subtitle;
    if (sub == null) {
      subtitle = 'Not submitted';
      trailing = tagChip('Missing', Colors.grey);
    } else {
      subtitle = 'Submitted ${fmtDateTime(sub.submittedAt)}';
      trailing = sub.isGraded
          ? tagChip('${fmtGrade(sub.grade!)} / ${fmtGrade(a.maxGrade)}', Colors.green)
          : tagChip('To grade', Colors.orange);
    }

    return Card(
      child: ListTile(
        enabled: sub != null,
        leading: CircleAvatar(child: Text(s.initials)),
        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(subtitle),
            if (sub != null && a.isLate(sub)) tagChip('Late', Colors.red),
            if (a.alerts.any((x) => x.attemptStudentId == s.id))
              tagChip('Duplicate attempt', Colors.red),
            if (a.alerts.any((x) => x.originalStudentId == s.id))
              tagChip('File copied', Colors.orange),
          ],
        ),
        trailing: trailing,
        onTap: sub == null
            ? null
            : () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                SubmissionScreen(course: course, assignment: a, student: s),
          ),
        ),
      ),
    );
  }
}