import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../core/utils/file_size.dart';

/// A file the user selected, held in memory so operations work identically on
/// mobile, desktop and web (where there is no filesystem path).
///
/// [path] is present on native platforms and `null` on web. [bytes] is always
/// available and is the source of truth for processing.
class PickedFile {
  PickedFile({required this.name, required this.bytes, this.path});

  /// Original file name including extension, e.g. `report.pdf`.
  final String name;

  /// Full file contents.
  final Uint8List bytes;

  /// Filesystem path, or `null` on web.
  final String? path;

  /// Lower-case extension without the dot, e.g. `pdf`.
  String get extension => p.extension(name).replaceFirst('.', '').toLowerCase();

  /// Name without the extension.
  String get baseName => p.basenameWithoutExtension(name);

  int get sizeBytes => bytes.length;

  String get readableSize => formatBytes(sizeBytes);

  bool get isPdf => extension == 'pdf';

  bool get isImage =>
      const {'jpg', 'jpeg', 'png', 'webp', 'bmp', 'gif'}.contains(extension);

  PickedFile copyWith({String? name, Uint8List? bytes, String? path}) =>
      PickedFile(
        name: name ?? this.name,
        bytes: bytes ?? this.bytes,
        path: path ?? this.path,
      );

  @override
  String toString() => 'PickedFile($name, $readableSize)';
}
