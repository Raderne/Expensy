import { Prisma } from '../lib/prismaTypes.js';
import { BASE_CURRENCY } from '../lib/currency.js';
import { AppError } from '../lib/errors.js';
import { owedForShare } from '../lib/shares.js';
import { categoryRepository } from '../repositories/categoryRepository.js';
import { recurringOccurrenceRepository } from '../repositories/recurringOccurrenceRepository.js';
import { transactionRepository } from '../repositories/transactionRepository.js';
import { exchangeRateService } from './exchangeRateService.js';
import { incomeService } from './incomeService.js';
import { recurringExpenseService } from './recurringExpenseService.js';

const startOfDay = (d: Date): Date => new Date(d.getFullYear(), d.getMonth(), d.getDate());

export interface PendingOccurrenceDto {
  id: string;
  type: 'income' | 'expense';
  label: string;
  // Dirhams; an estimate when the bill is in another currency.
  amount: number;
  originalAmount: number;
  currency: string;
  scheduledFor: string;
  dueAt: string;
  categoryKey: string;
  categoryColor: string;
}

export interface ConfirmedTransactionDto {
  id: string;
  amount: number;
  note: string | null;
  occurredAt: string;
  category: {
    id: string;
    key: string;
    label: string;
    abbr: string;
    color: string;
    bgTint: string;
    isSystem: boolean;
  };
}

type OccurrenceRow = NonNullable<
  Awaited<ReturnType<typeof recurringOccurrenceRepository.findById>>
>;

// Income is always in dirhams; a bill is in its rule's currency.
const occurrenceCurrency = (o: OccurrenceRow): string =>
  o.recurringExpense?.currency ?? BASE_CURRENCY;

const getIncomeCategory = async () => {
  const categories = await categoryRepository.findAll();
  const income = categories.find((c) => c.key === 'income');
  if (!income) {
    throw new AppError({
      status: 500,
      code: 'INCOME_CATEGORY_MISSING',
      message: 'Income category is not configured',
    });
  }
  return income;
};

