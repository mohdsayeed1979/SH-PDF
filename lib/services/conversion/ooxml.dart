import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../../core/errors/app_exception.dart';

/// Shared helpers for reading Office Open XML packages (`.docx`, `.xlsx`,
/// `.pptx`) — they are all Zip archives of XML parts.
class OoxmlPackage {
  OoxmlPackage(this._archive);

  final Archive _archive;

  static OoxmlPackage open(Uint8List bytes, {required String kind}) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      if (archive.files.isEmpty) {
        throw InvalidFileException('This $kind file appears to be empty.');
      }
      // Every OOXML package has a content-types part at the root.
      final hasContentTypes = archive.files.any(
        (f) => f.name == '[Content_Types].xml',
      );
      if (!hasContentTypes) {
        throw InvalidFileException(
          'This does not look like a valid $kind file.',
        );
      }
      return OoxmlPackage(archive);
    } on AppException {
      rethrow;
    } catch (_) {
      throw InvalidFileException(
        'This $kind file could not be opened. It may be corrupt or password '
        'protected.',
      );
    }
  }

  bool has(String path) => _archive.files.any((f) => f.name == path);

  Uint8List? rawBytes(String path) {
    for (final f in _archive.files) {
      if (f.name == path) {
        return Uint8List.fromList(f.content as List<int>);
      }
    }
    return null;
  }

  String? readString(String path) {
    final bytes = rawBytes(path);
    if (bytes == null) return null;
    return String.fromCharCodes(bytes);
  }

  XmlDocument? readXml(String path) {
    final s = readString(path);
    if (s == null) return null;
    try {
      return XmlDocument.parse(s);
    } catch (_) {
      return null;
    }
  }

  /// All entry names under [prefix] (e.g. `ppt/slides/`).
  List<String> namesUnder(String prefix) => _archive.files
      .map((f) => f.name)
      .where((n) => n.startsWith(prefix))
      .toList();

  /// Parse an OPC relationships part (`*/_rels/*.rels`) into `{rId: target}`.
  /// [baseDir] is the directory the relationships are relative to (used to
  /// resolve `../media/x.png` style targets).
  Map<String, String> relationships(
    String relsPath, {
    required String baseDir,
  }) {
    final doc = readXml(relsPath);
    final map = <String, String>{};
    if (doc == null) return map;
    for (final rel in doc.findAllElements('Relationship')) {
      final id = rel.getAttribute('Id');
      final target = rel.getAttribute('Target');
      if (id == null || target == null) continue;
      map[id] = _resolve(baseDir, target);
    }
    return map;
  }

  static String _resolve(String baseDir, String target) {
    if (target.startsWith('/')) return target.substring(1);
    final parts = <String>[...baseDir.split('/').where((p) => p.isNotEmpty)];
    for (final seg in target.split('/')) {
      if (seg == '..') {
        if (parts.isNotEmpty) parts.removeLast();
      } else if (seg != '.' && seg.isNotEmpty) {
        parts.add(seg);
      }
    }
    return parts.join('/');
  }
}

/// EMU (English Metric Unit) helpers — OOXML positions/sizes are in EMU.
class Emu {
  const Emu._();
  static const int perInch = 914400;
  static const int perPoint = 12700;

  static double toPoints(num emu) => emu / perPoint;
  static double toInches(num emu) => emu / perInch;
}
