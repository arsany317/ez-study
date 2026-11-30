import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'data_store.dart';

/// Bottom sheet used to add a new material, or to edit an existing one
/// (when [material] is not null). The professor names the material and
/// attaches a PDF or PowerPoint file (or a link).
class AddMaterialSheet extends StatefulWidget {
  final Course course;
  final StudyMaterial? material;
  const AddMaterialSheet({super.key, required this.course, this.material});

  @override
  State<AddMaterialSheet> createState() => _AddMaterialSheetState();
}

class _AddMaterialSheetState extends State<AddMaterialSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _link = TextEditingController();
  MaterialKind _kind = MaterialKind.pdf;

  String _filePath = '';
  String _fileName = '';
  int _fileSize = 0;

  bool get _editing => widget.material != null;
  bool get _hasFile => _filePath.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final m = widget.material;
    if (m != null) {
      _title.text = m.title;
      _link.text = m.link;
      _kind = m.kind;
      _filePath = m.filePath;
      _fileName = m.fileName;
      _fileSize = m.fileSize;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'ppt', 'pptx'],
    );
    if (result == null || result.files.isEmpty) return;

    final f = result.files.first;
    if (f.path == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not read this file.')));
      return;
    }

    final ext = (f.extension ?? '').toLowerCase();
    setState(() {
      _filePath = f.path!;
      _fileName = f.name;
      _fileSize = f.size;
      _kind = ext == 'pdf' ? MaterialKind.pdf : MaterialKind.slides;
      _link.clear(); // a material has either a file or a link
      // Suggest the file name as the title if the professor has not typed one.
      if (_title.text.trim().isEmpty) {
        _title.text = f.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      }
    });
  }

  void _removeFile() {
    setState(() {
      _filePath = '';
      _fileName = '';
      _fileSize = 0;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final title = _title.text.trim();
    final link = _hasFile ? '' : normalizeLink(_link.text);

    if (_editing) {
      store.updateMaterial(
        widget.material!,
        title: title,
        kind: _kind,
        link: link,
        filePath: _filePath,
        fileName: _fileName,
        fileSize: _fileSize,
      );
    } else {
      store.addMaterial(
        widget.course,
        title: title,
        kind: _kind,
        link: link,
        filePath: _filePath,
        fileName: _fileName,
        fileSize: _fileSize,
      );
    }
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text(_editing ? 'Material updated' : 'Material added')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_editing ? 'Edit material' : 'Add material',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),

              // 1. The name
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Name (what students will see)',
                  hintText: 'Lecture 3: Linked Lists',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 16),

              // 2. The file
              if (_hasFile)
                Card(
                  margin: EdgeInsets.zero,
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: ListTile(
                    leading: Icon(_kind.icon, color: _kind.color, size: 32),
                    title: Text(_fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${_kind.label}  •  ${formatSize(_fileSize)}'),
                    trailing: IconButton(
                      tooltip: 'Remove file',
                      icon: const Icon(Icons.close),
                      onPressed: _removeFile,
                    ),
                  ),
                )
              else ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Attach a PDF or PowerPoint file'),
                  onPressed: _pickFile,
                ),
                const SizedBox(height: 16),
                Center(child: Text('or add a link', style: theme.textTheme.bodySmall)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: MaterialKind.values
                      .map((k) => ChoiceChip(
                    avatar: Icon(k.icon, size: 18, color: k.color),
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _link,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Link (optional)',
                    hintText: 'Google Drive, YouTube...',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final t = normalizeLink(v ?? '');
                    if (t.isEmpty) return null;
                    final uri = Uri.tryParse(t);
                    if (uri == null || !uri.host.contains('.')) return 'Enter a valid link';
                    return null;
                  },
                ),
              ],

              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}