export const recurringOccurrenceService = {
  // Occurrences due now and awaiting confirm/postpone. Materializes first so
  // freshly-due paydays/charges show up without a separate trigger.
  async listDue(userId: string): Promise<PendingOccurrenceDto[]> {
    await incomeService.ensureMaterialized(userId);
    await recurringExpenseService.ensureMaterialized(userId);

    const today = startOfDay(new Date());
    const rows = await recurringOccurrenceRepository.findDue(userId, today);
    return toPendingDtos(userId, rows);
  },

  // Occurrences the user pushed to a later day — shown on the "Postponed"
  // management surface so they can confirm early or reschedule again.
  async listPostponed(userId: string): Promise<PendingOccurrenceDto[]> {
    const rows = await recurringOccurrenceRepository.findPostponed(userId);
    return toPendingDtos(userId, rows);
  },

  // `amountOverride` (dirhams) lets the user correct the recorded amount at confirm time
  // (subscriptions/foreign-currency bills drift month to month). It applies to
  // this occurrence only — the rule and future occurrences are untouched. The
  // split (stored as percentages) re-derives from the new amount automatically.
  async confirm(
    userId: string,
    id: string,
    amountOverride?: number,
  ): Promise<ConfirmedTransactionDto> {
    const occurrence = await recurringOccurrenceRepository.findById(id, userId);
    if (!occurrence) {
      throw new AppError({
        status: 404,
        code: 'OCCURRENCE_NOT_FOUND',
        message: 'Recurring occurrence not found',
      });
    }
    if (occurrence.status === 'CONFIRMED') {
      throw new AppError({
        status: 409,
        code: 'OCCURRENCE_ALREADY_CONFIRMED',
        message: 'This occurrence has already been confirmed',
      });
    }

    const isIncome = Boolean(occurrence.recurringIncomeId);
    const currency = occurrenceCurrency(occurrence);
    const rates = await exchangeRateService.load(userId, [currency]);
    // Positive bill amount, in dirhams, the transaction + splits are derived from.
    const billAmount =
      amountOverride != null
        ? new Prisma.Decimal(amountOverride)
        : rates.toDirhams(new Prisma.Decimal(occurrence.amount), currency);
    // Keeping the official rate next to what was paid is what lets the next
    // estimate include the bank's markup.
    const original =
      currency === BASE_CURRENCY
        ? undefined
        : {
            amount: new Prisma.Decimal(occurrence.amount),
            currency,
            exchangeRate: rates.get(currency).official,
          };
    const { categoryId, amount } = await resolveTransactionFields(
      occurrence,
      isIncome,
      billAmount,
    );

    // Record on the due day, but never in the future: an early-confirmed
    // postponed item (dueAt still ahead) lands on today instead.
    const today = startOfDay(new Date());
    const due = startOfDay(occurrence.dueAt);
    const occurredAt = due > today ? today : due;

    // Apply the rule's split template to this occurrence. Shares are relative to
    // the positive bill amount; the user's own share is the remainder.
    const shares = occurrence.recurringExpense?.shares ?? [];
    let sharedOwedTotal = new Prisma.Decimal(0);
    let splitInput:
      | { contactId: string; owedAmount: Prisma.Decimal }[]
      | undefined;
    if (!isIncome && shares.length > 0) {
      splitInput = shares.map((s) => ({
        contactId: s.contactId,
        owedAmount: owedForShare(s, billAmount),
      }));
      sharedOwedTotal = splitInput.reduce(
        (sum, s) => sum.plus(s.owedAmount),
        new Prisma.Decimal(0),
      );
      // The user must keep a positive share. Percentage splits (the only kind
      // the editor produces) always satisfy this; the guard covers fixed-amount
      // shares left stranded by a lowered amount.
      if (sharedOwedTotal.greaterThanOrEqualTo(billAmount)) {
        throw new AppError({
          status: 400,
          code: 'INVALID_CONFIRM_AMOUNT',
          message: 'Amount is too low to cover the split shares',
        });
      }
    }

    const tx = await transactionRepository.create({
      userId,
      categoryId,
      amount,
      note: occurrence.label,
      occurredAt,
      recurringIncomeId: occurrence.recurringIncomeId ?? undefined,
      recurringExpenseId: occurrence.recurringExpenseId ?? undefined,
      original,
      sharedOwedTotal,
      splits: splitInput,
    });

    // Persist the confirmed amount so the occurrence row matches its transaction.
    // A foreign bill keeps its own price; the transaction has the dirhams.
    await recurringOccurrenceRepository.markConfirmed(
      id,
      userId,
      tx.id,
      original ? undefined : billAmount,
    );

    return {
      id: tx.id,
      amount: tx.amount.toNumber(),
      note: tx.note,
      occurredAt: tx.occurredAt.toISOString(),
      category: {
        id: tx.category.id,
        key: tx.category.key,
        label: tx.category.label,
        abbr: tx.category.abbr,
        color: tx.category.color,
        bgTint: tx.category.bgTint,
        isSystem: tx.category.isSystem,
      },
    };
  },

  async postpone(userId: string, id: string, postponeTo: string): Promise<void> {
    const occurrence = await recurringOccurrenceRepository.findById(id, userId);
    if (!occurrence) {
      throw new AppError({
        status: 404,
        code: 'OCCURRENCE_NOT_FOUND',
        message: 'Recurring occurrence not found',
      });
    }
    if (occurrence.status === 'CONFIRMED') {
      throw new AppError({
        status: 409,
        code: 'OCCURRENCE_ALREADY_CONFIRMED',
        message: 'A confirmed occurrence cannot be postponed',
      });
    }

    const target = startOfDay(new Date(postponeTo));
    const today = startOfDay(new Date());
    if (target <= today) {
      throw new AppError({
        status: 400,
        code: 'POSTPONE_DATE_NOT_FUTURE',
        message: 'postponeTo must be a future date',
      });
    }

    await recurringOccurrenceRepository.postpone(id, userId, target);
  },

  // Undo a postpone: re-prompt on the original scheduled day (status → PENDING,
  // dueAt → scheduledFor). The recurrence schedule is unaffected either way.
  async resetPostpone(userId: string, id: string): Promise<void> {
    const occurrence = await recurringOccurrenceRepository.findById(id, userId);
    if (!occurrence) {
      throw new AppError({
        status: 404,
        code: 'OCCURRENCE_NOT_FOUND',
        message: 'Recurring occurrence not found',
      });
    }
    if (occurrence.status === 'CONFIRMED') {
      throw new AppError({
        status: 409,
        code: 'OCCURRENCE_ALREADY_CONFIRMED',
        message: 'A confirmed occurrence cannot be reset',
      });
    }

    await recurringOccurrenceRepository.resetToScheduled(id, userId, occurrence.scheduledFor);
  },
};

// Shared row → DTO mapping for the due/postponed lists. Income occurrences
// share the global income category for display.
const toPendingDtos = async (
  userId: string,
  rows: OccurrenceRow[],
): Promise<PendingOccurrenceDto[]> => {
  if (rows.length === 0) return [];
  const rates = await exchangeRateService.load(userId, rows.map(occurrenceCurrency));
  const needsIncomeCategory = rows.some((r) => r.recurringIncomeId);
  const incomeCategory = needsIncomeCategory ? await getIncomeCategory() : null;

  return rows.map((row) => {
    const isIncome = Boolean(row.recurringIncomeId);
    const category = isIncome ? incomeCategory! : row.recurringExpense!.category;
    return {
      id: row.id,
      type: isIncome ? 'income' : 'expense',
      label: row.label,
      amount: rates.toDirhams(row.amount, occurrenceCurrency(row)).toNumber(),
      originalAmount: row.amount.toNumber(),
      currency: occurrenceCurrency(row),
      scheduledFor: row.scheduledFor.toISOString(),
      dueAt: row.dueAt.toISOString(),
      categoryKey: category.key,
      categoryColor: category.color,
    };
  });
};

// Income → positive amount + income category. Expense → negated amount + the
// rule's own category. `billAmount` is the positive amount to record.
const resolveTransactionFields = async (
  occurrence: OccurrenceRow,
  isIncome: boolean,
  billAmount: Prisma.Decimal,
): Promise<{ categoryId: string; amount: Prisma.Decimal }> => {
  if (isIncome) {
    const income = await getIncomeCategory();
    return { categoryId: income.id, amount: billAmount };
  }
  return {
    categoryId: occurrence.recurringExpense!.categoryId,
    amount: billAmount.negated(),
  };
};
