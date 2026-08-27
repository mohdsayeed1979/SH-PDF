import 'package:flutter/material.dart';

import '../../../app/services_scope.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/file_pick_area.dart';
import '../../../models/pdf_document_info.dart';
import '../../../models/picked_file.dart';

/// Loaded PDF source: the picked bytes plus inspected metadata and, if the file
/// was encrypted, the password the user supplied to open it.
class PdfSource {
  const PdfSource({required this.file, required this.info, this.password});

  final PickedFile file;
  final PdfDocumentInfo info;
  final String? password;

  int get pageCount => info.pageCount;
}

/// Reusable "select a PDF" control. Handles picking, inspection, and prompting
/// for a password when the PDF is encrypted.
class PdfSourceField extends StatefulWidget {
  const PdfSourceField({
    super.key,
    required this.source,
    required this.onChanged,
    this.hint = 'PDF up to ~60 MB',
  });

  final PdfSource? source;
  final ValueChanged<PdfSource?> onChanged;
  final String hint;

  @override
  State<PdfSourceField> createState() => _PdfSourceFieldState();
}

class _PdfSourceFieldState extends State<PdfSourceField> {
  bool _busy = false;
  String? _error;

  Future<void> _pick() async {
    final services = ServicesScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await services.filePicker.pickOne(extensions: ['pdf']);
      if (file == null) {
        setState(() => _busy = false);
        return;
      }
      if (!file.isPdf) {
        throw const InvalidFileException('Please choose a PDF file.');
      }
      final encrypted = await services.pdf.isPasswordProtected(file.bytes);
      String? password;
      PdfDocumentInfo info;
      if (encrypted) {
        password = await _promptPassword();
        if (password == null) {
          setState(() => _busy = false);
          return;
        }
        info = await services.pdf.inspect(file.bytes, password: password);
      } else {
        info = await services.pdf.inspect(file.bytes);
      }
      widget.onChanged(PdfSource(file: file, info: info, password: password));
    } on AppException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(
        () => _error =
            'This file could not be processed. Please select a valid PDF file.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _promptPassword() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Password required'),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'PDF password'),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    if (source == null) {
      return Column(
        children: [
          FilePickArea(onPick: _pick, hint: widget.hint, busy: _busy),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12.5,
              ),
            ),
          ],
        ],
      );
    }
    return SelectedFileTile(
      file: source.file,
      subtitle:
          '${source.pageCount} page${source.pageCount == 1 ? '' : 's'} • ${source.file.readableSize}'
          '${source.password != null ? ' • unlocked' : ''}',
      onRemove: _busy ? null : () => widget.onChanged(null),
    );
  }
}
