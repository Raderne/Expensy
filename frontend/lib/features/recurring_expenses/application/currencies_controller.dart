import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money.dart';
import '../data/recurring_expenses_repository.dart';

@immutable
class Currencies {
  /// What the user added to [kDefaultCurrencies].
  final List<String> selected;

  /// Dirhams one unit is likely to cost, for every currency there is a rate for.
  final Map<String, double> rates;

  const Currencies({this.selected = const [], this.rates = const {}});

  factory Currencies.fromJson(Map<String, dynamic> json) => Currencies(
    selected: (json['selected'] as List<dynamic>).cast<String>(),
    rates: {
      for (final r
          in (json['rates'] as List<dynamic>).cast<Map<String, dynamic>>())
        r['currency'] as String: (r['rate'] as num).toDouble(),
    },
  );

  /// The ones to offer on a bill.
  List<String> get enabled => [...kDefaultCurrencies, ...selected];
}

class CurrenciesController extends AsyncNotifier<Currencies> {
  @override
  Future<Currencies> build() =>
      ref.watch(recurringExpensesRepositoryProvider).currencies();

  Future<void> select(List<String> currencies) async {
    final rates = (await future).rates;
    final saved = await ref
        .read(recurringExpensesRepositoryProvider)
        .selectCurrencies(currencies);
    state = AsyncData(Currencies(selected: saved, rates: rates));
  }
}

/// Refetched each time a screen that shows it opens, so rates stay current.
final currenciesControllerProvider =
    AsyncNotifierProvider.autoDispose<CurrenciesController, Currencies>(
      CurrenciesController.new,
    );
