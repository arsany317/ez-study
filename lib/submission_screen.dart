import 'dart:io';
import 'package:flutter/material.dart';
import 'data_store.dart';
import 'file_helpers.dart';

/// Professor: read one student's solution and give a grade.
class SubmissionScreen extends StatefulWidget {
  final Course course;
  final Assignment assignment;
  final Student student;
  const SubmissionScreen({
    super.key,
    required this.course,
    required this.assignment,
    required this.student,
  });

  @override
  State<SubmissionScreen> createState() => _SubmissionScreenState();
}

class _SubmissionScreenState extends State<SubmissionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _grade = TextEditingController();
  final _feedback = TextEditingController();

  Assignment get a => widget.assignment;
  Submission? get sub => a.submissions[widget.student.id];

  @override
  void initState() {
    super.initState();
    final s = sub;
    if (s != null && s.isGraded) {
      _grade.text = fmtGrade(s.grade!);
      _feedback.text = s.feedback;
    }
  }

  @override
  void dispose() {
    _grade.dispose();
    _feedback.dispose();
    super.dispose();
  }

  double _parse(String t) => double.tryParse(t.trim().replaceAll(',', '.')) ?? -1;

  void _save() {
    final s = sub;
    if (s == null || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    store.gradeSubmission(s, _parse(_grade.text), _feedback.text.trim());
    FocusScope.of(context).unfocus();
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text('Grade saved for ${widget.student.name}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = sub;
        final theme = Theme.of(context);

        if (s == null) {
          return Scaffold(
            appBar: AppBar(title: Text(widget.student.name)),
            body: const Center(child: Text('This student has not submitted a solution.')),
          );
        }

        final isLateSubmission = a.isLate(s);
        final isImage = isImageName(s.fileName);
        final fileExists = s.filePath.isNotEmpty && File(s.filePath).existsSync();

        return Scaffold(
          appBar: AppBar(title: Text(widget.student.name)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ---- Who and when
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(widget.student.initials)),
                  title: Text(widget.student.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${widget.student.gradeLabel}\n'
                        'Submitted ${fmtDateTime(s.submittedAt)}',
                  ),
                  isThreeLine: true,
                  trailing: isLateSubmission ? tagChip('Late', Colors.red) : tagChip('On time', Colors.green),
                ),
              ),

              // ---- Warning: someone tried to upload this same file
              for (final alert in a.alerts.where((x) => x.originalStudentId == widget.student.id))
                Card(
                  color: Colors.orange.withAlpha(30),
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber, color: Colors.orange),
                    title: Text(
                      '${store.studentById(alert.attemptStudentId)?.name ?? "Another student"} '
                          'tried to upload this same file',
                    ),
                    subtitle: Text(fmtDateTime(alert.time)),
                  ),
                ),

              // ---- The solution (read it here)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Solution', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(fileIconFor(s.fileName), color: fileColorFor(s.fileName), size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.fileName,
                                    style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(formatSize(s.fileSize), style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Photos are shown right here.
                      if (isImage && fileExists) ...[
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () => openLocalFile(context, s.filePath),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 360),
                              child: Image.file(
                                File(s.filePath),
                                fit: BoxFit.contain,
                                width: double.infinity,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.open_in_new),
                        label: Text(isImage ? 'Open full size' : 'Open and read'),
                        onPressed: () => openLocalFile(context, s.filePath),
                      ),
                    ],
                  ),
                ),
              ),

              // ---- Current grade (if any)
              if (s.isGraded)
                Card(
                  color: Colors.green.withAlpha(30),
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: Colors.green),
                    title: Text('Graded: ${fmtGrade(s.grade!)} / ${fmtGrade(a.maxGrade)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('On ${fmtDateTime(s.gradedAt!)}'),
                  ),
                ),

              // ---- Give a grade
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(s.isGraded ? 'Change the grade' : 'Give a grade',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _grade,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Grade',
                            suffixText: '/ ${fmtGrade(a.maxGrade)}',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final g = _parse(v ?? '');
                            if (v == null || v.trim().isEmpty) return 'Enter a grade';
                            if (g < 0) return 'Enter a valid number';
                            if (g > a.maxGrade) {
                              return 'The maximum is ${fmtGrade(a.maxGrade)}';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _feedback,
                          minLines: 3,
                          maxLines: 6,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Feedback for the student (optional)',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _save,
                          child: Text(s.isGraded ? 'Update grade' : 'Save grade'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
