import 'package:flutter/material.dart';
import 'data_store.dart';

/// Create a quiz, or edit its settings (when [quiz] is not null).
/// When a quiz is created, the sheet closes with the new [Quiz] so the
/// professor can add the questions right away.
class QuizFormSheet extends StatefulWidget {
  final Course course;
  final Quiz? quiz;
  const QuizFormSheet({super.key, required this.course, this.quiz});

  @override
  State<QuizFormSheet> createState() => _QuizFormSheetState();
}

class _QuizFormSheetState extends State<QuizFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _minutes = TextEditingController();
  bool _showAnswers = true;
  late DateTime _due;

  bool get _editing => widget.quiz != null;

  @override
  void initState() {
    super.initState();
    final q = widget.quiz;
    if (q != null) {
      _title.text = q.title;
      _minutes.text = q.timeLimitMinutes?.toString() ?? '';
      _showAnswers = q.showAnswers;
      _due = q.dueDate;
    } else {
      final d = DateTime.now().add(const Duration(days: 7));
      _due = DateTime(d.year, d.month, d.day, 23, 59);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _minutes.dispose();
    super.dispose();
  }

  /// Pick the date, then the time of the deadline.
  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due),
    );
    if (time == null || !mounted) return;
    setState(() => _due = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);

    if (!_editing && _due.isBefore(DateTime.now())) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose a due date in the future.')),
      );
      return;
    }

    final title = _title.text.trim();
    final minutes = int.tryParse(_minutes.text.trim()); // empty = no time limit

    if (_editing) {
      store.updateQuiz(widget.quiz!,
          title: title,
          timeLimitMinutes: minutes,
          showAnswers: _showAnswers,
          dueDate: _due);
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Quiz updated')));
    } else {
      final quiz = store.addQuiz(widget.course,
          title: title,
          timeLimitMinutes: minutes,
          showAnswers: _showAnswers,
          dueDate: _due);
      Navigator.pop(context, quiz);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_editing ? 'Quiz settings' : 'New quiz',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Quiz 2: Linked Lists',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                icon: const Icon(Icons.event),
                label: Text('Due: ${fmtDateTime(_due)}'),
                onPressed: _pickDue,
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Text(
                  'Students can not start the quiz after this time. '
                      'A quiz in progress is submitted automatically at this time.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Time limit in minutes (optional)',
                  helperText: 'Leave empty for no time limit',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  if (n == null || n < 1 || n > 300) return 'Enter 1 to 300';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show correct answers'),
                subtitle: const Text('Students see the right answers after they finish'),
                value: _showAnswers,
                onChanged: (v) => setState(() => _showAnswers = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _save,
                child: Text(_editing ? 'Save' : 'Create and add questions'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}