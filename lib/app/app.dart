import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_info.dart';
import '../core/routing/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/update/update_controller.dart';
import '../l10n/app_localizations.dart';
import '../state/app_settings.dart';

/// Root widget. Wires theme + locale from [AppSettings], builds the router once,
/// and kicks off the startup update check after the first frame.
class ShPdfApp extends StatefulWidget {
  const ShPdfApp({super.key});

  @override
  State<ShPdfApp> createState() => _ShPdfAppState();
}

class _ShPdfAppState extends State<ShPdfApp> {
  final GoRouter _router = createRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _router.routerDelegate.navigatorKey.currentContext;
      if (ctx != null) {
        // Fire and forget; failures degrade to "no update".
        ctx.read<UpdateController>().checkOnStartup(ctx);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();

    return MaterialApp.router(
      title: AppInfo.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
      builder: (context, child) {
        // Clamp text scaling so large accessibility settings never break layout.
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.3,
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
