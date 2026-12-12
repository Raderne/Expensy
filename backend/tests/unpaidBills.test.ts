import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { Prisma } from '../src/lib/prismaTypes.js';

const findUnpaidExpenses = vi.fn();
const findActiveByUser = vi.fn();

vi.mock('../src/repositories/recurringOccurrenceRepository.js', () => ({
  recurringOccurrenceRepository: { findUnpaidExpenses },
}));
vi.mock('../src/repositories/recurringExpenseRepository.js', () => ({
  recurringExpenseRepository: { findActiveByUser },
}));
vi.mock('../src/repositories/exchangeRateRepository.js', () => ({
  exchangeRateRepository: {
    findLatest: vi.fn(async () => [
      { currency: 'USD', rate: new Prisma.Decimal(10), date: new Date() },
    ]),
  },
}));
vi.mock('../src/repositories/transactionRepository.js', () => ({
  transactionRepository: { findLastByCurrency: vi.fn(async () => []) },
}));
vi.mock('../src/repositories/categoryRepository.js', () => ({ categoryRepository: {} }));
vi.mock('../src/repositories/contactRepository.js', () => ({ contactRepository: {} }));

const { recurringExpenseService } = await import('../src/services/recurringExpenseService.js');

const dec = (n: number) => new Prisma.Decimal(n);
const rule = (
  amount: number,
  frequency: string,
  anchorDate: Date,
  shares: { shareType: string; shareValue: Prisma.Decimal }[] = [],
  currency = 'MAD',
) => ({ amount: dec(amount), currency, frequency, intervalDays: null, anchorDate, shares });

// December, as the dashboard asks for it.
const from = new Date(Date.UTC(2026, 11, 1));
const to = new Date(Date.UTC(2027, 0, 1));
const unpaid = () => recurringExpenseService.unpaidBills('u1', from, to);

describe('recurringExpenseService.unpaidBills', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date(2026, 11, 12, 9));
    findUnpaidExpenses.mockResolvedValue([]);
    findActiveByUser.mockResolvedValue([]);
  });
  afterEach(() => vi.useRealTimers());

  it('counts charges later this month, not past ones or next month', async () => {
    findActiveByUser.mockResolvedValue([
      rule(900, 'MONTHLY', new Date(2026, 0, 2)), // Dec 2 is behind us
      rule(60, 'MONTHLY', new Date(2026, 0, 20)), // Dec 20
      rule(10, 'WEEKLY', new Date(2026, 11, 5)), // today, then Dec 19 and 26
    ]);
    expect(await unpaid()).toBe(80);
  });

  it('adds bills waiting to be confirmed, once', async () => {
    const daily = rule(45, 'MONTHLY', new Date(2026, 0, 12));
    findActiveByUser.mockResolvedValue([daily]); // due today, so it has a prompt
    findUnpaidExpenses.mockResolvedValue([{ amount: dec(45), recurringExpense: daily }]);
    expect(await unpaid()).toBe(45);
  });

  it('converts bills in another currency', async () => {
    findActiveByUser.mockResolvedValue([
      rule(24, 'MONTHLY', new Date(2026, 0, 20), [], 'USD'),
      rule(50, 'MONTHLY', new Date(2026, 0, 21)),
    ]);
    expect(await unpaid()).toBe(290);
  });

  it("leaves out other people's share", async () => {
    findActiveByUser.mockResolvedValue([
      rule(100, 'MONTHLY', new Date(2026, 0, 20), [{ shareType: 'PERCENT', shareValue: dec(40) }]),
    ]);
    expect(await unpaid()).toBe(60);
  });
});
