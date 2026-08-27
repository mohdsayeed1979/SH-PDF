import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tool_card.dart';
import '../../models/tool.dart';
import '../../models/tool_catalog.dart';
import '../../state/favorites_notifier.dart';
import '../shell/app_shell.dart';

/// Categorised "All Tools" browser (spec §6).
class AllToolsScreen extends StatefulWidget {
  const AllToolsScreen({super.key});

  @override
  State<AllToolsScreen> createState() => _AllToolsScreenState();
}

class _AllToolsScreenState extends State<AllToolsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesNotifier>();
    final matches = _query.isEmpty ? null : ToolCatalog.search(_query);

    return ShellPage(
      title: 'All tools',
      slivers: [
        const SizedBox(height: AppSpacing.sm),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Search tools…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _query = ''),
                  ),
          ),
        ),
        if (matches != null) ...[
          SectionHeader(title: '${matches.length} result(s)'),
          if (matches.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: Text('No tools match your search.')),
            )
          else
            AdaptiveGrid(
              childAspectRatio: Responsive.isMobile(context) ? 4.4 : 3.4,
              children: [
                for (final t in matches)
                  ToolCard(
                    tool: t,
                    onTap: () => context.push(Routes.tool(t.id)),
                    isFavorite: favorites.isFavorite(t.id),
                    onToggleFavorite: () => favorites.toggle(t.id),
                  ),
              ],
            ),
        ] else
          for (final category in ToolCategory.values) ...[
            SectionHeader(title: category.label),
            AdaptiveGrid(
              childAspectRatio: Responsive.isMobile(context) ? 4.4 : 3.4,
              children: [
                for (final t in ToolCatalog.byCategory(category))
                  ToolCard(
                    tool: t,
                    onTap: () => context.push(Routes.tool(t.id)),
                    isFavorite: favorites.isFavorite(t.id),
                    onToggleFavorite: () => favorites.toggle(t.id),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}
