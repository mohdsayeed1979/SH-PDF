import 'package:flutter/material.dart';

import '../../core/widgets/status_views.dart';
import '../../models/tool.dart';
import '../../models/tool_catalog.dart';
import 'screens/arrange_pages_screen.dart';
import 'screens/compress_pdf_screen.dart';
import 'screens/cv_screens.dart';
import 'screens/delete_pages_screen.dart';
import 'screens/edit_pdf_screen.dart';
import 'screens/images_to_pdf_screen.dart';
import 'screens/merge_pdf_screen.dart';
import 'screens/number_pages_screen.dart';
import 'screens/office_to_pdf_screen.dart';
import 'screens/pdf_to_images_screen.dart';
import 'screens/pdf_to_powerpoint_screen.dart';
import 'screens/pdf_to_word_screen.dart';
import 'screens/rotate_pages_screen.dart';
import 'screens/security_screens.dart';
import 'screens/split_pdf_screen.dart';
import 'screens/watermark_screens.dart';

/// Maps a tool id (from [ToolCatalog]) to its screen. This is the router's
/// single lookup point for `/tool/:id`.
Widget buildToolScreen(String id) {
  final tool = ToolCatalog.byId(id);
  if (tool == null) {
    return Scaffold(
      appBar: AppBar(),
      body: const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Tool not found',
        message: 'This tool does not exist or has been removed.',
      ),
    );
  }

  switch (id) {
    // Convert
    case 'pdf_to_word':
      return PdfToOfficeScreen(tool: tool, excel: false);
    case 'pdf_to_excel':
      return PdfToOfficeScreen(tool: tool, excel: true);
    case 'pdf_to_images':
      return PdfToImagesScreen(tool: tool);
    case 'images_to_pdf':
      return ImagesToPdfScreen(tool: tool);
    case 'word_to_pdf':
      return OfficeToPdfScreen(tool: tool, kind: OfficeKind.word);
    case 'excel_to_pdf':
      return OfficeToPdfScreen(tool: tool, kind: OfficeKind.excel);
    case 'powerpoint_to_pdf':
      return OfficeToPdfScreen(tool: tool, kind: OfficeKind.powerpoint);
    case 'pdf_to_powerpoint':
      return PdfToPowerpointScreen(tool: tool);

    // Organize
    case 'merge_pdf':
      return MergePdfScreen(tool: tool);
    case 'split_pdf':
      return SplitPdfScreen(tool: tool);
    case 'delete_pages':
      return DeletePagesScreen(tool: tool);
    case 'arrange_pages':
      return ArrangePagesScreen(tool: tool);
    case 'rotate_pages':
      return RotatePagesScreen(tool: tool);
    case 'number_pages':
      return NumberPagesScreen(tool: tool);
    case 'compress_pdf':
      return CompressPdfScreen(tool: tool);

    // Edit
    case 'edit_pdf':
      return EditPdfScreen(tool: tool);
    case 'edit_text_pdf':
      return EditPdfScreen(tool: tool, textOnly: true);
    case 'add_watermark':
      return AddWatermarkScreen(tool: tool);
    case 'remove_watermark':
      return RemoveWatermarkScreen(tool: tool);

    // Security
    case 'protect_pdf':
      return ProtectPdfScreen(tool: tool);
    case 'unlock_pdf':
      return UnlockPdfScreen(tool: tool);

    // CV
    case 'edit_cv':
      return EditCvScreen(tool: tool);
    case 'design_cv':
      return DesignCvScreen(tool: tool);
  }

  return _UnimplementedTool(tool: tool);
}

class _UnimplementedTool extends StatelessWidget {
  const _UnimplementedTool({required this.tool});
  final Tool tool;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tool.title)),
      body: EmptyState(
        icon: Icons.construction_rounded,
        title: '${tool.title} is not wired yet',
        message:
            'This should not happen in a release build — please report it.',
      ),
    );
  }
}
