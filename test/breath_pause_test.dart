import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/widgets/breath_pause.dart';

void main() {
  testWidgets('Continue ends the breath pause', (tester) async {
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BreathPause(
            busyBackdrop: false,
            onContinue: () => continued = true,
          ),
        ),
      ),
    );

    expect(find.text('One breath'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(continued, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
