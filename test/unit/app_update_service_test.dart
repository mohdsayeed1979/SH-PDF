import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/models/app_update_info.dart';
import 'package:sh_pdf/services/update/app_update_service.dart';

void main() {
  AppUpdateService service(String installed) =>
      AppUpdateService(installedVersion: installed);

  test('up to date when installed == latest', () {
    final status = service('1.0.0').evaluate(
      const AppUpdateConfig(latestVersion: '1.0.0', minimumVersion: '1.0.0'),
    );
    expect(status.requirement, UpdateRequirement.upToDate);
    expect(status.updateAvailable, isFalse);
  });

  test('optional when a newer version exists above the minimum', () {
    final status = service('1.0.0').evaluate(
      const AppUpdateConfig(latestVersion: '1.1.0', minimumVersion: '1.0.0'),
    );
    expect(status.requirement, UpdateRequirement.optional);
    expect(status.updateAvailable, isTrue);
  });

  test('mandatory when installed is below the minimum', () {
    final status = service('1.0.0').evaluate(
      const AppUpdateConfig(latestVersion: '2.0.0', minimumVersion: '1.5.0'),
    );
    expect(status.requirement, UpdateRequirement.mandatory);
    expect(status.updateAvailable, isTrue);
  });

  test('unknown when config is null', () {
    final status = service('1.0.0').evaluate(null);
    expect(status.requirement, UpdateRequirement.unknown);
  });

  test('unknown when latest version is malformed', () {
    final status = service('1.0.0').evaluate(
      const AppUpdateConfig(latestVersion: 'not-a-version', minimumVersion: ''),
    );
    expect(status.requirement, UpdateRequirement.unknown);
  });
}
