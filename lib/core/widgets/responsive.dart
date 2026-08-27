import 'package:flutter/widgets.dart';

import '../theme/app_spacing.dart';

/// Layout breakpoints used across the app (spec §35).
enum FormFactor { mobile, tablet, desktop, largeDesktop }

class Breakpoints {
  const Breakpoints._();
  static const double tablet = 600;
  static const double desktop = 1024;
  static const double largeDesktop = 1440;

  static FormFactor of(double width) {
    if (width >= largeDesktop) return FormFactor.largeDesktop;
    if (width >= desktop) return FormFactor.desktop;
    if (width >= tablet) return FormFactor.tablet;
    return FormFactor.mobile;
  }
}

/// Provides the current [FormFactor] to descendants and a `select`-style helper.
class Responsive extends StatelessWidget {
  const Responsive({super.key, required this.builder});

  final Widget Function(BuildContext context, FormFactor form) builder;

  static FormFactor formOf(BuildContext context) =>
      Breakpoints.of(MediaQuery.sizeOf(context).width);

  static bool isMobile(BuildContext context) =>
      formOf(context) == FormFactor.mobile;

  static bool isDesktop(BuildContext context) {
    final f = formOf(context);
    return f == FormFactor.desktop || f == FormFactor.largeDesktop;
  }

  /// Pick a value per form factor, falling back to the nearest smaller one.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
    T? largeDesktop,
  }) {
    switch (formOf(context)) {
      case FormFactor.largeDesktop:
        return largeDesktop ?? desktop ?? tablet ?? mobile;
      case FormFactor.desktop:
        return desktop ?? tablet ?? mobile;
      case FormFactor.tablet:
        return tablet ?? mobile;
      case FormFactor.mobile:
        return mobile;
    }
  }

  static double gutter(BuildContext context) => value(
    context,
    mobile: AppSpacing.gutterMobile,
    tablet: AppSpacing.gutterTablet,
    desktop: AppSpacing.gutterDesktop,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        builder(context, Breakpoints.of(constraints.maxWidth)),
  );
}

/// Centres content and caps its width on large screens so text lines and cards
/// don't stretch uncomfortably wide.
class ContentBounds extends StatelessWidget {
  const ContentBounds({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
    this.padHorizontal = true,
  });

  final Widget child;
  final double maxWidth;
  final bool padHorizontal;

  @override
  Widget build(BuildContext context) {
    final gutter = Responsive.gutter(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padHorizontal ? gutter : 0),
          child: child,
        ),
      ),
    );
  }
}

/// Responsive grid of equal-width cells. Column count adapts to the form factor.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({
    super.key,
    required this.children,
    this.mobileColumns = 1,
    this.tabletColumns = 2,
    this.desktopColumns = 3,
    this.largeDesktopColumns = 4,
    this.spacing = AppSpacing.md,
    this.childAspectRatio = 3.4,
  });

  final List<Widget> children;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;
  final int largeDesktopColumns;
  final double spacing;
  final double childAspectRatio;

  @override
  Widget build(BuildContext context) {
    final columns = Responsive.value(
      context,
      mobile: mobileColumns,
      tablet: tabletColumns,
      desktop: desktopColumns,
      largeDesktop: largeDesktopColumns,
    );
    return GridView.builder(
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: children.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (context, i) => children[i],
    );
  }
}
