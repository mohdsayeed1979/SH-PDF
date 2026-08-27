import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/responsive.dart';

class ShellDestination {
  const ShellDestination(this.route, this.label, this.icon, this.selectedIcon);
  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = <ShellDestination>[
  ShellDestination(
    Routes.home,
    'Home',
    Icons.home_outlined,
    Icons.home_rounded,
  ),
  ShellDestination(
    Routes.tools,
    'Tools',
    Icons.grid_view_outlined,
    Icons.grid_view_rounded,
  ),
  ShellDestination(
    Routes.documents,
    'Documents',
    Icons.folder_outlined,
    Icons.folder_rounded,
  ),
  ShellDestination(Routes.cv, 'CV', Icons.badge_outlined, Icons.badge_rounded),
  ShellDestination(
    Routes.more,
    'More',
    Icons.more_horiz_rounded,
    Icons.more_horiz_rounded,
  ),
];

/// Adaptive navigation container (spec §35, §43): bottom bar on mobile,
/// navigation rail on tablet/desktop.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  int get _index {
    final match = _destinations.indexWhere(
      (d) => d.route == Routes.home
          ? location == '/'
          : location.startsWith(d.route),
    );
    return match < 0 ? 0 : match;
  }

  void _go(BuildContext context, int i) => context.go(_destinations[i].route);

  @override
  Widget build(BuildContext context) {
    final useRail = !Responsive.isMobile(context);

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (i) => _go(context, i),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => _go(context, i),
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

/// Shared page wrapper for shell screens: an app bar with the SH PDF title,
/// consistent scroll + max width.
class ShellPage extends StatelessWidget {
  const ShellPage({
    super.key,
    required this.title,
    required this.slivers,
    this.actions,
  });

  final String title;
  final List<Widget> slivers;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(floating: true, title: Text(title), actions: actions),
            SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.gutter(context),
              ).add(const EdgeInsets.only(bottom: AppSpacing.xxl)),
              sliver: SliverList(delegate: SliverChildListDelegate(slivers)),
            ),
          ],
        ),
      ),
    );
  }
}
