import 'package:flutter/material.dart';
import 'data_store.dart';

/// Create a new assignment, or edit one (when [assignment] is not null).
class AssignmentFormSheet extends StatefulWidget {
  final Course course;
  final Assignment? assignment;
  const AssignmentFormSheet({super.key, required this.course, this.assignment});

  @override
  State<AssignmentFormSheet> createState() => _AssignmentFormSheetState();
}

class _AssignmentFormSheetState extends State<AssignmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _maxGrade = TextEditingController(text: '10');
  late DateTime _due;

  bool get _editing => widget.assignment != null;

  /// A max grade can not be lower than a grade that was already given.
  double get _highestGiven {
    var highest = 0.0;
    for (final s in widget.assignment?.submissions.values ?? <Submission>[]) {
      if (s.grade != null && s.grade! > highest) highest = s.grade!;
    }
    return highest;
  }

  @override
  void initState() {
    super.initState();
    final a = widget.assignment;
    if (a != null) {
      _title.text = a.title;
      _description.text = a.description;
      _maxGrade.text = fmtGrade(a.maxGrade);
      _due = a.dueDate;
    } else {
      final d = DateTime.now().add(const Duration(days: 7));
      _due = DateTime(d.year, d.month, d.day, 23, 59);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _maxGrade.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) {
      // The deadline is the end of the chosen day.
      setState(() => _due = DateTime(picked.year, picked.month, picked.day, 23, 59));
    }
  }

  double _parseGrade(String t) => double.tryParse(t.trim().replaceAll(',', '.')) ?? -1;

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final title = _title.text.trim();
    final description = _description.text.trim();
    final max = _parseGrade(_maxGrade.text);

    if (_editing) {
      store.updateAssignment(widget.assignment!,
          title: title, description: description, dueDate: _due, maxGrade: max);
    } else {
      store.addAssignment(widget.course,
          title: title, description: description, dueDate: _due, maxGrade: max);
    }
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text(_editing ? 'Assignment updated' : 'Assignment created')),
    );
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
              Text(_editing ? 'Edit assignment' : 'New assignment',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Assignment 2: Linked Lists',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Instructions',
                  hintText: 'What should the students do?',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                      icon: const Icon(Icons.event),
                      label: Text('Due: ${fmtDate(_due)}'),
                      onPressed: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 130,
                    child: TextFormField(
                      controller: _maxGrade,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Max grade',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final g = _parseGrade(v ?? '');
                        if (g <= 0) return 'Enter a number';
                        if (g > 1000) return 'Too big';
                        if (g < _highestGiven) {
                          return 'At least ${fmtGrade(_highestGiven)}';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}