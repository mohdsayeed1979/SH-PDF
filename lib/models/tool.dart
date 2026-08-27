import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Top-level groupings shown under "All Tools" on the home screen (spec §6).
/// Audio/Transcription and Reports/Letters categories are intentionally omitted
/// for this build.
enum ToolCategory {
  convert('Convert', AppColors.convert, Icons.swap_horiz_rounded),
  organize('Organize', AppColors.organize, Icons.dashboard_customize_rounded),
  edit('Edit', AppColors.edit, Icons.edit_document),
  security('Security', AppColors.security, Icons.lock_rounded),
  documents('CV & Documents', AppColors.documents, Icons.badge_rounded),
  student('Student Services', AppColors.student, Icons.school_rounded);

  const ToolCategory(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;
}

/// Implementation status for honest labelling (spec §73).
enum ToolStatus {
  /// Real, working functionality on at least one platform.
  implemented,

  /// Works but with documented caveats (e.g. best-effort table extraction).
  partial,

  /// UI + service interface only; needs a backend/native capability.
  comingSoon,
}

/// A single tool entry in the catalog. The [id] is used in the route
/// `/tool/:id` and as the stable key for favorites & recent history.
class Tool {
  const Tool({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
    this.status = ToolStatus.implemented,
    this.keywords = const [],
    this.quickAction = false,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final ToolCategory category;
  final ToolStatus status;

  /// Extra search terms beyond the title/description.
  final List<String> keywords;

  /// Whether this tool appears in the home "Quick Actions" strip.
  final bool quickAction;

  bool get isComingSoon => status == ToolStatus.comingSoon;

  /// Simple relevance match for the tool search (spec §44).
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        category.label.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}
