import { defineAiTask, runAiTask } from '../ai/aiService.js';
import { BASE_CURRENCY } from '../lib/currency.js';
import { AppError } from '../lib/errors.js';
import { Prisma } from '../lib/prismaTypes.js';
import { categoryRepository } from '../repositories/categoryRepository.js';
import { exchangeRateService } from './exchangeRateService.js';

interface ReceiptAi {
  isReceipt: boolean;
  total: number | null;
  alternatives: { label: string; amount: number }[];
  currency: string;
  date: string | null;
  note: string;
  category: number | null;
}

const receiptScanTask = defineAiTask<ReceiptAi>('receiptScan');

export interface ReceiptDto {
  // Dirhams; an estimate when the receipt is in another currency.
  amount: number;
  originalAmount: number;
  currency: string;
  // Filled when it is unclear which printed amount was paid. Includes `amount`.
  options: { label: string; amount: number }[];
  // YYYY-MM-DD, or null when not printed or not believable.
  date: string | null;
  note: string;
  categoryId: string | null;
}

// Set by the app from what the user picks, never from a receipt.
const NOT_FOR_RECEIPTS = new Set(['income', 'subscriptions']);

const MAX_AMOUNT = 1_000_000;
const DAY_MS = 86_400_000;

const usable = (amount: number): boolean => amount > 0 && amount <= MAX_AMOUNT;

// A date from the future or over a year back is far likelier a misread than real.
const believableDate = (date: string | null, now: Date): string | null => {
  if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) return null;
  const parsed = new Date(`${date}T00:00:00.000Z`);
  if (Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== date) return null;
  const age = now.getTime() - parsed.getTime();
  // Phones east of the server can already be on the next day.
  return age > -DAY_MS && age < 366 * DAY_MS ? date : null;
};

export const receiptService = {
  // Reads an expense off a photo. Nothing is stored: the photo goes to the model
  // and the result goes back for the user to check.
  async scan(userId: string, image: { mimeType: string; data: Buffer }): Promise<ReceiptDto> {
    const categories = (await categoryRepository.findAll(userId)).filter(
      (c) => !NOT_FOR_RECEIPTS.has(c.key),
    );
    const now = new Date();

    const read = await runAiTask(
      receiptScanTask,
      {
        today: now.toISOString().slice(0, 10),
        categories: categories.map((c, i) => `${i + 1}. ${c.label}`).join('\n'),
      },
      image,
    );

    if (!read.isReceipt || read.total === null || !usable(read.total)) {
      throw new AppError({
        status: 422,
        code: 'RECEIPT_UNREADABLE',
        message: 'Could not read a total from this photo',
      });
    }

    const printed = read.currency.trim().toUpperCase();
    const currency = /^(DHS?)?$/.test(printed) ? BASE_CURRENCY : printed;
    const rates = await exchangeRateService.load(userId, [currency]);
    const toDirhams = (amount: number): number =>
      rates.toDirhams(new Prisma.Decimal(amount), currency).toDecimalPlaces(2).toNumber();

    const others = read.alternatives.filter((a) => usable(a.amount) && a.amount !== read.total);
    return {
      amount: toDirhams(read.total),
      originalAmount: read.total,
      currency,
      options:
        others.length === 0
          ? []
          : [{ label: 'Total', amount: read.total }, ...others].map((o) => ({
              label: o.label.trim().slice(0, 24),
              amount: toDirhams(o.amount),
            })),
      date: believableDate(read.date, now),
      note: read.note.trim().slice(0, 140),
      categoryId: read.category === null ? null : (categories[read.category - 1]?.id ?? null),
    };
  },
};
