import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/widgets/affirmation_glow.dart';
import 'package:positive_phill/widgets/ambient_sparkle_field.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

import 'helpers/test_harness.dart';

void main() {
  testWidgets('sparkle field paints and settles under widget tests',
      (tester) async {
    setLogicalSize(tester, 390);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AmbientSparkleField(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AmbientSparkleField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduce motion keeps the glow still and the line visible',
      (tester) async {
    StorageService.reduceMotion.value = true;
    addTearDown(() => StorageService.reduceMotion.value = false);
    setLogicalSize(tester, 390);
    await tester.pumpWidget(
      ReduceMotion(
        child: MaterialApp(
          builder: ReduceMotion.appBuilder,
          home: const Scaffold(
            body: AffirmationGlow(
              line: 'I am calm.',
              child: Center(child: Text('I am calm.')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('I am calm.'), findsOneWidget);
    expect(ReduceMotion.loopingOf(tester.element(find.text('I am calm.'))),
        isFalse);
    expect(tester.takeException(), isNull);
  });
}
