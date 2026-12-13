import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:expensy/core/cache/http_cache.dart';
import 'package:expensy/core/data/categories_repository.dart';
import 'package:expensy/core/models/category.dart';
import 'package:expensy/core/sync/outbox.dart';
import 'package:expensy/features/add_expense/application/add_expense_controller.dart';
import 'package:expensy/features/add_expense/data/receipt_photos.dart';
import 'package:expensy/features/add_expense/data/receipt_repository.dart';
import 'package:expensy/features/add_expense/domain/receipt.dart';
import 'package:expensy/features/add_expense/presentation/add_expense_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

class _Photos extends ReceiptPhotos {
  const _Photos();
  @override
  Future<Uint8List?> take() async => Uint8List(8);
  @override
  Future<Uint8List?> choose() async => null; // backed out
  @override
  Future<Uint8List> shrink(Uint8List photo) async => photo;
}

class _Repo implements ReceiptRepository {
  Completer<ReceiptScan> next = Completer();
  @override
  Future<ReceiptScan> read(Uint8List jpeg, {CancelToken? cancel}) =>
      next.future;
}

final _scan = ReceiptScan.fromJson(const {
  'amount': 187.4,
  'originalAmount': 187.4,
  'currency': 'MAD',
  'options': <dynamic>[],
  'date': '2026-01-05',
  'note': 'Groceries at Epicerie Atlas',
  'categoryId': 'c1',
});

Future<(_Repo, ProviderContainer)> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _Repo();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        httpCacheProvider.overrideWithValue(InMemoryHttpCache()),
        outboxProvider.overrideWithValue(InMemoryOutbox()),
        receiptPhotosProvider.overrideWithValue(const _Photos()),
        receiptRepositoryProvider.overrideWithValue(repo),
        categoriesViewProvider.overrideWithValue(
          const AsyncData([
            Category(
              id: 'c1',
              key: 'food',
              label: 'Food',
              abbr: 'FD',
              color: '#F56B1E',
              bgTint: '#FEF0E8',
            ),
          ]),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AddExpenseScreen(embedded: true)),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return (
    repo,
    ProviderScope.containerOf(tester.element(find.byType(AddExpenseScreen))),
  );
}

Future<void> _startScan(WidgetTester tester) async {
  await tester.tap(find.text('Scan receipt'));
  await tester.pump();
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('a scan fills the form and can be corrected', (tester) async {
    final (repo, container) = await _pump(tester);
    await _startScan(tester);
    expect(find.text('Reading your receipt'), findsOneWidget);

    repo.next.complete(_scan);
    await _settle(tester);
    expect(find.text('Save 187.40\u00A0DH'), findsOneWidget);
    expect(find.text('Groceries at Epicerie Atlas'), findsOneWidget);
    expect(find.text('from receipt'), findsNWidgets(2));
    expect(find.text('Today'), findsNothing);
    expect(find.text('Scan receipt'), findsNothing);

    await tester.enterText(find.byType(TextField).last, 'Olive oil');
    await _settle(tester);
    final state = container.read(addExpenseControllerProvider);
    expect(state.note, 'Olive oil');
    expect(state.date, DateTime(2026, 1, 5));
    expect(find.text('from receipt'), findsOneWidget); // the category still is
    expect(tester.takeException(), isNull);
  });

  testWidgets('asks which total was paid when unsure', (tester) async {
    final (repo, container) = await _pump(tester);
    await _startScan(tester);
    repo.next.complete(
      const ReceiptScan(
        amount: 187.4,
        originalAmount: 187.4,
        currency: 'MAD',
        note: '',
        options: [
          (label: 'Total', amount: 187.4),
          (label: 'Cash given', amount: 200),
        ],
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('Cash given'));
    await _settle(tester);
    expect(container.read(addExpenseControllerProvider).amount, '200');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a dollar receipt shows its price and how to correct it', (
    tester,
  ) async {
    final (repo, _) = await _pump(tester);
    await _startScan(tester);
    repo.next.complete(
      const ReceiptScan(
        amount: 137.07,
        originalAmount: 13.5,
        currency: 'USD',
        note: '',
      ),
    );
    await _settle(tester);
    expect(find.textContaining("\$13.50 at today's rate"), findsOneWidget);
  });

  testWidgets('an unreadable photo can be retaken or typed instead', (
    tester,
  ) async {
    final (repo, _) = await _pump(tester);
    await _startScan(tester);
    repo.next.completeError(const ReceiptException(ReceiptProblem.unreadable));
    await _settle(tester);
    expect(find.text('We could not read this'), findsOneWidget);
    expect(find.text('Take it again'), findsOneWidget);

    await tester.tap(find.text('Type it instead'));
    await _settle(tester);
    expect(find.text('Scan receipt'), findsOneWidget);
  });

  testWidgets('typing instead ignores a result that comes late', (
    tester,
  ) async {
    final (repo, container) = await _pump(tester);
    await _startScan(tester);
    await tester.tap(find.text('Type it instead'));
    repo.next.complete(_scan);
    await _settle(tester);
    expect(container.read(addExpenseControllerProvider).amount, '0');
  });

  testWidgets('backing out of the gallery changes nothing', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('From photos'));
    await _settle(tester);
    expect(find.text('Scan receipt'), findsOneWidget);
  });

  testWidgets('big photos are shrunk, keeping their shape', (tester) async {
    final photo = img.encodePng(img.Image(width: 2000, height: 4000));
    final jpeg = await tester.runAsync(
      () => const ReceiptPhotos().shrink(photo),
    );
    final out = img.decodeJpg(jpeg!)!;
    expect(out.width * out.height, lessThanOrEqualTo(3010000));
    expect(out.height / out.width, closeTo(2, 0.01));
  });
}
