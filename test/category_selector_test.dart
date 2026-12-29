import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/screens/home_screen.dart';

import 'helpers/test_harness.dart';

String _label(AffirmationCategory c) => c.displayName;

/// Mimics Home: a tall vertical page with the selector partway down.
class _Page extends StatefulWidget {
  const _Page({required this.pageController, this.initial});

  final ScrollController pageController;
  final AffirmationCategory? initial;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  late AffirmationCategory? selected = widget.initial;
  final List<AffirmationCategory?> reported = [];

  void select(AffirmationCategory? c) => setState(() => selected = c);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        controller: widget.pageController,
        padding: const EdgeInsets.symmetric(horizontal: homeHorizontalInset),
        child: Column(
          children: [
            const SizedBox(height: 700),
            CategorySelector(
              selectedCategory: selected,
              onCategoryChanged: (c) async {
                reported.add(c);
                select(c);
              },
            ),
            const SizedBox(height: 1200),
          ],
        ),
      ),
    );
  }
}

Future<_PageState> _pump(
  WidgetTester tester, {
  required double width,
  required ScrollController page,
  AffirmationCategory? initial,
}) async {
  setLogicalSize(tester, width, height: 800);
  await tester.pumpWidget(MaterialApp(
    theme: testTheme(Brightness.light),
    home: _Page(pageController: page, initial: initial),
  ));
  await tester.pumpAndSettle();
  return tester.state<_PageState>(find.byType(_Page));
}

void _expectAllChipsVisible(WidgetTester tester) {
  expect(
      find.descendant(
        of: find.byType(CategorySelector),
        matching: find.byType(Wrap),
      ),
      findsOneWidget);
  expect(find.byKey(const ValueKey('category-scroll-hint')), findsNothing);

  final selector = tester.getRect(find.byType(CategorySelector));
  expect(tester.getRect(find.text('All')).left,
      greaterThanOrEqualTo(selector.left));
  for (final c in AffirmationCategory.values) {
    final r = tester.getRect(find.text(_label(c)));
    expect(r.left, greaterThanOrEqualTo(selector.left), reason: c.name);
    expect(r.right, lessThanOrEqualTo(selector.right), reason: c.name);
  }
}

void main() {
  setUpAll(loadRealisticFont);

  group('mobile width (360px)', () {
    testWidgets('all chips wrap into view with no clipped category',
        (tester) async {
      final page = ScrollController();
      await _pump(tester, width: 360, page: page);
      _expectAllChipsVisible(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('selecting a wrapped category keeps page offset stable',
        (tester) async {
      final page = ScrollController();
      final state = await _pump(tester, width: 360, page: page);
      page.jumpTo(400);
      await tester.pumpAndSettle();
      final pageOffsetBefore = page.offset;

      state.select(AffirmationCategory.values.last);
      await tester.pumpAndSettle();

      expect(page.offset, pageOffsetBefore,
          reason: 'Home page scroll position must not move');
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping chips reports the category and All reports null',
        (tester) async {
      final page = ScrollController();
      final state = await _pump(tester, width: 360, page: page);
      await tester.tap(find.text(_label(AffirmationCategory.confidence)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      final healing = find.text(_label(AffirmationCategory.healing));
      await tester.ensureVisible(healing);
      await tester.pumpAndSettle();
      await tester.tap(healing);
      await tester.pumpAndSettle();

      expect(state.reported, [
        AffirmationCategory.confidence,
        null,
        AffirmationCategory.healing,
      ]);
    });
  });

  group('home lane width (560px)', () {
    testWidgets('Healing and the other chips stay fully visible',
        (tester) async {
      final page = ScrollController();
      await _pump(tester, width: 560, page: page);
      _expectAllChipsVisible(tester);
    });
  });

  group('desktop width (1024px)', () {
    testWidgets('all chips wrap into view with no scroll hint', (tester) async {
      final page = ScrollController();
      await _pump(tester, width: 1024, page: page);
      _expectAllChipsVisible(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('selecting on desktop keeps page offset stable',
        (tester) async {
      final page = ScrollController();
      final state = await _pump(tester, width: 1024, page: page);
      page.jumpTo(300);
      await tester.pumpAndSettle();
      state.select(AffirmationCategory.money);
      await tester.pumpAndSettle();
      expect(page.offset, 300);
    });
  });
}
