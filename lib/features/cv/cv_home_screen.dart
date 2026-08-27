import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/services_scope.dart';
import '../../core/routing/route_names.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../shell/app_shell.dart';

/// CV Services hub (spec §21).
class CvHomeScreen extends StatelessWidget {
  const CvHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cv = ServicesScope.of(context).cv.load();
    final theme = Theme.of(context);

    return ShellPage(
      title: 'CV Services',
      slivers: [
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            borderRadius: AppRadius.xlAll,
            color: AppColors.documents.withValues(alpha: 0.10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Build a professional CV',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                cv.isEmpty
                    ? 'Add your details once, then export to a polished PDF in any template.'
                    : 'Saved for ${cv.fullName.isEmpty ? 'you' : cv.fullName}. '
                          'Update your details or export a new PDF.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _CvAction(
          icon: Icons.edit_note_rounded,
          title: 'Edit CV',
          subtitle: 'Personal info, experience, education, skills and more',
          onTap: () => context.push(Routes.tool('edit_cv')),
        ),
        const SizedBox(height: AppSpacing.sm),
        _CvAction(
          icon: Icons.auto_awesome_rounded,
          title: 'Design CV',
          subtitle: 'Pick a template and export to a printable PDF',
          onTap: () => context.push(Routes.tool('design_cv')),
        ),
      ],
    );
  }
}

class _CvAction extends StatelessWidget {
  const _CvAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: CircleAvatar(
          backgroundColor: AppColors.documents.withValues(alpha: 0.12),
          child: Icon(icon, color: AppColors.documents),
        ),
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
