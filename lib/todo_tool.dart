import 'package:flutter/material.dart';
import 'study_tools_store.dart';

/// To-do list for what you want to finish in this study session.
class TodoTool extends StatefulWidget {
  const TodoTool({super.key});

  @override
  State<TodoTool> createState() => _TodoToolState();
}

class _TodoToolState extends State<TodoTool> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    studyTools.addTodo(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: studyTools,
      builder: (context, _) {
        final todos = studyTools.todos;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  labelText: 'Add a task',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: 'Add',
                    icon: const Icon(Icons.add),
                    onPressed: _add,
                  ),
                ),
                onSubmitted: (_) => _add(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text('${studyTools.openTodoCount} left'),
                  const Spacer(),
                  TextButton(
                    onPressed: todos.any((t) => t.done) ? studyTools.clearDoneTodos : null,
                    child: const Text('Clear done'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: todos.isEmpty
                  ? const Center(child: Text('Nothing to do. Add your first task.'))
                  : ListView.builder(
                      itemCount: todos.length,
                      itemBuilder: (_, i) {
                        final t = todos[i];
                        return Dismissible(
                          key: ValueKey(t.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) => studyTools.removeTodo(t),
                          child: CheckboxListTile(
                            value: t.done,
                            onChanged: (_) => studyTools.toggleTodo(t),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              t.text,
                              style: TextStyle(
                                decoration: t.done ? TextDecoration.lineThrough : null,
                                color: t.done ? Colors.grey : null,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
