import { afterEach, describe, expect, it, vi } from 'vitest';

const save = vi.fn();
vi.mock('../src/repositories/exchangeRateRepository.js', () => ({
  exchangeRateRepository: { save, findLatest: vi.fn(async () => null) },
}));
vi.mock('../src/repositories/transactionRepository.js', () => ({
  transactionRepository: { findLastInCurrency: vi.fn(async () => null) },
}));

const { exchangeRateService } = await import('../src/services/exchangeRateService.js');

const reply = (body: unknown, status = 200) =>
  Promise.resolve(new Response(JSON.stringify(body), { status }));

describe('exchangeRateService', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    save.mockReset();
  });

  it('saves what Bank Al-Maghrib last published', async () => {
    vi.stubGlobal('fetch', (url: string) =>
      reply([{ date: '2026-12-10', quote: 'MAD', rate: url.includes('USD') ? 10.153 : 11.0063 }]),
    );
    await exchangeRateService.refresh();
    const saved = save.mock.calls.map(([c, d, r]) => [c, d.toISOString().slice(0, 10), Number(r)]);
    expect(saved).toEqual([
      ['USD', '2026-12-10', 10.153],
      ['EUR', '2026-12-10', 11.0063],
    ]);
  });

  it('keeps the saved rates when the source is down or sends nonsense', async () => {
    vi.stubGlobal('fetch', (url: string) => (url.includes('USD') ? reply({}, 503) : reply([])));
    await expect(exchangeRateService.refresh()).resolves.toBeUndefined();
    expect(save).not.toHaveBeenCalled();
  });

  it('needs no rates for dirham bills', async () => {
    const rates = await exchangeRateService.load('u1', ['MAD', 'MAD']);
    expect(() => rates.get('USD')).toThrow('No exchange rate for USD yet');
  });
});
