/// Spacing scale (in logical pixels). Use these instead of magic numbers so
/// padding/gaps stay consistent across every screen.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Max content width on large screens so text lines don't stretch too wide.
  static const double maxContentWidth = 1180;

  /// Horizontal page gutter per breakpoint.
  static const double gutterMobile = 16;
  static const double gutterTablet = 24;
  static const double gutterDesktop = 32;
}
