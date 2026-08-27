import 'package:flutter/material.dart';

import '../../core/constants/app_info.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/app_update_info.dart';

typedef LaunchUrlCallback = Future<void> Function(String? url);

/// Optional update prompt (spec §30): "New version available" with Update / Later.
Future<void> showOptionalUpdateDialog(
  BuildContext context,
  AppUpdateStatus status,
  LaunchUrlCallback onUpdate,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('New version available'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${AppInfo.appName} ${status.latestVersion} is available.\n'
            "You're on ${status.installedVersion}.",
          ),
          if (status.releaseNotes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text("What's new:", style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            for (final note in status.releaseNotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text('•  $note'),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Later'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            onUpdate(status.updateUrl);
          },
          child: const Text('Update now'),
        ),
      ],
    ),
  );
}

/// Mandatory update — blocks the app until updated (spec §30).
Future<void> showMandatoryUpdateScreen(
  BuildContext context,
  AppUpdateStatus status,
  LaunchUrlCallback onUpdate,
) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => PopScope(
        canPop: false,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.system_update_rounded, size: 56),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Update required',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'This version of ${AppInfo.appName} '
                        '(${status.installedVersion}) is no longer supported. '
                        'Please update to ${status.latestVersion} to continue.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => onUpdate(status.updateUrl),
                          child: const Text('Update now'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
