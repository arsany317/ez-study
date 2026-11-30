import 'package:flutter/material.dart';
import 'data_store.dart';

/// Professor: write a question, add the choices, and mark the correct one.
class QuestionEditorScreen extends StatefulWidget {
  final Quiz quiz;
  final QuizQuestion? question; // null = new question
  const QuestionEditorScreen({super.key, required this.quiz, this.question});

  @override
  State<QuestionEditorScreen> createState() => _QuestionEditorScreenState();
}

class _QuestionEditorScreenState extends State<QuestionEditorScreen> {
  static const _minChoices = 2;
  static const _maxChoices = 6;

  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();
  final List<TextEditingController> _choices = [];
  int? _correct;
  String? _correctError;

  bool get _editing => widget.question != null;

  @override
  void initState() {
    super.initState();
    final q = widget.question;
    if (q != null) {
      _text.text = q.text;
      for (final c in q.choices) {
        _choices.add(TextEditingController(text: c));
      }
      _correct = q.correctIndex;
    } else {
      for (var i = 0; i < 4; i++) {
        _choices.add(TextEditingController());
      }
    }
  }

  @override
  void dispose() {
    _text.dispose();
    for (final c in _choices) {
      c.dispose();
    }
    super.dispose();
  }

  void _addChoice() {
    if (_choices.length >= _maxChoices) return;
    setState(() => _choices.add(TextEditingController()));
  }

  void _removeChoice(int i) {
    if (_choices.length <= _minChoices) return;
    setState(() {
      _choices.removeAt(i).dispose();
      if (_correct == i) {
        _correct = null;
      } else if (_correct != null && _correct! > i) {
        _correct = _correct! - 1;
      }
    });
  }

  void _save() {
    final valid = _formKey.currentState!.validate();
    if (_correct == null) {
      setState(() => _correctError = 'Tap the circle next to the correct answer');
    } else if (_correctError != null) {
      setState(() => _correctError = null);
    }
    if (!valid || _correct == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final text = _text.text.trim();
    final choices = _choices.map((c) => c.text.trim()).toList();

    if (_editing) {
      store.updateQuestion(widget.question!,
          text: text, choices: choices, correctIndex: _correct!);
    } else {
      store.addQuestion(widget.quiz, text: text, choices: choices, correctIndex: _correct!);
    }
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text(_editing ? 'Question updated' : 'Question added')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit question' : 'New question')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _text,
                minLines: 2,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Question',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Write the question' : null,
              ),
              const SizedBox(height: 24),
              Text('Choices', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Write the choices, then tap the circle next to the correct one.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),

              for (var i = 0; i < _choices.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        tooltip: 'Mark as correct',
                        padding: const EdgeInsets.only(top: 12),
                        icon: Icon(
                          _correct == i ? Icons.check_circle : Icons.radio_button_unchecked,
                          color: _correct == i ? Colors.green : null,
                          size: 30,
                        ),
                        onPressed: () => setState(() {
                          _correct = i;
                          _correctError = null;
                        }),
                      ),
                      Expanded(
                        child: TextFormField(
                          controller: _choices[i],
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            labelText: 'Choice ${String.fromCharCode(65 + i)}',
                            border: const OutlineInputBorder(),
                            enabledBorder: _correct == i
                                ? const OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.green, width: 2),
                            )
                                : null,
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim().toLowerCase();
                            if (t.isEmpty) return 'Write this choice';
                            final same = _choices
                                .where((c) => c.text.trim().toLowerCase() == t)
                                .length;
                            return same > 1 ? 'Two choices are the same' : null;
                          },
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove choice',
                        padding: const EdgeInsets.only(top: 12),
                        icon: const Icon(Icons.close),
                        onPressed: _choices.length > _minChoices ? () => _removeChoice(i) : null,
                      ),
                    ],
                  ),
                ),

              if (_correctError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_correctError!, style: TextStyle(color: theme.colorScheme.error)),
                ),

              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(_choices.length >= _maxChoices
                      ? 'Maximum $_maxChoices choices'
                      : 'Add a choice'),
                  onPressed: _choices.length >= _maxChoices ? null : _addChoice,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _save,
                  child: Text(_editing ? 'Save question' : 'Add question'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}