import 'package:flutter/material.dart';

import 'tool.dart';

/// The single source of truth for every tool in SH PDF.
///
/// Home quick actions, the "All Tools" screen, tool search, favorites and the
/// deep-link router all read from this list. Screens are wired to ids in
/// `lib/core/routing/app_router.dart`.
class ToolCatalog {
  const ToolCatalog._();

  static const List<Tool> all = [
    // ---------------- Convert ----------------
    Tool(
      id: 'pdf_to_word',
      title: 'PDF to Word',
      description: 'Extract a PDF into an editable Word (.docx) document.',
      icon: Icons.description_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['doc', 'docx', 'word', 'convert', 'text'],
    ),
    Tool(
      id: 'pdf_to_excel',
      title: 'PDF to Excel',
      description: 'Pull text and simple tables from a PDF into a spreadsheet.',
      icon: Icons.table_chart_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.partial,
      quickAction: true,
      keywords: ['xls', 'xlsx', 'excel', 'spreadsheet', 'table', 'convert'],
    ),
    Tool(
      id: 'pdf_to_powerpoint',
      title: 'PDF to PowerPoint',
      description: 'Each PDF page becomes a slide (as an image).',
      icon: Icons.slideshow_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.partial,
      keywords: ['ppt', 'pptx', 'slides', 'powerpoint', 'convert'],
    ),
    Tool(
      id: 'word_to_pdf',
      title: 'Word to PDF',
      description: 'Convert a Word (.docx) document to PDF on your device.',
      icon: Icons.picture_as_pdf_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['doc', 'docx', 'word', 'convert'],
    ),
    Tool(
      id: 'excel_to_pdf',
      title: 'Excel to PDF',
      description:
          'Convert a spreadsheet (.xlsx) to PDF tables on your device.',
      icon: Icons.grid_on_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['xls', 'xlsx', 'excel', 'spreadsheet', 'convert'],
    ),
    Tool(
      id: 'powerpoint_to_pdf',
      title: 'PowerPoint to PDF',
      description: 'Export a slide deck (.pptx) to PDF — text and images.',
      icon: Icons.co_present_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.partial,
      keywords: ['ppt', 'pptx', 'slides', 'powerpoint', 'convert'],
    ),
    Tool(
      id: 'pdf_to_images',
      title: 'PDF to Images',
      description: 'Render each PDF page to a PNG or JPG image.',
      icon: Icons.image_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.implemented,
      keywords: ['png', 'jpg', 'jpeg', 'image', 'picture', 'export'],
    ),
    Tool(
      id: 'images_to_pdf',
      title: 'Images to PDF',
      description: 'Combine multiple photos or scans into one PDF.',
      icon: Icons.burst_mode_rounded,
      category: ToolCategory.convert,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['png', 'jpg', 'jpeg', 'image', 'scan', 'photo', 'combine'],
    ),

    // ---------------- Organize ----------------
    Tool(
      id: 'merge_pdf',
      title: 'Merge PDF',
      description: 'Combine several PDF files into a single document.',
      icon: Icons.merge_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['combine', 'join', 'append'],
    ),
    Tool(
      id: 'split_pdf',
      title: 'Split PDF',
      description: 'Split a PDF by ranges, every page, or extract pages.',
      icon: Icons.call_split_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['divide', 'extract', 'range', 'separate'],
    ),
    Tool(
      id: 'delete_pages',
      title: 'Delete Pages',
      description: 'Remove selected pages from a PDF.',
      icon: Icons.delete_sweep_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      keywords: ['remove', 'erase', 'pages'],
    ),
    Tool(
      id: 'arrange_pages',
      title: 'Arrange Pages',
      description: 'Reorder, rotate and drop pages with drag and drop.',
      icon: Icons.dashboard_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      keywords: ['reorder', 'organize', 'sort', 'move', 'rearrange'],
    ),
    Tool(
      id: 'rotate_pages',
      title: 'Rotate Pages',
      description: 'Rotate some or all pages clockwise or counter-clockwise.',
      icon: Icons.rotate_90_degrees_cw_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      keywords: ['turn', 'orientation', 'landscape', 'portrait'],
    ),
    Tool(
      id: 'number_pages',
      title: 'Number Pages',
      description: 'Add page numbers with position, format and margin control.',
      icon: Icons.format_list_numbered_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      keywords: ['pagination', 'numbering', 'footer', 'header'],
    ),
    Tool(
      id: 'compress_pdf',
      title: 'Compress PDF',
      description: 'Reduce PDF file size with selectable quality levels.',
      icon: Icons.compress_rounded,
      category: ToolCategory.organize,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['shrink', 'reduce', 'size', 'optimize', 'smaller'],
    ),

    // ---------------- Edit ----------------
    Tool(
      id: 'edit_pdf',
      title: 'Edit PDF',
      description:
          'Add text, images, shapes, highlights and signatures over a PDF.',
      icon: Icons.draw_rounded,
      category: ToolCategory.edit,
      status: ToolStatus.partial,
      quickAction: true,
      keywords: ['annotate', 'markup', 'draw', 'sign', 'highlight'],
    ),
    Tool(
      id: 'edit_text_pdf',
      title: 'Edit Text in PDF',
      description: 'Overlay new text; see notes on editing existing text.',
      icon: Icons.text_fields_rounded,
      category: ToolCategory.edit,
      status: ToolStatus.partial,
      keywords: ['text', 'change', 'replace', 'overlay'],
    ),
    Tool(
      id: 'add_watermark',
      title: 'Add Watermark',
      description: 'Stamp text watermarks with opacity, angle and position.',
      icon: Icons.branding_watermark_rounded,
      category: ToolCategory.edit,
      status: ToolStatus.implemented,
      keywords: ['stamp', 'brand', 'confidential', 'draft'],
    ),
    Tool(
      id: 'remove_watermark',
      title: 'Remove Watermark',
      description: 'Strip watermark annotations where technically possible.',
      icon: Icons.format_color_reset_rounded,
      category: ToolCategory.edit,
      status: ToolStatus.partial,
      keywords: ['delete', 'clean', 'stamp'],
    ),

    // ---------------- Security ----------------
    Tool(
      id: 'protect_pdf',
      title: 'Protect PDF',
      description: 'Encrypt a PDF with a password.',
      icon: Icons.lock_rounded,
      category: ToolCategory.security,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['password', 'encrypt', 'secure', 'lock'],
    ),
    Tool(
      id: 'unlock_pdf',
      title: 'Unlock PDF',
      description: 'Remove a password you know from a PDF you can open.',
      icon: Icons.lock_open_rounded,
      category: ToolCategory.security,
      status: ToolStatus.implemented,
      keywords: ['password', 'decrypt', 'remove', 'unprotect'],
    ),

    // ---------------- CV & Documents ----------------
    Tool(
      id: 'edit_cv',
      title: 'Edit CV',
      description: 'Capture your experience, education and skills.',
      icon: Icons.badge_rounded,
      category: ToolCategory.documents,
      status: ToolStatus.implemented,
      quickAction: true,
      keywords: ['resume', 'curriculum vitae', 'profile'],
    ),
    Tool(
      id: 'design_cv',
      title: 'Design CV',
      description: 'Export your CV as a polished, printable PDF template.',
      icon: Icons.auto_awesome_rounded,
      category: ToolCategory.documents,
      status: ToolStatus.implemented,
      keywords: ['resume', 'template', 'pdf', 'professional', 'ats'],
    ),
  ];

  static Tool? byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }

  static List<Tool> byCategory(ToolCategory category) =>
      all.where((t) => t.category == category).toList();

  static List<Tool> get quickActions =>
      all.where((t) => t.quickAction).toList();

  static List<Tool> search(String query) =>
      all.where((t) => t.matches(query)).toList();

  /// Curated set surfaced on the Student Services screen (spec §22).
  static const List<String> studentToolIds = [
    'pdf_to_word',
    'pdf_to_excel',
    'images_to_pdf',
    'merge_pdf',
    'split_pdf',
    'compress_pdf',
    'edit_pdf',
    'number_pages',
    'edit_cv',
  ];

  static List<Tool> get studentTools =>
      studentToolIds.map(byId).whereType<Tool>().toList();
}
