import 'dart:io' show Directory, File, Platform;

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart' show XFile, Share;

import '../../core/errors/app_exception.dart';

/// Handles the "what now?" actions after an operation produces a file:
/// save/download, share, and open. Platform-appropriate behaviour (spec §34).
class FileOutputService {
  const FileOutputService();

  /// Persist [bytes] to a user-visible location.
  ///
  /// * Web: triggers a browser download.
  /// * Mobile/desktop: writes to the Downloads (or app documents) directory and
  ///   returns the path.
  Future<String?> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      final ext = p.extension(fileName).replaceFirst('.', '');
      final base = p.basenameWithoutExtension(fileName);

      if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: base,
          bytes: bytes,
          ext: ext,
          mimeType: _mime(ext),
        );
        return null; // browser handles the download location
      }

      // Prefer a Downloads dir when available, else app documents.
      Directory? dir;
      try {
        dir = await getDownloadsDirectory();
      } catch (_) {
        dir = null;
      }
      dir ??= await getApplicationDocumentsDirectory();

      var target = p.join(dir.path, fileName);
      var counter = 1;
      while (await File(target).exists()) {
        target = p.join(dir.path, '$base ($counter).$ext');
        counter++;
      }
      await File(target).writeAsBytes(bytes, flush: true);
      return target;
    } catch (e) {
      throw AppException(
        'Could not save the file.',
        code: 'save_failed',
        cause: e,
      );
    }
  }

  /// Share via the OS share sheet (mobile/desktop) or download (web fallback).
  Future<void> share({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      if (kIsWeb) {
        await save(fileName: fileName, bytes: bytes, mimeType: mimeType);
        return;
      }
      final dir = await getTemporaryDirectory();
      final path = p.join(dir.path, fileName);
      await File(path).writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(path, mimeType: mimeType)]);
    } catch (e) {
      throw AppException(
        'Could not share the file.',
        code: 'share_failed',
        cause: e,
      );
    }
  }

  /// Open a PDF in the system viewer / print dialog. For non-PDF output we fall
  /// back to [share] so the user can hand it to another app.
  Future<void> open({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      if (mimeType == 'application/pdf') {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: fileName);
        return;
      }
      await share(fileName: fileName, bytes: bytes, mimeType: mimeType);
    } catch (e) {
      throw AppException(
        'Could not open the file.',
        code: 'open_failed',
        cause: e,
      );
    }
  }

  MimeType _mime(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return MimeType.pdf;
      case 'png':
        return MimeType.png;
      case 'jpg':
      case 'jpeg':
        return MimeType.jpeg;
      case 'xlsx':
        return MimeType.microsoftExcel;
      case 'docx':
        return MimeType.microsoftWord;
      case 'zip':
        return MimeType.zip;
      default:
        return MimeType.other;
    }
  }

  /// True on platforms where "Open in system viewer" makes sense.
  bool get canOpenExternally =>
      kIsWeb ||
      Platform.isAndroid ||
      Platform.isIOS ||
      Platform.isMacOS ||
      Platform.isWindows ||
      Platform.isLinux;
}
