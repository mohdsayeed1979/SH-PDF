import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_info.dart';
import '../../core/routing/route_names.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tool_card.dart';
import '../../models/tool.dart';
import '../../models/tool_catalog.dart';
import '../../state/favorites_notifier.dart';
import '../shell/app_shell.dart';

/// Home / dashboard (spec §6).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesNotifier>();

    return ShellPage(
      title: AppInfo.appName,
      actions: [
        IconButton(
          onPressed: () => context.push(Routes.search),
          icon: const Icon(Icons.search_rounded),
          tooltip: 'Search tools',
        ),
        IconButton(
          onPressed: () => context.push(Routes.account),
          icon: const Icon(Icons.person_outline_rounded),
          tooltip: 'Account',
        ),
        IconButton(
          onPressed: () => context.push(Routes.settings),
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
        ),
      ],
      slivers: [
        const SizedBox(height: AppSpacing.sm),
        _IntroCard(),
        if (favorites.tools.isNotEmpty) ...[
          const SectionHeader(title: 'Your favourites'),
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
        ],
        SectionHeader(
          title: 'Quick actions',
          trailing: TextButton(
            onPressed: () => context.go(Routes.tools),
            child: const Text('All tools'),
          ),
        ),
        AdaptiveGrid(
          childAspectRatio: Responsive.isMobile(context) ? 4.4 : 3.4,
          children: [
            for (final t in ToolCatalog.quickActions)
              ToolCard(
                tool: t,
                onTap: () => context.push(Routes.tool(t.id)),
                isFavorite: favorites.isFavorite(t.id),
                onToggleFavorite: () => favorites.toggle(t.id),
              ),
          ],
        ),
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
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: Text(
            'SH PDF ${AppInfo.version} • Local-first processing',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: AppRadius.xlAll,
        gradient: const LinearGradient(
          colors: [AppColors.brand, AppColors.brandDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppInfo.tagline,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Convert, organise, edit, compress and protect your documents — '
            'processed privately on your device.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
