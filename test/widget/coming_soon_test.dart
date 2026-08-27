import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/widgets/coming_soon.dart';

void main() {
  testWidgets('ComingSoonBadge renders its label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ComingSoonBadge())),
    );
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('showComingSoonDialog shows the message and dismisses', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showComingSoonDialog(
                context,
                title: 'Sign in',
                message: 'Account sync will be available soon.',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Account sync will be available soon.'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Account sync will be available soon.'), findsNothing);
  });

  test('FeatureAvailability gates only account features now', () {
    expect(FeatureAvailability.isComingSoon('auth.signIn'), isTrue);
    expect(FeatureAvailability.isComingSoon('auth.deleteAccount'), isTrue);
    // Document conversions are implemented locally — no longer coming soon.
    expect(FeatureAvailability.isComingSoon('convert.officeToPdf'), isFalse);
    expect(FeatureAvailability.isAvailable('merge_pdf'), isTrue);
  });
}
