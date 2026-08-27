import 'package:flutter/material.dart';

/// Elevation / shadow tokens. Subtle by design — no heavy drop shadows.
class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x14101828), blurRadius: 16, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x1F101828), blurRadius: 28, offset: Offset(0, 12)),
  ];

  static const List<BoxShadow> none = [];
}
