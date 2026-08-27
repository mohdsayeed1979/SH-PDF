import 'package:flutter/material.dart';

/// Centralized colour tokens for SH PDF.
///
/// Widgets must not hard-code `Color(0x...)` values — pull from here or from
/// `Theme.of(context).colorScheme`. Light and dark palettes are both defined so
/// the two themes stay visually consistent.
class AppColors {
  const AppColors._();

  // Brand
  static const Color brand = Color(0xFF2F6BFF); // primary action blue
  static const Color brandDark = Color(0xFF1E4FD1);
  static const Color brandContainer = Color(0xFFE5EDFF);

  // Accents used for tool category chips / icons
  static const Color convert = Color(0xFF2F6BFF);
  static const Color organize = Color(0xFF7A5AF8);
  static const Color edit = Color(0xFFF59E0B);
  static const Color security = Color(0xFF10B981);
  static const Color documents = Color(0xFFEF4444);
  static const Color student = Color(0xFF0EA5E9);

  // Semantic
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEEF1F6);
  static const Color lightOutline = Color(0xFFD9DEE7);
  static const Color lightTextPrimary = Color(0xFF1A1D24);
  static const Color lightTextSecondary = Color(0xFF5B6472);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF0F1117);
  static const Color darkSurface = Color(0xFF171A21);
  static const Color darkSurfaceVariant = Color(0xFF20242D);
  static const Color darkOutline = Color(0xFF323844);
  static const Color darkTextPrimary = Color(0xFFF2F4F8);
  static const Color darkTextSecondary = Color(0xFF9AA3B2);
}
