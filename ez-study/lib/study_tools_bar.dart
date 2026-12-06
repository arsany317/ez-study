import 'package:flutter/material.dart';
import 'calculator_tool.dart';
import 'graph_tool.dart';
import 'painter_tool.dart';
import 'sticky_notes_tool.dart';
import 'stopwatch_tool.dart';
import 'study_tools_store.dart';
import 'todo_tool.dart';

enum StudyTool { calculator, painter, graph, stopwatch, notes, todo }

extension StudyToolX on StudyTool {
  String get label => switch (this) {
    StudyTool.calculator => 'Calculator',
    StudyTool.painter => 'Painter',
    StudyTool.graph => 'Graph',
    StudyTool.stopwatch => 'Stopwatch',
    StudyTool.notes => 'Notes',
    StudyTool.todo => 'To-do',
  };

  IconData get icon => switch (this) {
    StudyTool.calculator => Icons.calculate,
    StudyTool.painter => Icons.brush,
    StudyTool.graph => Icons.show_chart,
    StudyTool.stopwatch => Icons.timer,
    StudyTool.notes => Icons.sticky_note_2,
    StudyTool.todo => Icons.checklist,
  };

  Widget get body => switch (this) {
    StudyTool.calculator => const CalculatorTool(),
    StudyTool.painter => const PainterTool(),
    StudyTool.graph => const GraphTool(),
    StudyTool.stopwatch => const StopwatchTool(),
    StudyTool.notes => const StickyNotesTool(),
    StudyTool.todo => const TodoTool(),
  };
}

/// Opens a tool on top of the current screen. The student never leaves the
/// course or material they are studying: close the sheet and you are back.
Future<void> openStudyTool(BuildContext context, StudyTool tool) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // Dragging must not close the sheet while drawing on the painter.
    enableDrag: false,
    useSafeArea: true,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.85,
      child: Column(
        children: [
          ListTile(
            leading: Icon(tool.icon),
            title: Text(tool.label, style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(sheetContext),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: Scaffold(body: tool.body)),
        ],
      ),
    ),
  );
}

/// Toolbar for the student side. Put it in a Scaffold as bottomNavigationBar.
/// It shows the stopwatch time and the open tasks, so the student can see
/// their study time without opening anything.
class StudyToolsBar extends StatelessWidget {
  const StudyToolsBar({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 8,
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: studyTools,
          builder: (context, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final t in StudyTool.values)
                  Expanded(
                    child: InkWell(
                      onTap: () => openStudyTool(context, t),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Badge(
                              isLabelVisible: t == StudyTool.todo && studyTools.openTodoCount > 0,
                              label: Text('${studyTools.openTodoCount}'),
                              child: Icon(
                                t.icon,
                                color: t == StudyTool.stopwatch && studyTools.running
                                    ? scheme.primary
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t == StudyTool.stopwatch && studyTools.elapsed > Duration.zero
                                  ? fmtDuration(studyTools.elapsed)
                                  : t.label,
                              style: const TextStyle(fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
