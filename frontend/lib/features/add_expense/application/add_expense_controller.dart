import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/data/categories_repository.dart';
import '../../../core/models/category.dart';
import '../../dashboard/domain/recent_transaction.dart';
import '../../shared/domain/expense_split_draft.dart';
import '../data/add_expense_repository.dart';
import '../data/receipt_photos.dart';
import '../data/receipt_repository.dart';
import '../domain/amount_input.dart';
import '../domain/receipt.dart';

@immutable
class AddExpenseState {
  final String amount;
  final String? categoryId;
  final String note;

  /// The day it was paid; null means today.
  final DateTime? date;
  final List<ExpenseSplitDraft> splits;
  final ReceiptStep receipt;
  final bool saving;
  final RecentTransaction? saved;
  final String? error;

  const AddExpenseState({
    this.amount = '0',
    this.categoryId,
    this.note = '',
    this.date,
    this.splits = const [],
    this.receipt = const NoReceipt(),
    this.saving = false,
    this.saved,
    this.error,
  });

  /// Part of the bill owed by other people.
  double get owedTotal => totalOwed(splits);

  /// True when others' shares meet/exceed the bill — the user must keep some.
  bool get overSplit {
    final amt = AmountInput.parse(amount);
    return owedTotal > 0 && amt > 0 && owedTotal >= amt;
  }

  bool get canSave =>
      !saving &&
      categoryId != null &&
      AmountInput.isValid(amount) &&
      !overSplit;

  /// What the receipt said, when the form was filled from one.
  ReceiptScan? get scan => switch (receipt) {
    ReceiptDone(:final scan) => scan,
    _ => null,
  };

  /// True once the user has put anything into the form. Used to decide whether a
  /// fold/unfold should carry the entry across layouts or just drop the pane.
  bool get hasDraft =>
      amount != '0' ||
      categoryId != null ||
      note.isNotEmpty ||
      splits.isNotEmpty ||
      receipt is! NoReceipt;

  AddExpenseState copyWith({
    String? amount,
    String? categoryId,
    String? note,
    DateTime? date,
    List<ExpenseSplitDraft>? splits,
    ReceiptStep? receipt,
    bool? saving,
    RecentTransaction? saved,
    String? error,
    bool clearSaved = false,
    bool clearError = false,
  }) => AddExpenseState(
    amount: amount ?? this.amount,
    categoryId: categoryId ?? this.categoryId,
    note: note ?? this.note,
    date: date ?? this.date,
    splits: splits ?? this.splits,
    receipt: receipt ?? this.receipt,
    saving: saving ?? this.saving,
    saved: clearSaved ? null : (saved ?? this.saved),
    error: clearError ? null : (error ?? this.error),
  );
}

class AddExpenseController extends Notifier<AddExpenseState> {
  // One idempotency key per logical expense entry. Reused across retries (so a
  // slow/duplicated submit dedupes server-side) and rotated once the expense is
  // saved or the form is reset for "Add another".
  String _idempotencyKey = const Uuid().v4();

  @override
  AddExpenseState build() => const AddExpenseState();

  /// What the amount field holds, already limited by [AmountInput.formatter].
  void setAmount(String text) => state = state.copyWith(
    amount: AmountInput.normalize(text),
    clearError: true,
  );

  void selectCategory(Category c) =>
      state = state.copyWith(categoryId: c.id, clearError: true);

  void setNote(String value) => state = state.copyWith(note: value);

  void setDate(DateTime value) => state = state.copyWith(date: value);

  void setSplits(List<ExpenseSplitDraft> splits) =>
      state = state.copyWith(splits: splits, clearError: true);

  CancelToken? _reading;

  Future<void> scanReceipt() => _read(ref.read(receiptPhotosProvider).take);

  Future<void> chooseReceipt() => _read(ref.read(receiptPhotosProvider).choose);

  /// Sends the same photo again after a failure.
  Future<void> retryReceipt() async {
    final step = state.receipt;
    if (step is ReceiptFailed) await _read(() async => step.photo);
  }

  /// Back to typing. What the form already holds stays.
  void dropReceipt() {
    _stopReading();
    state = state.copyWith(receipt: const NoReceipt());
  }

  void _stopReading() {
    _reading?.cancel();
    _reading = null;
  }

  Future<void> _read(Future<Uint8List?> Function() source) async {
    final Uint8List? photo;
    try {
      photo = await source();
    } catch (_) {
      state = state.copyWith(error: 'Could not open the camera or photos.');
      return;
    }
    if (photo == null) return;

    _stopReading();
    final cancel = _reading = CancelToken();
    state = state.copyWith(receipt: ReadingReceipt(photo), clearError: true);

    ReceiptStep result;
    try {
      final jpeg = await ref.read(receiptPhotosProvider).shrink(photo);
      final scan = await ref
          .read(receiptRepositoryProvider)
          .read(jpeg, cancel: cancel);
      result = ReceiptDone(jpeg, scan);
    } on ReceiptException catch (e) {
      result = ReceiptFailed(photo, e.problem);
    } catch (_) {
      // Not an image the phone can open.
      result = ReceiptFailed(photo, ReceiptProblem.unreadable);
    }
    // The user went back to typing, or started another scan.
    if (cancel.isCancelled) return;
    _reading = null;

    if (result is! ReceiptDone) {
      state = state.copyWith(receipt: result);
      return;
    }
    // A fresh form: a retake replaces everything the last photo filled in.
    final scan = result.scan;
    state = AddExpenseState(
      amount: _amountText(scan.amount),
      categoryId: scan.categoryId,
      note: scan.note,
      date: scan.date,
      receipt: result,
    );
  }

  /// Picks one of the totals the receipt could mean.
  void pickTotal(double amount) => setAmount(_amountText(amount));

  static String _amountText(double amount) =>
      amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2);

  /// Resets to a clean slate. Used after "Add Another".
  void reset() {
    _stopReading();
    _idempotencyKey = const Uuid().v4();
    state = const AddExpenseState();
  }

  Future<void> save() async {
    if (!state.canSave) return;

    final categories = ref.read(categoriesViewProvider).value ?? const [];
    Category? category;
    for (final c in categories) {
      if (c.id == state.categoryId) {
        category = c;
        break;
      }
    }
    if (category == null) {
      state = state.copyWith(error: 'Pick a category');
      return;
    }

    state = state.copyWith(saving: true, clearError: true);
    try {
      // Offline-first: the write is queued and shown optimistically. The
      // SyncEngine performs the actual POST when the server is reachable.
      final tx = await ref
          .read(addExpenseRepositoryProvider)
          .createExpense(
            category: category,
            amount: AmountInput.parse(state.amount),
            note: state.note,
            occurredAt: state.date,
            splits: state.splits,
            idempotencyKey: _idempotencyKey,
          );
      _idempotencyKey = const Uuid().v4();
      state = state.copyWith(saving: false, saved: tx);
    } catch (_) {
      state = state.copyWith(
        saving: false,
        error: 'Could not save. Try again.',
      );
    }
  }
}

final addExpenseControllerProvider =
    NotifierProvider<AddExpenseController, AddExpenseState>(
      AddExpenseController.new,
    );
