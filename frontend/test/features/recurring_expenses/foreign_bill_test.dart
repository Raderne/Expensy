import 'package:dio/dio.dart';
import 'package:expensy/core/data/categories_repository.dart';
import 'package:expensy/core/models/category.dart';
import 'package:expensy/features/recurring_confirmations/domain/pending_occurrence.dart';
import 'package:expensy/features/recurring_confirmations/presentation/confirmation_modal.dart';
import 'package:expensy/features/recurring_expenses/application/currencies_controller.dart';
import 'package:expensy/features/recurring_expenses/application/recurring_expenses_controller.dart';
import 'package:expensy/features/recurring_expenses/data/recurring_expenses_repository.dart';
import 'package:expensy/features/recurring_expenses/domain/recurring_expense.dart';
import 'package:expensy/features/recurring_expenses/presentation/widgets/edit_recurring_expense_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _rule(Map<String, dynamic> extra) => {
  'id': 'r1',
  'label': 'Claude',
  'amount': 24,
  'categoryId': 'c1',
  'categoryKey': 'subscriptions',
  'categoryLabel': 'Subscriptions',
  'categoryColor': '#FBBF24',
  'frequency': 'MONTHLY',
  'intervalDays': null,
  'anchorDate': '2026-12-05T00:00:00.000Z',
  ...extra,
};

class _Repo extends RecurringExpensesRepository {
  _Repo() : super(Dio());
  (double, String)? saved;

  @override
  Future<Currencies> currencies() async =>
      const Currencies(rates: {'USD': 10.25, 'EUR': 11.0, 'XOF': 0.0168});

  @override
  Future<List<String>> selectCurrencies(List<String> currencies) async =>
      currencies;

  @override
  @override
  Future<RecurringExpense> update({
    required String id,
    String? label,
    double? amount,
    String? currency,
    String? categoryId,
    RecurrenceFrequency? frequency,
    int? intervalDays,
    bool clearIntervalDays = false,
    DateTime? anchorDate,
    bool? isActive,
    List<dynamic>? shares,
  }) async {
    saved = (amount!, currency!);
    return RecurringExpense.fromJson(_rule({'currency': currency}));
  }
}

void main() {
  test('totals use the dirham cost, and old servers still read', () {
    final usd = RecurringExpense.fromJson(
      _rule({'currency': 'USD', 'baseAmount': 246}),
    );
    final old = RecurringExpense.fromJson(_rule({}));
    expect(old.currency, 'MAD');
    expect(old.baseAmount, 24);
    expect([usd, old].activeMonthlyTotal, 270);
  });

  testWidgets('a bill can be switched to dollars or an added currency', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = _Repo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recurringExpensesRepositoryProvider.overrideWithValue(repo),
          categoriesViewProvider.overrideWithValue(
            const AsyncData([
              Category(
                id: 'c1',
                key: 'subscriptions',
                label: 'Subscriptions',
                abbr: 'SU',
                color: '#FBBF24',
                bgTint: '#FEF3C7',
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: EditRecurringExpenseSheet(
              existing: RecurringExpense.fromJson(_rule({})),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('About'), findsNothing);

    await tester.tap(find.bySemanticsLabel('US dollar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('About 246.00\u00A0DH today'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Euro isn't offered until it is added.
    expect(find.text('€'), findsNothing);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('100 XOF = 1.68\u00A0DH'), findsOneWidget);
    await tester.tap(find.text('Euro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Euro'));
    await tester.pumpAndSettle();
    expect(find.textContaining('About 264.00\u00A0DH today'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pump();
    expect(repo.saved, (24.0, 'EUR'));
  });

  testWidgets('confirming a dollar bill records the dirhams typed', (
    tester,
  ) async {
    ConfirmationResult? result;
    final due = DateTime(2026, 12, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showConfirmationModal(
              context,
              occurrence: PendingOccurrence(
                id: 'o1',
                type: OccurrenceType.expense,
                label: 'Claude',
                amount: 246,
                originalAmount: 24,
                currency: 'USD',
                scheduledFor: due,
                dueAt: due,
                categoryKey: 'subscriptions',
                categoryColor: '#FBBF24',
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Estimated for \$24.'), findsOneWidget);
    expect(find.text('246.00'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '249.10');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect((result! as ConfirmResult).amount, 249.1);
  });
}
