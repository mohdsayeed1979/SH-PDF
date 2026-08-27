import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/file_size.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tool_card.dart';
import '../../models/tool_catalog.dart';
import '../../state/favorites_notifier.dart';
import '../../state/recent_files_notifier.dart';
import '../shell/app_shell.dart';

/// Recent activity + favourites (spec §45, §46). Metadata only, nothing uploaded.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recent = context.watch<RecentFilesNotifier>();
    final favorites = context.watch<FavoritesNotifier>();
    final df = DateFormat.yMMMd().add_jm();

    return ShellPage(
      title: 'Documents',
      slivers: [
        SectionHeader(
          title: 'Favourite tools',
          padding: const EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.md,
          ),
          trailing: favorites.tools.isEmpty
              ? null
              : TextButton(
                  onPressed: favorites.clear,
                  child: const Text('Clear'),
                ),
        ),
        if (favorites.tools.isEmpty)
          const _MiniEmpty(
            icon: Icons.star_outline_rounded,
            text: 'Tap the star on any tool to pin it here.',
          )
        else
          AdaptiveGrid(
            childAspectRatio: Responsive.isMobile(context) ? 4.6 : 3.6,
            children: [
              for (final t in favorites.tools)
                ToolCard(
                  tool: t,
                  dense: true,
                  onTap: () => context.push(Routes.tool(t.id)),
                ),
            ],
          ),
        SectionHeader(
          title: 'Recent activity',
          trailing: recent.isEmpty
              ? null
              : TextButton(
                  onPressed: () => _confirmClear(context, recent),
                  child: const Text('Clear history'),
                ),
        ),
        if (recent.isEmpty)
          const _MiniEmpty(
            icon: Icons.history_rounded,
            text: 'Completed operations will appear here on this device.',
          )
        else
          for (final e in recent.entries)
            Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ListTile(
                leading: Icon(
                  ToolCatalog.byId(e.toolId)?.icon ?? Icons.description_rounded,
                ),
                title: Text(e.toolTitle),
                subtitle: Text(
                  '${e.inputName}  →  ${e.outputName}\n'
                  '${formatBytes(e.outputSizeBytes)} • ${df.format(e.timestamp)}',
                ),
                isThreeLine: true,
                trailing: TextButton(
                  onPressed: () => context.push(Routes.tool(e.toolId)),
                  child: const Text('Open tool'),
                ),
              ),
            ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'SH PDF never uploads your files. History is stored only on this device.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    RecentFilesNotifier recent,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text(
          'This removes all recent activity from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) await recent.clear();
  }
}

class _MiniEmpty extends StatelessWidget {
  const _MiniEmpty({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}
