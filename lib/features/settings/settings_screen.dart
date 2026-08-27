import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_info.dart';
import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/coming_soon.dart';
import '../../state/app_settings.dart';
import '../../state/auth_notifier.dart';
import '../update/update_controller.dart';

/// Settings (spec §29).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final auth = context.watch<AuthNotifier>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          children: [
            _header(context, 'Appearance'),
            RadioGroup<ThemeMode>(
              groupValue: settings.themeMode,
              onChanged: (v) => settings.setThemeMode(v ?? ThemeMode.system),
              child: const Column(
                children: [
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.system,
                    title: Text('System default'),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    title: Text('Light'),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    title: Text('Dark'),
                  ),
                ],
              ),
            ),
            const Divider(),
            _header(context, 'Language'),
            RadioGroup<Locale?>(
              groupValue: settings.locale,
              onChanged: settings.setLocale,
              child: const Column(
                children: [
                  RadioListTile<Locale?>(
                    value: null,
                    title: Text('System default'),
                  ),
                  RadioListTile<Locale?>(
                    value: Locale('en'),
                    title: Text('English'),
                  ),
                  RadioListTile<Locale?>(
                    value: Locale('ar'),
                    title: Text('العربية (Arabic) — RTL'),
                  ),
                ],
              ),
            ),
            const Divider(),
            _header(context, 'Account'),
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: Text(
                auth.isGuest ? 'Guest mode' : auth.user.email ?? 'Signed in',
              ),
              subtitle: const Text('Sign in / sign up'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.account),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Delete account'),
              subtitle: const Text(
                'Available when account services are enabled',
              ),
              trailing: const ComingSoonBadge(compact: true),
              onTap: () => showComingSoonDialog(
                context,
                title: 'Delete account',
                message:
                    'Account deletion will be available once SH PDF account '
                    'services are connected. In guest mode there is no account '
                    'to delete — clearing app data removes everything stored '
                    'on this device.',
              ),
            ),
            const Divider(),
            _header(context, 'App'),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('App version'),
              subtitle: Text(
                '${AppInfo.version} (build ${AppInfo.buildNumber})',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.system_update_rounded),
              title: const Text('Check for updates'),
              onTap: () => context.read<UpdateController>().checkNow(context),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy Policy'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 16),
              onTap: () => context.push(Routes.about),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Terms'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 16),
              onTap: () => context.push(Routes.about),
            ),
            ListTile(
              leading: const Icon(Icons.help_outline_rounded),
              title: const Text('About SH PDF'),
              onTap: () => context.push(Routes.about),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.md,
      AppSpacing.lg,
      AppSpacing.xs,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}
