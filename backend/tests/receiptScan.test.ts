import { beforeEach, describe, expect, it, vi } from 'vitest';
import { Prisma } from '../src/lib/prismaTypes.js';

const generateStructured = vi.fn();
vi.mock('../src/lib/gemini.js', () => ({
  generateStructured: (...args: unknown[]) => generateStructured(...args),
}));
vi.mock('../src/repositories/categoryRepository.js', () => ({
  categoryRepository: {
    findAll: vi.fn(async () => [
      { id: 'c_income', key: 'income', label: 'Income' },
      { id: 'c_food', key: 'food', label: 'Food' },
      { id: 'c_pets', key: 'custom_1', label: 'Pets' },
    ]),
  },
}));
vi.mock('../src/repositories/exchangeRateRepository.js', () => ({
  exchangeRateRepository: {
    findLatest: vi.fn(async () => [
      { currency: 'USD', date: new Date(), rate: new Prisma.Decimal('10.153') },
    ]),
  },
}));
vi.mock('../src/repositories/transactionRepository.js', () => ({
  transactionRepository: { findLastByCurrency: vi.fn(async () => []) },
}));
vi.mock('../src/repositories/userRepository.js', () => ({ userRepository: {} }));

const { receiptService } = await import('../src/services/receiptService.js');

const image = { mimeType: 'image/jpeg', data: Buffer.from('x') };
const day = (offset: number) =>
  new Date(Date.now() + offset * 86_400_000).toISOString().slice(0, 10);

const scan = (read: Record<string, unknown> = {}) => {
  generateStructured.mockResolvedValueOnce({
    isReceipt: true,
    total: 187.4,
    alternatives: [],
    currency: 'MAD',
    date: day(-1),
    note: 'Groceries at Epicerie Atlas',
    category: 1,
    ...read,
  });
  return receiptService.scan('u1', image);
};

describe('receiptService.scan', () => {
  beforeEach(() => generateStructured.mockReset());

  it('returns an expense ready to check', async () => {
    expect(await scan()).toEqual({
      amount: 187.4,
      originalAmount: 187.4,
      currency: 'MAD',
      options: [],
      date: day(-1),
      note: 'Groceries at Epicerie Atlas',
      categoryId: 'c_food',
    });
    const sent = generateStructured.mock.calls[0]![0];
    expect(sent.image).toBe(image);
    // The user's own categories are offered; income is not.
    expect(sent.prompt).toContain('1. Food\n2. Pets');
    expect(sent.prompt).not.toContain('Income');
  });

  it('leaves the category empty when none fits or the number is made up', async () => {
    expect((await scan({ category: null })).categoryId).toBeNull();
    expect((await scan({ category: 9 })).categoryId).toBeNull();
    expect((await scan({ category: 0 })).categoryId).toBeNull();
  });

  it('offers the choice when it is unclear what was paid', async () => {
    const { options } = await scan({ alternatives: [{ label: 'Cash given', amount: 200 }] });
    expect(options).toEqual([
      { label: 'Total', amount: 187.4 },
      { label: 'Cash given', amount: 200 },
    ]);
  });

  it('converts another currency to dirhams', async () => {
    expect(await scan({ total: 13.5, currency: 'usd' })).toMatchObject({
      amount: 137.07,
      originalAmount: 13.5,
      currency: 'USD',
    });
    expect((await scan({ currency: 'DH' })).currency).toBe('MAD');
  });

  it.each([day(5), day(-500), '2026-02-31', '12/12/2026'])('ignores the date %s', async (date) => {
    expect((await scan({ date })).date).toBeNull();
  });

  it.each([{ isReceipt: false }, { total: null }, { total: 0 }, { total: -5 }])(
    'refuses a photo without a usable total: %o',
    async (read) => {
      await expect(scan(read)).rejects.toMatchObject({ status: 422, code: 'RECEIPT_UNREADABLE' });
    },
  );
});
