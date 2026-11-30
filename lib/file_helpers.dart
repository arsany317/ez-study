import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

/// File types a student may upload as an assignment solution.
const submissionExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'docx'];
const maxSubmissionBytes = 20 * 1024 * 1024; // 20 MB

String fileExtension(String name) {
  final i = name.lastIndexOf('.');
  return i < 0 ? '' : name.substring(i + 1).toLowerCase();
}

bool isImageName(String name) => ['jpg', 'jpeg', 'png'].contains(fileExtension(name));

IconData fileIconFor(String name) => switch (fileExtension(name)) {
  'pdf' => Icons.picture_as_pdf,
  'doc' || 'docx' => Icons.description,
  'jpg' || 'jpeg' || 'png' => Icons.image,
  'ppt' || 'pptx' => Icons.slideshow,
  _ => Icons.insert_drive_file,
};

Color fileColorFor(String name) => switch (fileExtension(name)) {
  'pdf' => Colors.red,
  'doc' || 'docx' => Colors.blue,
  'jpg' || 'jpeg' || 'png' => Colors.green,
  'ppt' || 'pptx' => Colors.orange,
  _ => Colors.grey,
};

/// Opens a file that is stored on this phone with an app that can show it.
Future<void> openLocalFile(BuildContext context, String path) async {
  final messenger = ScaffoldMessenger.of(context);
  if (path.isEmpty || !File(path).existsSync()) {
    messenger.showSnackBar(
      const SnackBar(content: Text('The file was not found on this phone.')),
    );
    return;
  }
  final result = await OpenFilex.open(path);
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

/// Opens a web link in the browser (or the matching app).
Future<void> openWebLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  final uri = Uri.tryParse(url);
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

/// Small coloured label.
Widget tagChip(String text, Color color) => Container(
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