import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const _maxBytes = 25 * 1024 * 1024; // 25 MB

String? _mimeFor(String name) {
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  const map = {
    'pdf': 'application/pdf',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'webp': 'image/webp',
    'mp3': 'audio/mpeg',
    'mp4': 'video/mp4',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx':
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  };
  return map[ext];
}

/// Lets the user pick a file, uploads it to Firebase Storage and returns the
/// download link. Returns null if the picker was cancelled. Throws if the
/// upload fails (for example when Storage is not enabled for the project).
Future<String?> pickAndUpload({
  required String folder,
  List<String>? extensions,
}) async {
  final picked = await FilePicker.platform.pickFiles(
    type: extensions == null ? FileType.any : FileType.custom,
    allowedExtensions: extensions,
    withData: true,
  );
  if (picked == null || picked.files.isEmpty) return null;

  final file = picked.files.single;
  final bytes = file.bytes;
  if (bytes == null) throw StateError('Could not read the chosen file.');
  if (bytes.length > _maxBytes) {
    throw StateError('The file is larger than 25 MB.');
  }

  final safe = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final ref = FirebaseStorage.instance
      .ref('$folder/${DateTime.now().millisecondsSinceEpoch}_$safe');
  final mime = _mimeFor(file.name);
  await ref.putData(
    bytes,
    mime == null ? null : SettableMetadata(contentType: mime),
  );
  return ref.getDownloadURL();
}

/// "Upload file" button. On success it hands the new link to [onUploaded];
/// on failure it explains that a link can still be pasted instead.
class UploadButton extends StatefulWidget {
  final String folder;
  final List<String>? extensions;
  final String label;
  final ValueChanged<String> onUploaded;

  const UploadButton({
    super.key,
    required this.folder,
    required this.onUploaded,
    this.extensions,
    this.label = 'Upload file',
  });

  @override
  State<UploadButton> createState() => _UploadButtonState();
}

class _UploadButtonState extends State<UploadButton> {
  bool _busy = false;

  Future<void> _go() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final url = await pickAndUpload(
        folder: widget.folder,
        extensions: widget.extensions,
      );
      if (url != null) {
        widget.onUploaded(url);
        messenger.showSnackBar(const SnackBar(content: Text('File uploaded.')));
      }
    } catch (e) {
      debugPrint('Upload failed: $e');
      messenger.showSnackBar(const SnackBar(
        content: Text(
            'Upload failed. Check that Firebase Storage is enabled, or paste a link instead.'),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : _go,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 40),
        foregroundColor: AppTheme.deepBlue,
      ),
      icon: _busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.upload_file_outlined, size: 18),
      label: Text(_busy ? 'Uploading…' : widget.label),
    );
  }
}
