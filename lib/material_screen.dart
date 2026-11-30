import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data_store.dart';
import 'add_material_sheet.dart';

/// Lets the professor review exactly what students will receive.
class MaterialScreen extends StatelessWidget {
  final Course course;
  final StudyMaterial material;
  const MaterialScreen({super.key, required this.course, required this.material});

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    final uri = Uri.tryParse(material.link);
    if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the link. Check that it is correct.')),
      );
    }
  }

  Future<void> _openFile(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!File(material.filePath).existsSync()) {
      messenger.showSnackBar(
        const SnackBar(content: Text('The file was not found. Edit the material and attach it again.')),
      );
      return;
    }
    final result = await OpenFilex.open(material.filePath);
    if (result.type != ResultType.done) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(result.type == ResultType.noAppToOpen
              ? 'No app on this phone can open this file type.'
              : 'Could not open the file.'),
        ),
      );
    }
  }

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: material.link));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied')),
    );
  }

  void _edit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AddMaterialSheet(course: course, material: material),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete material?'),
        content: Text('"${material.title}" will be removed for all students.'),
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
    if (ok == true && context.mounted) {
      store.deleteMaterial(course, material);
      Navigator.pop(context);
    }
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

  Widget _studentList(List<Student> list) {
    return Column(
      children: [
        for (final s in list)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 16, child: Text(s.initials)),
            title: Text(s.name),
            subtitle: Text(s.gradeLabel),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // The material was deleted.
        if (!course.materials.contains(material)) {
          return const Scaffold(body: SizedBox.shrink());
        }

        final theme = Theme.of(context);
        final total = course.students.length;
        final viewed = course.students.where((s) => material.viewedBy.contains(s.id)).toList();
        final notYet = course.students.where((s) => !material.viewedBy.contains(s.id)).toList();
        final hasLink = material.hasLink;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Material details'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(context),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ---- What the students will see
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: material.kind.color.withAlpha(30),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(material.kind.icon, color: material.kind.color, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              material.title,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _tag(material.kind.label, material.kind.color),
                                _tag(course.gradeLabel, Colors.indigo),
                                _tag(course.term.label, Colors.teal),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.menu_book),
                      title: const Text('Course'),
                      subtitle: Text(course.title),
                    ),
                    ListTile(
                      leading: const Icon(Icons.event),
                      title: const Text('Sent on'),
                      subtitle: Text(_date(material.addedAt)),
                    ),
                  ],
                ),
              ),

              // ---- The content (file and/or link)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Content', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),

                      if (!material.hasContent) ...[
                        const Row(
                          children: [
                            Icon(Icons.warning_amber, color: Colors.orange),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Nothing attached. Students will not be able to open this material.',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.attach_file),
                          label: const Text('Attach a file or link'),
                          onPressed: () => _edit(context),
                        ),
                      ],

                      if (material.hasFile) ...[
                        Row(
                          children: [
                            Icon(material.kind.icon, color: material.kind.color, size: 36),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    material.fileName,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(formatSize(material.fileSize),
                                      style: theme.textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open file'),
                          onPressed: () => _openFile(context),
                        ),
                      ],

                      if (material.hasFile && hasLink) const Divider(height: 32),

                      if (hasLink) ...[
                        SelectableText(
                          material.link,
                          style: TextStyle(color: theme.colorScheme.primary),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilledButton.icon(
                              icon: const Icon(Icons.open_in_new),
                              label: const Text('Open link'),
                              onPressed: () => _open(context),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.copy),
                              label: const Text('Copy link'),
                              onPressed: () => _copy(context),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // ---- Who studied it
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Students', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Studied by ${viewed.length} of $total student(s)'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: total == 0 ? 0 : viewed.length / total,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 16),
                      Text('Studied it (${viewed.length})',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.green)),
                      if (viewed.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('Nobody yet'),
                        )
                      else
                        _studentList(viewed),
                      const SizedBox(height: 12),
                      Text('Not yet (${notYet.length})',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.orange)),
                      if (notYet.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('Everyone studied it'),
                        )
                      else
                        _studentList(notYet),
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