import 'package:flutter/material.dart';
import 'study_tools_store.dart';

/// Sticky notes: quick notes while you study.
class StickyNotesTool extends StatelessWidget {
  const StickyNotesTool({super.key});

  Future<void> _edit(BuildContext context, {StickyNote? note}) async {
    final controller = TextEditingController(text: note?.text ?? '');
    var color = note?.color ?? noteColors.first;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(note == null ? 'New note' : 'Edit note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 5,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final c in noteColors)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setLocal(() => color = c),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color == c ? Colors.black54 : Colors.black12,
                              width: color == c ? 3 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final text = controller.text;
    controller.dispose();
    if (saved != true) return;
    if (note == null) {
      studyTools.addNote(text, color);
    } else {
      studyTools.updateNote(note, text, color);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: studyTools,
      builder: (context, _) {
        final notes = studyTools.notes;
        return Stack(
          children: [
            notes.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No notes yet.\nTap "New note" to write one.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1,
                    ),
                    itemCount: notes.length,
                    itemBuilder: (_, i) {
                      final n = notes[i];
                      return InkWell(
                        onTap: () => _edit(context, note: n),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: n.color,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  n.text,
                                  overflow: TextOverflow.fade,
                                  style: const TextStyle(color: Colors.black87),
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: InkWell(
                                  onTap: () => studyTools.removeNote(n),
                                  child: const Icon(Icons.delete_outline,
                                      size: 20, color: Colors.black54),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.extended(
                heroTag: 'new_note',
                icon: const Icon(Icons.add),
                label: const Text('New note'),
                onPressed: () => _edit(context),
              ),
            ),
          ],
        );
      },
    );
  }
}
