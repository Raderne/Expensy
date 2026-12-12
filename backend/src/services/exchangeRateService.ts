import { z } from 'zod';
import { BASE_CURRENCY, FOREIGN_CURRENCIES } from '../lib/currency.js';
import { AppError } from '../lib/errors.js';
import { logger } from '../lib/logger.js';
import { Prisma } from '../lib/prismaTypes.js';
import { exchangeRateRepository } from '../repositories/exchangeRateRepository.js';
import { transactionRepository } from '../repositories/transactionRepository.js';

// Frankfurter republishes Bank Al-Maghrib's daily rates. No key needed; only
// currency codes are sent.
const SOURCE = 'https://api.frankfurter.dev/v2/rates';

const responseSchema = z
  .array(z.object({ date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), rate: z.number().positive() }))
  .min(1);

export interface CurrencyRate {
  // Dirhams for one unit, as published.
  official: Prisma.Decimal;
  // What the user's bank is likely to charge: official plus the markup seen on
  // the last payment they confirmed in this currency.
  expected: Prisma.Decimal;
  date: Date;
}

export class Rates {
  constructor(private readonly byCurrency: ReadonlyMap<string, CurrencyRate>) {}

  get(currency: string): CurrencyRate {
    const rate = this.byCurrency.get(currency);
    if (!rate) {
      throw new AppError({
        status: 503,
        code: 'EXCHANGE_RATE_UNAVAILABLE',
        message: `No exchange rate for ${currency} yet`,
      });
    }
    return rate;
  }

  // Expected cost in dirhams. Dirham amounts pass through untouched.
  toDirhams(amount: Prisma.Decimal, currency: string): Prisma.Decimal {
    if (currency === BASE_CURRENCY) return amount;
    return amount.times(this.get(currency).expected).toDecimalPlaces(2);
  }
}

// Card markups run to a few percent. A bigger gap is a typo or a partial
// payment, not something to expect next time.
const MIN_MARKUP = 0.95;
const MAX_MARKUP = 1.1;

const lastMarkup = async (userId: string, currency: string): Promise<Prisma.Decimal> => {
  const none = new Prisma.Decimal(1);
  const last = await transactionRepository.findLastInCurrency(userId, currency);
  if (!last?.originalAmount || !last.exchangeRate) return none;
  const atOfficialRate = last.originalAmount.times(last.exchangeRate);
  if (atOfficialRate.lte(0)) return none;
  const markup = last.amount.abs().div(atOfficialRate);
  return markup.gte(MIN_MARKUP) && markup.lte(MAX_MARKUP) ? markup : none;
};

export const exchangeRateService = {
  // Rates for the currencies given; makes no queries when all are dirhams.
  async load(userId: string, currencies: Iterable<string>): Promise<Rates> {
    const foreign = [...new Set(currencies)].filter((c) => c !== BASE_CURRENCY);
    const entries = await Promise.all(
      foreign.map(async (currency): Promise<[string, CurrencyRate] | null> => {
        const [latest, markup] = await Promise.all([
          exchangeRateRepository.findLatest(currency),
          lastMarkup(userId, currency),
        ]);
        if (!latest) return null;
        return [
          currency,
          { official: latest.rate, expected: latest.rate.times(markup), date: latest.date },
        ];
      }),
    );
    return new Rates(new Map(entries.filter((e) => e !== null)));
  },

  async list(userId: string): Promise<{ currency: string; rate: number; date: string }[]> {
    const rates = await exchangeRateService.load(userId, FOREIGN_CURRENCIES);
    return FOREIGN_CURRENCIES.map((currency) => {
      const { expected, date } = rates.get(currency);
      return {
        currency,
        rate: expected.toDecimalPlaces(6).toNumber(),
        date: date.toISOString().slice(0, 10),
      };
    });
  },

  // Saves the newest published rates. A failure keeps the last saved ones.
  async refresh(): Promise<void> {
    await Promise.all(
      FOREIGN_CURRENCIES.map(async (currency) => {
        try {
          const res = await fetch(
            `${SOURCE}?base=${currency}&quotes=${BASE_CURRENCY}&providers=BAM`,
            { signal: AbortSignal.timeout(15_000) },
          );
          if (!res.ok) throw new Error(`HTTP ${res.status}`);
          const [latest] = responseSchema.parse(await res.json());
          await exchangeRateRepository.save(
            currency,
            new Date(`${latest!.date}T00:00:00.000Z`),
            new Prisma.Decimal(latest!.rate),
          );
        } catch (err) {
          logger.warn({ err, currency }, 'exchange rate update failed; keeping the last rate');
        }
      }),
    );
  },
};
