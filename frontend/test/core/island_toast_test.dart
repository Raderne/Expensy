import 'package:expensy/core/widgets/island_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpHost(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Stack(
        children: [
          const SizedBox.expand(),
          IslandToastHost(key: IslandToast.hostKey),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('opens, holds, then closes by itself', (tester) async {
    await _pumpHost(tester);
    expect(find.text('Saved'), findsNothing);

    IslandToast.show('Saved');
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);

    // Past the hold time and the close animation it is gone.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('a new message replaces the one showing', (tester) async {
    await _pumpHost(tester);

    IslandToast.show('First');
    await tester.pumpAndSettle();
    IslandToast.show('Second', tone: IslandTone.error);
    await tester.pumpAndSettle();

    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('tapping closes it early', (tester) async {
    await _pumpHost(tester);

    IslandToast.show('Tap me');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap me'));
    await tester.pumpAndSettle();

    expect(find.text('Tap me'), findsNothing);
  });
}
