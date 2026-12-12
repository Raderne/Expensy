import type { Prisma } from '../lib/prismaTypes.js';
import { prisma } from '../lib/prisma.js';

export interface DailyRate {
  currency: string;
  date: Date;
  // Dirhams for one unit.
  rate: Prisma.Decimal;
}

export const exchangeRateRepository = {
  // The newest rate of every currency.
  findLatest: () => prisma.$queryRaw<DailyRate[]>`
    SELECT DISTINCT ON ("currency") "currency", "date", "rate"
    FROM "ExchangeRate"
    WHERE "deletedAt" IS NULL
    ORDER BY "currency", "date" DESC
  `,

  // A published rate doesn't change, so days already saved are skipped.
  saveAll: (rates: DailyRate[]) =>
    prisma.exchangeRate.createMany({ data: rates, skipDuplicates: true }),
};
