import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// Central registry of which features are live vs. pending a backend (spec §42).
/// Screens ask [FeatureAvailability] rather than hard-coding "Coming Soon".
class FeatureAvailability {
  const FeatureAvailability._();

  /// Feature keys that are NOT available in this build.
  ///
  /// Document conversions (Office↔PDF, PDF→PowerPoint) are now implemented
  /// locally and are no longer listed here. Only account features remain
  /// gated — they need a backend (Supabase), see docs/AUTHENTICATION.md.
  static const Set<String> _comingSoon = {
    'auth.signIn',
    'auth.signUp',
    'auth.forgotPassword',
    'auth.deleteAccount',
  };

  static bool isAvailable(String key) => !_comingSoon.contains(key);
  static bool isComingSoon(String key) => _comingSoon.contains(key);
}

/// Small pill shown on tool cards / list rows for pending features.
class ComingSoonBadge extends StatelessWidget {
  const ComingSoonBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.14),
        borderRadius: AppRadius.pill == 999
            ? BorderRadius.circular(999)
            : AppRadius.smAll,
      ),
      child: Text(
        'Coming soon',
        style: TextStyle(
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
          color: AppColors.warning,
        ),
      ),
    );
  }
}

/// Full-panel "coming soon" explanation used inside a tool screen body.
class ComingSoonView extends StatelessWidget {
  const ComingSoonView({
    super.key,
    required this.title,
    required this.explanation,
    this.requirements = const [],
  });

  final String title;
  final String explanation;

  /// What needs to be configured to enable this (shown as a checklist).
  final List<String> requirements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColors.warning,
                  size: 34,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                explanation,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (requirements.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'To enable this feature:',
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final r in requirements)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 3, right: 6),
                                child: Icon(
                                  Icons.check_circle_outline,
                                  size: 15,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  r,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable dialog (spec §42). Never authenticates / performs the action.
Future<void> showComingSoonDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.hourglass_top_rounded, color: AppColors.warning),
      title: Text(title),
      content: Text(message),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}
