import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/app_update_info.dart';
import '../../services/preferences/preferences_service.dart';
import '../../services/update/app_update_service.dart';
import 'update_dialogs.dart';

/// Owns the update check + prompt flow (spec §30–31). Held as a Provider so any
/// screen can trigger a manual check, and `App` can run the automatic check on
/// first frame.
class UpdateController extends ChangeNotifier {
  UpdateController(this._service, this._prefs);

  final AppUpdateService _service;
  final PreferencesService _prefs;

  AppUpdateStatus? _status;
  AppUpdateStatus? get status => _status;

  /// Called once on startup. Shows a mandatory screen if required, or a
  /// one-time optional prompt per version.
  Future<void> checkOnStartup(BuildContext context) async {
    final status = await _service.check();
    _status = status;
    notifyListeners();
    if (!context.mounted) return;

    switch (status.requirement) {
      case UpdateRequirement.mandatory:
        await showMandatoryUpdateScreen(context, status, _launch);
      case UpdateRequirement.optional:
        final last = _prefs.getLastUpdatePromptVersion();
        if (last != status.latestVersion?.toString()) {
          await _prefs.setLastUpdatePromptVersion(
            status.latestVersion?.toString() ?? '',
          );
          if (context.mounted) {
            await showOptionalUpdateDialog(context, status, _launch);
          }
        }
      case UpdateRequirement.upToDate:
      case UpdateRequirement.unknown:
        break;
    }
  }

  /// Manual "Check for updates" from Settings / More.
  Future<void> checkNow(BuildContext context) async {
    final status = await _service.check();
    _status = status;
    notifyListeners();
    if (!context.mounted) return;

    switch (status.requirement) {
      case UpdateRequirement.mandatory:
        await showMandatoryUpdateScreen(context, status, _launch);
      case UpdateRequirement.optional:
        await showOptionalUpdateDialog(context, status, _launch);
      case UpdateRequirement.upToDate:
        _snack(context, "You're on the latest version.");
      case UpdateRequirement.unknown:
        _snack(context, 'Update information is unavailable right now.');
    }
  }

  Future<void> _launch(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
