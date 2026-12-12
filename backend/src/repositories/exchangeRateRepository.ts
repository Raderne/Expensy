import { Prisma } from '../lib/prismaTypes.js';
import { prisma } from '../lib/prisma.js';

export const exchangeRateRepository = {
  findLatest: (currency: string) =>
    prisma.exchangeRate.findFirst({ where: { currency }, orderBy: [{ date: 'desc' }] }),

  save: (currency: string, date: Date, rate: Prisma.Decimal) =>
    prisma.exchangeRate.upsert({
      where: { currency_date: { currency, date } },
      create: { currency, date, rate },
      update: { rate },
    }),
};
