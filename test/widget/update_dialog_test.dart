import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/utils/app_version.dart';
import 'package:sh_pdf/models/app_update_info.dart';
import 'package:sh_pdf/features/update/update_dialogs.dart';

void main() {
  testWidgets('optional update dialog shows version + release notes', (
    tester,
  ) async {
    const status = AppUpdateStatus(
      requirement: UpdateRequirement.optional,
      installedVersion: AppVersion(1, 0, 0),
      latestVersion: AppVersion(1, 1, 0),
      updateUrl: 'https://example.com',
      releaseNotes: ['Improved PDF processing', 'Bug fixes'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () =>
                  showOptionalUpdateDialog(context, status, (_) async {}),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('New version available'), findsOneWidget);
    expect(find.textContaining('1.1.0'), findsWidgets);
    expect(find.text('•  Improved PDF processing'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('mandatory update screen blocks back navigation', (tester) async {
    const status = AppUpdateStatus(
      requirement: UpdateRequirement.mandatory,
      installedVersion: AppVersion(1, 0, 0),
      latestVersion: AppVersion(2, 0, 0),
      updateUrl: 'https://example.com',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () =>
                showMandatoryUpdateScreen(context, status, (_) async {}),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);
  });
}
