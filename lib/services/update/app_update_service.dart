import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../core/constants/app_info.dart';
import '../../core/utils/app_version.dart';
import '../../models/app_update_info.dart';

/// Source of the update configuration. Swap [AssetUpdateConfigSource] for a
/// remote implementation (HTTP fetch of a JSON file, Firebase Remote Config,
/// Supabase table, Play/App Store lookup) in production — see
/// docs/APP_UPDATE_SYSTEM.md.
abstract interface class UpdateConfigSource {
  Future<AppUpdateConfig?> fetch();
}

/// Reads `assets/app_update.json` bundled with the app. Useful for local
/// testing and as a safe default when no remote source is configured.
class AssetUpdateConfigSource implements UpdateConfigSource {
  const AssetUpdateConfigSource({this.assetPath = 'assets/app_update.json'});

  final String assetPath;

  @override
  Future<AppUpdateConfig?> fetch() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AppUpdateConfig.fromJson(json);
    } catch (_) {
      return null; // missing/malformed → treated as "unknown" downstream
    }
  }
}

/// Centralised update checker (spec §30–31). Pure logic: given the installed
/// version and a config, decides whether to prompt, and whether the update is
/// mandatory.
class AppUpdateService {
  AppUpdateService({
    UpdateConfigSource? source,
    String installedVersion = AppInfo.version,
  }) : _source = source ?? const AssetUpdateConfigSource(),
       _installed =
           AppVersion.tryParse(installedVersion) ?? const AppVersion(0, 0, 0);

  final UpdateConfigSource _source;
  final AppVersion _installed;

  AppVersion get installedVersion => _installed;

  Future<AppUpdateStatus> check() async {
    final config = await _source.fetch();
    return evaluate(config);
  }

  /// Pure evaluation, exposed for unit tests.
  AppUpdateStatus evaluate(AppUpdateConfig? config) {
    if (config == null) return AppUpdateStatus.unknown(_installed);

    final latest = AppVersion.tryParse(config.latestVersion);
    final minimum = AppVersion.tryParse(config.minimumVersion);
    if (latest == null) return AppUpdateStatus.unknown(_installed);

    UpdateRequirement requirement;
    if (minimum != null && _installed < minimum) {
      requirement = UpdateRequirement.mandatory;
    } else if (_installed < latest) {
      requirement = UpdateRequirement.optional;
    } else {
      requirement = UpdateRequirement.upToDate;
    }

    return AppUpdateStatus(
      requirement: requirement,
      installedVersion: _installed,
      latestVersion: latest,
      updateUrl: config.updateUrl,
      releaseNotes: config.releaseNotes,
    );
  }
}
