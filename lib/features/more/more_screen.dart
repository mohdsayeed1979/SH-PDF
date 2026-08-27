import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_info.dart';
import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_notifier.dart';
import '../shell/app_shell.dart';
import '../update/update_controller.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();

    return ShellPage(
      title: 'More',
      slivers: [
        const SizedBox(height: AppSpacing.sm),
        _tile(
          context,
          icon: Icons.school_rounded,
          title: 'Student Services',
          subtitle: 'Curated tools for coursework',
          onTap: () => context.push(Routes.student),
        ),
        _tile(
          context,
          icon: Icons.badge_rounded,
          title: 'CV Services',
          subtitle: 'Edit and export your CV',
          onTap: () => context.go(Routes.cv),
        ),
        _tile(
          context,
          icon: Icons.folder_rounded,
          title: 'Documents',
          subtitle: 'Recent activity and favourites',
          onTap: () => context.go(Routes.documents),
        ),
        const Divider(height: AppSpacing.xl),
        _tile(
          context,
          icon: Icons.person_outline_rounded,
          title: 'Account',
          subtitle: auth.isGuest ? 'Using guest mode' : auth.user.email ?? '',
          onTap: () => context.push(Routes.account),
        ),
        _tile(
          context,
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'Appearance, language and more',
          onTap: () => context.push(Routes.settings),
        ),
        _tile(
          context,
          icon: Icons.system_update_rounded,
          title: 'Check for updates',
          subtitle: 'Current version ${AppInfo.version}',
          onTap: () => context.read<UpdateController>().checkNow(context),
        ),
        _tile(
          context,
          icon: Icons.info_outline_rounded,
          title: 'About SH PDF',
          subtitle: 'Version, privacy and terms',
          onTap: () => context.push(Routes.about),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
