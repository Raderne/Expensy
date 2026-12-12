import { prisma } from '../lib/prisma.js';

export const userRepository = {
  findByEmail: (email: string) =>
    prisma.user.findFirst({ where: { email } }),

  findById: (id: string) =>
    prisma.user.findFirst({ where: { id } }),

  create: (data: { email: string; passwordHash: string; name: string }) =>
    prisma.user.create({ data }),

  updateName: (id: string, name: string) =>
    prisma.user.update({ where: { id }, data: { name } }),

  updatePasswordHash: (id: string, passwordHash: string) =>
    prisma.user.update({ where: { id }, data: { passwordHash } }),

  updateOpeningBalance: (id: string, openingBalance: number) =>
    prisma.user.update({ where: { id }, data: { openingBalance } }),

  getOpeningBalance: async (id: string): Promise<number> => {
    const user = await prisma.user.findFirst({
      where: { id },
      select: { openingBalance: true },
    });
    return user?.openingBalance.toNumber() ?? 0;
  },

  updateExtraCurrencies: async (id: string, extraCurrencies: string[]): Promise<string[]> => {
    const user = await prisma.user.update({ where: { id }, data: { extraCurrencies } });
    return user.extraCurrencies;
  },

  getExtraCurrencies: async (id: string): Promise<string[]> => {
    const user = await prisma.user.findFirst({
      where: { id },
      select: { extraCurrencies: true },
    });
    return user?.extraCurrencies ?? [];
  },
};

export type UserRepository = typeof userRepository;
