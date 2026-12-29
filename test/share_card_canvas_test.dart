import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/widgets/share_card_canvas.dart';

void main() {
  const affirmation = Affirmation(
    id: 'share_card',
    text: 'I am resilient when builds fail. Each fix makes me stronger.',
    categories: [AffirmationCategory.discipline],
  );

  testWidgets('share card shows the line, category, and quiet footer',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 450,
              child: ShareCardCanvas(
                affirmation: affirmation,
                categoryLabel: 'Discipline',
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('POSITIVE PHILL'), findsOneWidget);
    expect(find.text('Discipline'), findsOneWidget);
    expect(find.text(affirmation.text), findsOneWidget);
    expect(find.text('A quieter start'), findsOneWidget);
  });
}
