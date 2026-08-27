import 'package:flutter/material.dart';

import '../../models/tool.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'coming_soon.dart';
import 'responsive.dart';

/// Consistent page chrome for every tool screen (spec §50):
/// title + description header, a scrollable body, and a pinned primary action.
class ToolScaffold extends StatelessWidget {
  const ToolScaffold({
    super.key,
    required this.tool,
    required this.children,
    this.primaryAction,
    this.bottomNote,
  });

  final Tool tool;
  final List<Widget> children;

  /// The pinned "Process" button (or `null` while showing a result).
  final Widget? primaryAction;
  final String? bottomNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tool.title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                child: ContentBounds(
                  maxWidth: 720,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: tool.category.color.withValues(alpha: 0.08),
                          borderRadius: AppRadius.lgAll,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(tool.icon, color: tool.category.color),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          tool.title,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                      if (tool.isComingSoon) ...[
                                        const SizedBox(width: AppSpacing.sm),
                                        const ComingSoonBadge(compact: true),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tool.description,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
            if (primaryAction != null)
              _PinnedBar(
                child: ContentBounds(
                  maxWidth: 720,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (bottomNote != null) ...[
                        Text(
                          bottomNote!,
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      SizedBox(width: double.infinity, child: primaryAction),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PinnedBar extends StatelessWidget {
  const _PinnedBar({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(0, AppSpacing.md, 0, AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: child,
    );
  }
}

/// A titled options group used inside tool bodies.
class ToolSection extends StatelessWidget {
  const ToolSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        child,
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
