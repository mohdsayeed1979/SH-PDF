import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sh_pdf/app/services_scope.dart';
import 'package:sh_pdf/services/preferences/preferences_service.dart';
import 'package:sh_pdf/state/app_settings.dart';
import 'package:sh_pdf/state/auth_notifier.dart';
import 'package:sh_pdf/state/favorites_notifier.dart';
import 'package:sh_pdf/state/recent_files_notifier.dart';

/// Wraps [child] in the same service + provider scope the real app uses, backed
/// by an in-memory SharedPreferences.
Future<Widget> buildTestApp(Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await PreferencesService.create();
  final services = AppServices(preferences: prefs);

  return ServicesScope(
    services: services,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettings(prefs)),
        ChangeNotifierProvider(create: (_) => AuthNotifier(services.auth)),
        ChangeNotifierProvider(
          create: (_) => FavoritesNotifier(services.favorites),
        ),
        ChangeNotifierProvider(
          create: (_) => RecentFilesNotifier(services.recentFiles),
        ),
      ],
      child: MaterialApp(home: child),
    ),
  );
}

extension PumpX on WidgetTester {
  Future<void> pumpTestApp(Widget child) async {
    await pumpWidget(await buildTestApp(child));
    await pump();
  }
}
