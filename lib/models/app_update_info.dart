import '../core/utils/app_version.dart';

/// Raw update configuration, typically fetched from a remote JSON file or
/// bundled asset. See docs/APP_UPDATE_SYSTEM.md for the production wiring.
class AppUpdateConfig {
  const AppUpdateConfig({
    required this.latestVersion,
    required this.minimumVersion,
    this.updateUrl,
    this.releaseNotes = const [],
  });

  final String latestVersion;
  final String minimumVersion;
  final String? updateUrl;
  final List<String> releaseNotes;

  factory AppUpdateConfig.fromJson(Map<String, dynamic> json) {
    return AppUpdateConfig(
      latestVersion: (json['latestVersion'] ?? json['latest_version'] ?? '')
          .toString(),
      minimumVersion: (json['minimumVersion'] ?? json['minimum_version'] ?? '')
          .toString(),
      updateUrl: (json['updateUrl'] ?? json['update_url'])?.toString(),
      releaseNotes:
          (json['releaseNotes'] ?? json['release_notes'] ?? const []) is List
          ? List<String>.from(
              (json['releaseNotes'] ?? json['release_notes'] ?? const []),
            )
          : const [],
    );
  }
}

enum UpdateRequirement {
  /// Installed version is current — nothing to do.
  upToDate,

  /// A newer version exists; the update is optional.
  optional,

  /// Installed version is below the minimum supported — block usage.
  mandatory,

  /// Config was missing or malformed — fail safe (treat as up to date).
  unknown,
}

/// Result of evaluating [AppUpdateConfig] against the installed version.
class AppUpdateStatus {
  const AppUpdateStatus({
    required this.requirement,
    required this.installedVersion,
    this.latestVersion,
    this.updateUrl,
    this.releaseNotes = const [],
  });

  final UpdateRequirement requirement;
  final AppVersion installedVersion;
  final AppVersion? latestVersion;
  final String? updateUrl;
  final List<String> releaseNotes;

  bool get updateAvailable =>
      requirement == UpdateRequirement.optional ||
      requirement == UpdateRequirement.mandatory;

  const AppUpdateStatus.unknown(this.installedVersion)
    : requirement = UpdateRequirement.unknown,
      latestVersion = null,
      updateUrl = null,
      releaseNotes = const [];
}
