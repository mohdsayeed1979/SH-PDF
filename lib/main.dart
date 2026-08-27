import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/services_scope.dart';
import 'services/preferences/preferences_service.dart';
import 'state/app_settings.dart';
import 'state/auth_notifier.dart';
import 'state/favorites_notifier.dart';
import 'state/recent_files_notifier.dart';
import 'features/update/update_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await PreferencesService.create();
  final services = AppServices(preferences: prefs);

  runApp(
    ServicesScope(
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
          ChangeNotifierProvider(
            create: (_) => UpdateController(services.update, prefs),
          ),
        ],
        child: const ShPdfApp(),
      ),
    ),
  );
}
