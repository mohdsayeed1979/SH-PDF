import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tool_card.dart';
import '../../models/tool_catalog.dart';
import '../../state/favorites_notifier.dart';

/// Student Services — a curated set of document tools (spec §22).
class StudentScreen extends StatelessWidget {
  const StudentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesNotifier>();

    return Scaffold(
      appBar: AppBar(title: const Text('Student Services')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: Responsive.gutter(context)),
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                borderRadius: AppRadius.xlAll,
                color: AppColors.student.withValues(alpha: 0.12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tools for coursework',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Everything you need to prepare assignments and reports: '
                    'convert, merge, split, compress and edit — all processed on '
                    'your device.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SectionHeader(title: 'Common tasks'),
            AdaptiveGrid(
              childAspectRatio: Responsive.isMobile(context) ? 4.4 : 3.4,
              children: [
                for (final t in ToolCatalog.studentTools)
                  ToolCard(
                    tool: t,
                    onTap: () => context.push(Routes.tool(t.id)),
                    isFavorite: favorites.isFavorite(t.id),
                    onToggleFavorite: () => favorites.toggle(t.id),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
