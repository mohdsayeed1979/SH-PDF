/// Centralized application identity and version information.
///
/// The version string here is kept in sync with `pubspec.yaml` (`version:`).
/// [AppUpdateService] compares [version] against a remote/config value to
/// decide whether an update should be offered. See docs/APP_UPDATE_SYSTEM.md.
class AppInfo {
  const AppInfo._();

  /// Product name used for branding everywhere in the UI.
  static const String appName = 'SH PDF';

  /// Short tagline shown on the home dashboard and about screen.
  static const String tagline = 'Everything you need for PDFs and documents';

  /// Semantic version of the shipped build. Keep in sync with pubspec.yaml.
  static const String version = '1.1.0';

  /// Build number. Keep in sync with pubspec.yaml (`version: x.y.z+build`).
  static const int buildNumber = 2;

  /// Application id / bundle id root.
  static const String packageId = 'com.shpdf.sh_pdf';

  /// Support / feedback contact surfaced on the About screen.
  static const String supportEmail = 'support@shpdf.app';

  /// Placeholder URLs. Replaced with production URLs before release.
  static const String privacyPolicyUrl = 'https://shpdf.app/privacy';
  static const String termsUrl = 'https://shpdf.app/terms';
  static const String websiteUrl = 'https://shpdf.app';
}
