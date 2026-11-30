import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'user_store.dart';

/// Round picture of a user: the photo if there is one, otherwise the initials.
class UserAvatar extends StatelessWidget {
  final AppUser? user;
  final double radius;
  const UserAvatar({super.key, required this.user, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final path = user?.photoPath ?? '';
    final hasPhoto = path.isNotEmpty && File(path).existsSync();
    return CircleAvatar(
      radius: radius,
      backgroundImage: hasPhoto ? FileImage(File(path)) : null,
      child: hasPhoto
          ? null
          : Text(
        user?.initials ?? '?',
        style: TextStyle(fontSize: radius * 0.8, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _show = false;
  String? _currentError;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path;
    if (path == null) {
      _snack('Could not read this photo.');
      return;
    }
    userStore.setPhoto(path);
    _snack('Photo updated');
  }

  void _removePhoto() {
    userStore.setPhoto('');
    _snack('Photo removed');
  }

  void _photoOptions() {
    final hasPhoto = (userStore.current?.photoPath ?? '').isNotEmpty;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose a photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickPhoto();
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove photo'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _removePhoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _changePassword() {
    setState(() => _currentError = null);
    if (!_formKey.currentState!.validate()) return;

    final error = userStore.changePassword(_current.text, _new.text);
    if (error != null) {
      setState(() => _currentError = error);
      _formKey.currentState!.validate();
      return;
    }

    _current.clear();
    _new.clear();
    _confirm.clear();
    FocusScope.of(context).unfocus();
    _snack('Password changed');
  }

  InputDecoration _decoration(String label, {String? helper}) => InputDecoration(
    labelText: label,
    helperText: helper,
    prefixIcon: const Icon(Icons.lock_outline),
    border: const OutlineInputBorder(),
    suffixIcon: IconButton(
      tooltip: _show ? 'Hide' : 'Show',
      icon: Icon(_show ? Icons.visibility : Icons.visibility_off),
      onPressed: () => setState(() => _show = !_show),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: userStore,
      builder: (context, _) {
        final user = userStore.current;

        return Scaffold(
          appBar: AppBar(title: const Text('My Profile')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // ---- Photo, name, email
                Center(
                  child: GestureDetector(
                    onTap: _photoOptions,
                    child: Stack(
                      children: [
                        UserAvatar(user: user, radius: 60),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: theme.colorScheme.primary,
                            child: Icon(Icons.camera_alt,
                                size: 18, color: theme.colorScheme.onPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: _photoOptions,
                    child: const Text('Change photo'),
                  ),
                ),
                Center(
                  child: Text(
                    user?.name ?? '',
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 4),
                Center(child: Text(user?.email ?? '')),
                const SizedBox(height: 4),
                Center(child: Chip(label: Text(user?.role == 'student' ? 'Student' : 'Professor'))),

                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),

                // ---- Change password
                Text('Change password', style: theme.textTheme.titleMedium),
                const SizedBox(height: 16),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _current,
                        obscureText: !_show,
                        onChanged: (_) => _currentError = null,
                        decoration: _decoration('Current password'),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Enter your current password';
                          return _currentError;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _new,
                        obscureText: !_show,
                        decoration: _decoration('New password', helper: 'At least 8 characters'),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Enter a new password';
                          if (v.length < 8) return 'At least 8 characters';
                          if (v == _current.text) return 'Choose a different password';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirm,
                        obscureText: !_show,
                        decoration: _decoration('Confirm new password'),
                        validator: (v) =>
                        v != _new.text ? 'Passwords do not match' : null,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _changePassword,
                          child: const Text('Update password'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}