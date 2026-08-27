import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/account_screen.dart';
import '../../features/account/auth_screens.dart';
import '../../features/cv/cv_home_screen.dart';
import '../../features/documents/documents_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/more/more_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/about_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/student/student_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/tools/all_tools_screen.dart';
import '../../features/tools/tool_screen_registry.dart';
import 'route_names.dart';

/// Central go_router configuration. A [ShellRoute] hosts the five primary tabs;
/// tool screens and settings/account push on top as full pages.
GoRouter createRouter() {
  return GoRouter(
    initialLocation: Routes.home,
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: Routes.home,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HomeScreen()),
          ),
          GoRoute(
            path: Routes.tools,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AllToolsScreen()),
          ),
          GoRoute(
            path: Routes.documents,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DocumentsScreen()),
          ),
          GoRoute(
            path: Routes.cv,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CvHomeScreen()),
          ),
          GoRoute(
            path: Routes.more,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: MoreScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '${Routes.toolBase}/:${Routes.toolParam}',
        builder: (context, state) =>
            buildToolScreen(state.pathParameters[Routes.toolParam] ?? ''),
      ),
      GoRoute(
        path: Routes.search,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: Routes.student,
        builder: (context, state) => const StudentScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: Routes.about,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: Routes.account,
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const AuthScreen(mode: AuthMode.signIn),
      ),
      GoRoute(
        path: Routes.signUp,
        builder: (context, state) => const AuthScreen(mode: AuthMode.signUp),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (context, state) =>
            const AuthScreen(mode: AuthMode.forgotPassword),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('Page not found: ${state.uri}')),
    ),
  );
}
