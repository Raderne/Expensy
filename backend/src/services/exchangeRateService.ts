import { z } from 'zod';
import { BASE_CURRENCY, DEFAULT_CURRENCIES } from '../lib/currency.js';
import { AppError } from '../lib/errors.js';
import { logger } from '../lib/logger.js';
import { Prisma } from '../lib/prismaTypes.js';
import { exchangeRateRepository } from '../repositories/exchangeRateRepository.js';
import { transactionRepository } from '../repositories/transactionRepository.js';
import { userRepository } from '../repositories/userRepository.js';

// Frankfurter republishes Bank Al-Maghrib's daily rates. No key needed; nothing
// about the user is sent.
const SOURCE = `https://api.frankfurter.dev/v2/rates?base=${BASE_CURRENCY}&providers=BAM`;

const responseSchema = z
  .array(
    z.object({
      date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
      quote: z.string().regex(/^[A-Z]{3}$/),
      // Units for one dirham.
      rate: z.number().positive(),
    }),
  )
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

const markupOf = (
  last:
    | {
        amount: Prisma.Decimal;
        originalAmount: Prisma.Decimal | null;
        exchangeRate: Prisma.Decimal | null;
      }
    | undefined,
): Prisma.Decimal => {
  const none = new Prisma.Decimal(1);
  if (!last?.originalAmount || !last.exchangeRate) return none;
  const atOfficialRate = last.originalAmount.times(last.exchangeRate);
  if (atOfficialRate.lte(0)) return none;
  const markup = last.amount.abs().div(atOfficialRate);
  return markup.gte(MIN_MARKUP) && markup.lte(MAX_MARKUP) ? markup : none;
};

const loadAll = async (userId: string): Promise<Map<string, CurrencyRate>> => {
  const [latest, payments] = await Promise.all([
    exchangeRateRepository.findLatest(),
    transactionRepository.findLastByCurrency(userId),
  ]);
  return new Map(
    latest.map(({ currency, rate, date }) => {
      const markup = markupOf(payments.find((p) => p.originalCurrency === currency));
      return [currency, { official: rate, expected: rate.times(markup), date }];
    }),
  );
};

export interface CurrenciesDto {
  // What the user added to the default dirham and dollar.
  selected: string[];
  // Every currency there is a rate for, and the dirhams one unit likely costs.
  rates: { currency: string; rate: number; date: string }[];
}

export const exchangeRateService = {
  // Makes no queries when every currency given is the dirham.
  async load(userId: string, currencies: Iterable<string>): Promise<Rates> {
    const foreign = [...currencies].some((c) => c !== BASE_CURRENCY);
    return new Rates(foreign ? await loadAll(userId) : new Map());
  },

  async list(userId: string): Promise<CurrenciesDto> {
    const [rates, selected] = await Promise.all([
      loadAll(userId),
      userRepository.getExtraCurrencies(userId),
    ]);
    return {
      selected,
      rates: [...rates].map(([currency, { expected, date }]) => ({
        currency,
        rate: expected.toDecimalPlaces(6).toNumber(),
        date: date.toISOString().slice(0, 10),
      })),
    };
  },

  // Replaces the currencies the user added. Bills already priced in a removed
  // one keep it.
  async select(userId: string, currencies: string[]): Promise<{ selected: string[] }> {
    const extra = [...new Set(currencies)].filter((c) => !DEFAULT_CURRENCIES.includes(c));
    await exchangeRateService.requireSupported(extra);
    return { selected: await userRepository.updateExtraCurrencies(userId, extra) };
  },

  // A bill in a currency without a rate could never be shown in dirhams.
  async requireSupported(currencies: string[]): Promise<void> {
    const foreign = currencies.filter((c) => c !== BASE_CURRENCY);
    if (foreign.length === 0) return;
    const known = new Set((await exchangeRateRepository.findLatest()).map((r) => r.currency));
    const unknown = foreign.find((c) => !known.has(c));
    if (unknown) {
      throw new AppError({
        status: 400,
        code: 'CURRENCY_NOT_SUPPORTED',
        message: `${unknown} is not supported`,
      });
    }
  },

  // Saves the newest published rates. A failure keeps the last saved ones.
  async refresh(): Promise<void> {
    try {
      const res = await fetch(SOURCE, { signal: AbortSignal.timeout(15_000) });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const published = responseSchema.parse(await res.json());
      await exchangeRateRepository.saveAll(
        published
          .filter((r) => r.quote !== BASE_CURRENCY)
          .map((r) => ({
            currency: r.quote,
            date: new Date(`${r.date}T00:00:00.000Z`),
            rate: new Prisma.Decimal(1).div(r.rate).toDecimalPlaces(8),
          })),
      );
    } catch (err) {
      logger.warn({ err }, 'exchange rate update failed; keeping the last rates');
    }
  },
};
