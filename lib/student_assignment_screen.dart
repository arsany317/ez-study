import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'data_store.dart';
import 'file_helpers.dart';
import 'secure_screen.dart';

/// Student: read the assignment, upload a solution (PDF, JPG, PNG or DOCX)
/// and see the grade and feedback.
class StudentAssignmentScreen extends StatefulWidget {
  final Course course;
  final Assignment assignment;
  final Student me;
  const StudentAssignmentScreen({
    super.key,
    required this.course,
    required this.assignment,
    required this.me,
  });

  @override
  State<StudentAssignmentScreen> createState() => _StudentAssignmentScreenState();
}

class _StudentAssignmentScreenState extends State<StudentAssignmentScreen> {
  bool _busy = false;

  Assignment get a => widget.assignment;

  @override
  void initState() {
    super.initState();
    SecureScreen.enable(); // no screenshots of the assignment
  }

  @override
  void dispose() {
    SecureScreen.disable();
    super.dispose();
  }

  Future<void> _pickAndSubmit() async {
    final messenger = ScaffoldMessenger.of(context);

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: submissionExtensions,
    );
    if (result == null || result.files.isEmpty) return;

    final f = result.files.first;
    if (f.path == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not read this file.')));
      return;
    }
    if (f.size > maxSubmissionBytes) {
      messenger.showSnackBar(
        const SnackBar(content: Text('The file is too big. The maximum is 20 MB.')),
      );
      return;
    }

    setState(() => _busy = true);

    // A fingerprint of the file content, used to detect copied files.
    String hash;
    try {
      hash = (await sha256.bind(File(f.path!).openRead()).first).toString();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(const SnackBar(content: Text('Could not read this file.')));
      return;
    }

    await Future.delayed(const Duration(milliseconds: 600)); // fake upload
    final error = store.submitSolution(
      widget.course,
      a,
      widget.me,
      fileName: f.name,
      filePath: f.path!,
      fileSize: f.size,
      fileHash: hash,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Your solution was submitted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!widget.course.assignments.contains(a)) {
          return const Scaffold(body: Center(child: Text('This assignment was deleted.')));
        }

        final theme = Theme.of(context);
        final sub = a.submissions[widget.me.id];
        final graded = sub?.isGraded ?? false;

        return Scaffold(
          appBar: AppBar(title: const Text('Assignment')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: theme.colorScheme.outline),
                    const SizedBox(width: 6),
                    Text(
                      'Screenshots are disabled on this screen',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ],
                ),
              ),
              // ---- The assignment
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

              // ---- The grade
              if (graded)
                Card(
                  color: Colors.green.withAlpha(30),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 32),
                            const SizedBox(width: 12),
                            Text(
                              'Your grade: ${fmtGrade(sub!.grade!)} / ${fmtGrade(a.maxGrade)}',
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        if (sub!.feedback.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text('Professor feedback', style: theme.textTheme.titleSmall),
                          const SizedBox(height: 4),
                          Text(sub.feedback),
                        ],
                      ],
                    ),
                  ),
                ),

              // ---- My solution
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('My solution', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),

                      if (sub == null) ...[
                        Text(
                          a.isPastDue
                              ? 'The deadline has passed. If you submit now, your solution will be marked as late.'
                              : 'You have not submitted a solution yet.',
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Icon(fileIconFor(sub.fileName),
                                color: fileColorFor(sub.fileName), size: 36),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(sub.fileName,
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text(
                                    '${formatSize(sub.fileSize)}  •  ${fmtDateTime(sub.submittedAt)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (a.isLate(sub)) tagChip('Late', Colors.red),
                          ],
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open my file'),
                          onPressed: () => openLocalFile(context, sub.filePath),
                        ),
                      ],

                      const SizedBox(height: 12),
                      if (graded)
                        Text(
                          'Your solution was graded, so it can no longer be changed.',
                          style: theme.textTheme.bodySmall,
                        )
                      else
                        FilledButton.icon(
                          icon: _busy
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                              : Icon(sub == null ? Icons.upload_file : Icons.swap_horiz),
                          label: Text(sub == null ? 'Upload solution' : 'Replace my solution'),
                          onPressed: _busy ? null : _pickAndSubmit,
                        ),
                      if (!graded) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Accepted: PDF, JPG, PNG or DOCX (max 20 MB).\n'
                              'Submit your own work. Identical files from different students are detected.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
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