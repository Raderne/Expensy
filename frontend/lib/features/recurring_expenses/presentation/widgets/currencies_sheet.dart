import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../profile/presentation/widgets/edit_sheet_shell.dart';
import '../../application/currencies_controller.dart';
import '../../data/recurring_expenses_repository.dart';

/// Turns on the currencies bills can be priced in. Dirham and dollar stay on.
class CurrenciesSheet extends ConsumerStatefulWidget {
  const CurrenciesSheet({super.key});

  @override
  ConsumerState<CurrenciesSheet> createState() => _CurrenciesSheetState();
}

class _CurrenciesSheetState extends ConsumerState<CurrenciesSheet> {
  /// The user's changes; null until they make one.
  Set<String>? _picked;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(currenciesControllerProvider.notifier)
          .select(_picked!.toList());
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pop();
    } on RecurringExpensesApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(currenciesControllerProvider);
    return EditSheetShell(
      title: 'Currencies',
      caption: 'Turn on the ones your bills are priced in.',
      actionLabel: 'Save',
      actionEnabled: _picked != null,
      saving: _saving,
      error: _error,
      onAction: _save,
      child: switch (async) {
        AsyncData(:final value) => _list(value),
        AsyncError() => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(currenciesControllerProvider),
            child: const Text('Could not load. Retry'),
          ),
        ),
        _ => const Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      },
    );
  }

  Widget _list(Currencies currencies) {
    final picked = _picked ?? currencies.selected.toSet();
    // Euro and pound first: the likeliest to be wanted.
    int rank(String c) => switch (c) {
      'EUR' => 0,
      'GBP' => 1,
      _ => 2,
    };
    final others =
        {
          ...currencies.rates.keys,
          ...currencies.selected,
        }.where((c) => !kDefaultCurrencies.contains(c)).toList()..sort((a, b) {
          final byRank = rank(a).compareTo(rank(b));
          return byRank != 0
              ? byRank
              : currencyName(a).compareTo(currencyName(b));
        });
    return Column(
      children: [
        for (final c in kDefaultCurrencies)
          _CurrencyRow(currency: c, rate: currencies.rates[c], enabled: true),
        for (final c in others)
          _CurrencyRow(
            currency: c,
            rate: currencies.rates[c],
            enabled: picked.contains(c),
            onChanged: _saving
                ? null
                : (on) => setState(
                    () =>
                        _picked = on ? {...picked, c} : picked.difference({c}),
                  ),
          ),
      ],
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  final String currency;
  final double? rate;
  final bool enabled;
  final ValueChanged<bool>? onChanged;
  const _CurrencyRow({
    required this.currency,
    required this.rate,
    required this.enabled,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final always = kDefaultCurrencies.contains(currency);
    // Quote small units per 100, as the bank does.
    final units = rate != null && rate! < 0.1 ? 100 : 1;
    final detail = [
      if (always) 'Always on',
      if (rate != null) '$units $currency = ${formatMoney(rate! * units)}',
    ].join(' · ');
    return Material(
      type: MaterialType.transparency,
      child: MergeSemantics(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onChanged == null ? null : () => onChanged!(!enabled),
          leading: Container(
            width: 48,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: enabled ? AppColors.accent : AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              currencySymbol(currency),
              style: AppTextStyles.labelStrong.copyWith(
                fontWeight: FontWeight.w800,
                color: enabled ? AppColors.onAccent : AppColors.inkMid,
              ),
            ),
          ),
          title: Text(
            currencyName(currency),
            style: AppTextStyles.labelStrong.copyWith(
              fontSize: 15,
              color: AppColors.ink,
            ),
          ),
          subtitle: detail.isEmpty
              ? null
              : Text(
                  detail,
                  style: AppTextStyles.label.copyWith(color: AppColors.inkMid),
                ),
          trailing: always
              ? Icon(Icons.lock_outline_rounded, color: AppColors.inkMid)
              : Switch(value: enabled, onChanged: onChanged),
        ),
      ),
    );
  }
}
