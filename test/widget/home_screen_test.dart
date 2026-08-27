import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/widgets/tool_card.dart';
import 'package:sh_pdf/features/home/home_screen.dart';

import '../support/harness.dart';

void main() {
  testWidgets('Home renders without layout errors and shows tools', (
    tester,
  ) async {
    await tester.pumpTestApp(const HomeScreen());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.byType(ToolCard), findsWidgets);

    // Scroll down and confirm a lower category header builds too.
    await tester.scrollUntilVisible(
      find.text('Security'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Security'), findsOneWidget);
  });
}
