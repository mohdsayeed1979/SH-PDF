import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../core/errors/app_exception.dart';
import '../../models/picked_file.dart';

/// Thin wrapper over `file_picker` that always returns in-memory [PickedFile]s
/// so downstream code is identical on mobile, desktop and web.
class FilePickerService {
  const FilePickerService();

  static const pdfExtensions = ['pdf'];
  static const imageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'bmp'];
  static const officeExtensions = ['doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx'];

  /// Pick a single file constrained to [extensions] (lower-case, no dot).
  /// Returns `null` if the user cancels.
  Future<PickedFile?> pickOne({List<String>? extensions}) async {
    final result = await _pick(extensions: extensions, allowMultiple: false);
    return result.isEmpty ? null : result.first;
  }

  /// Pick one or more files. Returns an empty list if the user cancels.
  Future<List<PickedFile>> pickMany({List<String>? extensions}) =>
      _pick(extensions: extensions, allowMultiple: true);

  Future<List<PickedFile>> _pick({
    List<String>? extensions,
    required bool allowMultiple,
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: allowMultiple,
        withData: true, // force bytes on every platform
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
      );
      if (result == null || result.files.isEmpty) return const [];

      final files = <PickedFile>[];
      for (final f in result.files) {
        final bytes = f.bytes;
        if (bytes == null) {
          // Some Android providers don't return bytes with withData; skip
          // rather than crash, and surface a clear message if nothing loaded.
          continue;
        }
        files.add(
          PickedFile(
            name: f.name,
            bytes: Uint8List.fromList(bytes),
            path: f.path,
          ),
        );
      }
      if (files.isEmpty) {
        throw const InvalidFileException(
          'That file could not be read. Try copying it to local storage first.',
        );
      }
      return files;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException.unexpected(e);
    }
  }
}
