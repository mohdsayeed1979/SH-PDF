import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/coming_soon.dart';
import '../../state/auth_notifier.dart';

/// Account overview (spec §26–28). Guest mode is fully functional; credentialed
/// features show a clear "coming soon" state and never fake authentication.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        auth.isGuest
                            ? Icons.person_outline_rounded
                            : Icons.person_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.isGuest
                                ? 'Guest'
                                : (auth.user.name ??
                                      auth.user.email ??
                                      'Signed in'),
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            auth.isGuest
                                ? 'All tools work without an account'
                                : (auth.user.email ?? ''),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => context.push(Routes.signIn),
              icon: const Icon(Icons.login_rounded),
              label: const Text('Sign in'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => context.push(Routes.signUp),
              icon: const Icon(Icons.person_add_alt_rounded),
              label: const Text('Create account'),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Sign in, sign up and cloud sync are coming soon. Guest '
                      'mode gives you every tool today, stored only on this device.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: AppSpacing.xxl),
            ListTile(
              contentPadding: EdgeInsets.zero,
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
                    'Account deletion (with confirmation, re-authentication and '
                    'full data removal) will be available once SH PDF account '
                    'services are connected.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
