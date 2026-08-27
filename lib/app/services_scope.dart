import 'package:flutter/widgets.dart';

import '../repositories/cv_repository.dart';
import '../repositories/favorites_repository.dart';
import '../repositories/recent_files_repository.dart';
import '../services/auth/auth_service.dart';
import '../services/conversion/conversion_service.dart';
import '../services/cv/cv_pdf_service.dart';
import '../services/files/file_output_service.dart';
import '../services/files/file_picker_service.dart';
import '../services/pdf/compression_service.dart';
import '../services/pdf/pdf_overlay_service.dart';
import '../services/pdf/pdf_raster_service.dart';
import '../services/pdf/pdf_service.dart';
import '../services/preferences/preferences_service.dart';
import '../services/update/app_update_service.dart';

/// Simple, testable dependency container. Constructed once in `bootstrap()` and
/// exposed to the tree via [ServicesScope]. Screens read singletons through
/// `ServicesScope.of(context)`.
class AppServices {
  AppServices({
    required this.preferences,
    AuthService? auth,
    PdfService? pdf,
    PdfRasterService? raster,
    PdfOverlayService? overlay,
    CompressionService? compression,
    ConversionService? conversion,
    CvPdfService? cvPdf,
    FilePickerService? filePicker,
    FileOutputService? fileOutput,
    AppUpdateService? update,
    FavoritesRepository? favorites,
    RecentFilesRepository? recentFiles,
    CvRepository? cv,
  }) : auth = auth ?? GuestAuthService(preferences),
       pdf = pdf ?? const PdfService(),
       raster = raster ?? const PdfRasterService(),
       overlay = overlay ?? const PdfOverlayService(),
       compression = compression ?? const CompressionService(),
       conversion = conversion ?? ConversionService(),
       cvPdf = cvPdf ?? const CvPdfService(),
       filePicker = filePicker ?? const FilePickerService(),
       fileOutput = fileOutput ?? const FileOutputService(),
       update = update ?? AppUpdateService(),
       favorites = favorites ?? FavoritesRepository(preferences),
       recentFiles = recentFiles ?? RecentFilesRepository(preferences),
       cv = cv ?? CvRepository(preferences);

  final PreferencesService preferences;
  final AuthService auth;
  final PdfService pdf;
  final PdfRasterService raster;
  final PdfOverlayService overlay;
  final CompressionService compression;
  final ConversionService conversion;
  final CvPdfService cvPdf;
  final FilePickerService filePicker;
  final FileOutputService fileOutput;
  final AppUpdateService update;
  final FavoritesRepository favorites;
  final RecentFilesRepository recentFiles;
  final CvRepository cv;
}

class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ServicesScope>();
    assert(scope != null, 'ServicesScope was not found in the widget tree');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(ServicesScope oldWidget) =>
      oldWidget.services != services;
}
