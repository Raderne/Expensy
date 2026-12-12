import { afterEach, describe, expect, it, vi } from 'vitest';
import { Prisma } from '../src/lib/prismaTypes.js';

const saveAll = vi.fn();
vi.mock('../src/repositories/exchangeRateRepository.js', () => ({
  exchangeRateRepository: {
    saveAll,
    findLatest: vi.fn(async () =>
      ['EUR', 'GBP', 'USD'].map((currency) => ({
        currency,
        date: new Date('2026-12-10'),
        rate: new Prisma.Decimal(10),
      })),
    ),
  },
}));
vi.mock('../src/repositories/transactionRepository.js', () => ({
  transactionRepository: { findLastByCurrency: vi.fn(async () => []) },
}));
vi.mock('../src/repositories/userRepository.js', () => ({
  userRepository: {
    getExtraCurrencies: vi.fn(async () => ['EUR']),
    updateExtraCurrencies: vi.fn(async (_id: string, currencies: string[]) => currencies),
  },
}));

const { exchangeRateService } = await import('../src/services/exchangeRateService.js');

const reply = (body: unknown, status = 200) => () =>
  Promise.resolve(new Response(JSON.stringify(body), { status }));

describe('exchangeRateService', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    saveAll.mockReset();
  });

  it('saves what Bank Al-Maghrib last published as dirhams per unit', async () => {
    vi.stubGlobal(
      'fetch',
      reply([
        { date: '2026-12-10', quote: 'USD', rate: 0.098493 },
        { date: '2026-12-10', quote: 'MAD', rate: 1 },
      ]),
    );
    await exchangeRateService.refresh();
    const [saved] = saveAll.mock.calls[0]!;
    expect(saved).toHaveLength(1);
    expect(saved[0]).toMatchObject({ currency: 'USD', date: new Date('2026-12-10') });
    expect(saved[0].rate.toNumber()).toBeCloseTo(10.153, 3);
  });

  it.each([
    ['is down', reply({}, 503)],
    ['sends nothing', reply([])],
  ])('keeps the saved rates when the source %s', async (_, fetch) => {
    vi.stubGlobal('fetch', fetch);
    await expect(exchangeRateService.refresh()).resolves.toBeUndefined();
    expect(saveAll).not.toHaveBeenCalled();
  });

  it('needs no rates for dirham bills', async () => {
    const rates = await exchangeRateService.load('u1', ['MAD', 'MAD']);
    expect(() => rates.get('USD')).toThrow('No exchange rate for USD yet');
  });

  it('lists every currency with a rate and the ones the user added', async () => {
    const { rates, selected } = await exchangeRateService.list('u1');
    expect(rates.map((r) => r.currency)).toEqual(['EUR', 'GBP', 'USD']);
    expect(selected).toEqual(['EUR']);
  });

  it('saves added currencies once, without the default ones', async () => {
    expect(await exchangeRateService.select('u1', ['USD', 'GBP', 'MAD', 'GBP'])).toEqual({
      selected: ['GBP'],
    });
  });

  it('refuses a currency it has no rate for', async () => {
    await expect(exchangeRateService.select('u1', ['XYZ'])).rejects.toMatchObject({
      status: 400,
      code: 'CURRENCY_NOT_SUPPORTED',
    });
  });
});
