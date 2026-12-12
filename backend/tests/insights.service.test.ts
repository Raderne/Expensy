import { beforeEach, describe, expect, it, vi } from 'vitest';
import { Prisma } from '../src/lib/prismaTypes.js';
import { AppError } from '../src/lib/errors.js';

function expenseRow(id: string, amount: number, note: string, recurringExpenseId: string | null = null) {
  return {
    id,
    note,
    amount: new Prisma.Decimal(-amount),
    sharedOwedTotal: new Prisma.Decimal(0),
    occurredAt: new Date('2026-06-10T00:00:00.000Z'),
    recurringExpenseId,
    categoryId: 'c1',
    category: { label: 'Food' },
  };
}

vi.mock('../src/repositories/transactionRepository.js', () => ({
  transactionRepository: {
    summarize: vi.fn(async () => ({ balance: 8000, income: 3000, expenses: 2000 })),
    findExpensesForInsights: vi.fn(async () => [
      expenseRow('t1', 12, 'Lunch with Dana'),
      expenseRow('t2', 14, 'Lunch with Dana'),
      expenseRow('t3', 1200, 'Rent', 'r1'),
    ]),
  },
}));

vi.mock('../src/repositories/contactRepository.js', () => ({
  contactRepository: { findByUser: vi.fn(async () => [{ name: 'Dana' }]) },
}));

vi.mock('../src/repositories/budgetRepository.js', () => ({
  budgetRepository: {
    findByUser: vi.fn(async () => ({ amount: new Prisma.Decimal(2_500) })),
  },
}));

vi.mock('../src/repositories/monthlyBudgetRepository.js', () => ({
  monthlyBudgetRepository: {
    findByUserMonths: vi.fn(async () => [
      {
        month: '2026-06',
        amount: new Prisma.Decimal(2_400),
        allocated: new Prisma.Decimal(0),
        closed: true,
      },
    ]),
  },
}));

vi.mock('../src/repositories/goalRepository.js', () => ({
  goalRepository: {
    findByUser: vi.fn(async () => [
      {
        id: 'g1',
        name: 'Trip',
        savedAmount: new Prisma.Decimal(200),
        targetAmount: new Prisma.Decimal(1_000),
        targetDate: new Date('2026-12-01T00:00:00.000Z'),
      },
    ]),
  },
}));

vi.mock('../src/services/analyticsService.js', () => ({
  analyticsService: {
    getBreakdown: vi.fn(async (_userId: string, month: string) => ({
      month,
      total: 2000,
      breakdown: [
        { categoryId: 'c1', key: 'food', label: 'Food', color: '#000', amount: 1200, pct: 0.6 },
        { categoryId: 'c2', key: 'fun', label: 'Fun', color: '#111', amount: 800, pct: 0.4 },
      ],
    })),
  },
}));

vi.mock('../src/services/recurringExpenseService.js', () => ({
  recurringExpenseService: {
    list: vi.fn(async () => [
      { id: 'r1', categoryId: 'c9', label: 'Rent', amount: 1200, baseAmount: 1200, frequency: 'MONTHLY', intervalDays: null, isActive: true },
      { id: 'r2', categoryId: 'c9', label: 'Gym', amount: 40, baseAmount: 40, frequency: 'WEEKLY', intervalDays: null, isActive: true },
      { id: 'r3', categoryId: 'c9', label: 'Old plan', amount: 99, baseAmount: 99, frequency: 'MONTHLY', intervalDays: null, isActive: false },
    ]),
    listUpcoming: vi.fn(async () => []),
  },
}));

vi.mock('../src/services/incomeService.js', () => ({
  incomeService: {
    listRecurring: vi.fn(async () => [
      { label: 'Salary', amount: 3000, dayOfMonth: 25, isActive: true },
    ]),
  },
}));

const runAiTask = vi.fn();
vi.mock('../src/ai/aiService.js', () => ({
  runAiTask: (...args: unknown[]) => runAiTask(...args),
  defineAiTask: (key: string) => ({ key }),
}));

const { insightsService } = await import('../src/services/insightsService.js');
const { transactionRepository } = await import('../src/repositories/transactionRepository.js');

const validAiResponse = {
  headline: 'You kept 1,000 DH of the 3,000 DH that came in.',
  detail: 'Food was the largest category.',
  opportunities: [
    { candidateId: 'habit_1', title: 'Lunches out add up', detail: 'Pack lunch twice a week.' },
  ],
  nextMove: [{ title: 'Top up Trip', detail: 'Move part of the leftover to Trip.' }],
  goingWell: [{ factId: 'savings_rate', text: 'You kept a third of your income.' }],
};

beforeEach(() => {
  runAiTask.mockReset();
  runAiTask.mockResolvedValue(validAiResponse);
  vi.mocked(transactionRepository.summarize).mockReset();
  vi.mocked(transactionRepository.summarize).mockResolvedValue({
    balance: 8000,
    income: 3000,
    expenses: 2000,
  });
});

describe('insightsService.getInsights', () => {
  it('sends notes without contact names and keeps server amounts', async () => {
    const report = await insightsService.getInsights('u_vars', '2026-06', {});

    expect(runAiTask).toHaveBeenCalledOnce();
    const vars = runAiTask.mock.calls[0]![1] as { analysisPacket: string };
    const packet = JSON.parse(vars.analysisPacket) as {
      facts: { id: string; text: string }[];
      candidates: { id: string; monthlySaving: number }[];
      expenses: string[];
    };
    expect(packet.facts.find((f) => f.id === 'income')?.text).toContain('3,000 DH');
    expect(packet.facts.find((f) => f.id === 'budget')?.text).toContain('2,400 DH');
    expect(packet.facts.find((f) => f.id === 'goals')?.text).toContain('Trip');
    expect(packet.expenses.some((line) => line.includes('Lunch with someone'))).toBe(true);
    expect(vars.analysisPacket).not.toContain('Dana');
    expect(vars.analysisPacket).not.toContain('Old plan');
    expect(packet.candidates.map((c) => c.id)).toEqual(
      expect.arrayContaining(['habit_1', 'bill_1', 'bill_2']),
    );

    expect(report.aiStatus).toBe('generated');
    expect(report.scorecard.savingsRatePct).toBe(33);
    expect(report.opportunities[0]).toMatchObject({
      id: 'habit_1',
      monthlySaving: 13,
      transactionIds: ['t1', 't2'],
    });
    // Budget 2,400 − spending 2,000 leaves 400; Trip needs 800.
    expect(report.nextMove).toMatchObject({ goalId: 'g1', amount: 400, title: 'Top up Trip' });
    expect(report.goingWell?.text).toBe('You kept a third of your income.');
    expect(report.verdict.headline).toBe(validAiResponse.headline);

    const froms = vi.mocked(transactionRepository.summarize).mock.calls.map((call) => call[1] as Date);
    expect(froms.some((d) => d.toISOString().startsWith('2026-01'))).toBe(true);
    expect(froms.some((d) => d.toISOString().startsWith('2025-12'))).toBe(false);
  });

  it('serves the cached insight when the snapshot is unchanged', async () => {
    await insightsService.getInsights('u_cache', '2026-06', {});
    await insightsService.getInsights('u_cache', '2026-06', {});
    expect(runAiTask).toHaveBeenCalledOnce();
  });

  it('recomputes when the underlying figures change, without an explicit refresh', async () => {
    await insightsService.getInsights('u_hash', '2026-06', {});
    vi.mocked(transactionRepository.summarize).mockResolvedValue({
      balance: 1000,
      income: 5000,
      expenses: 1000,
    });
    await insightsService.getInsights('u_hash', '2026-06', {});
    expect(runAiTask).toHaveBeenCalledTimes(2);
  });

  it('recomputes when refresh is requested', async () => {
    await insightsService.getInsights('u_refresh', '2026-06', {});
    await insightsService.getInsights('u_refresh', '2026-06', { refresh: true });
    expect(runAiTask).toHaveBeenCalledTimes(2);
  });

  it('throws INSUFFICIENT_DATA when the focal month has no activity', async () => {
    vi.mocked(transactionRepository.summarize).mockResolvedValueOnce({
      balance: 0,
      income: 0,
      expenses: 0,
    });

    await expect(insightsService.getInsights('u_empty', '2026-06', {})).rejects.toMatchObject({
      status: 422,
      code: 'INSUFFICIENT_DATA',
    });
    expect(runAiTask).not.toHaveBeenCalled();
  });

  it('falls back to calculated copy when the model cites an unknown id', async () => {
    runAiTask.mockResolvedValueOnce({
      ...validAiResponse,
      headline: 'Invented takeaway.',
      opportunities: [{ candidateId: 'made_up', title: 'Nope', detail: 'Not real.' }],
    });

    const report = await insightsService.getInsights('u_ground', '2026-06', {});
    expect(report.aiStatus).toBe('unavailable');
    expect(report.verdict.headline).toBe('You kept 1,000 DH of the 3,000 DH that came in.');
    expect(report.opportunities.length).toBeGreaterThan(0);
    expect(report.scorecard.income).toBe(3000);
  });

  it('falls back when Gemini is unavailable and does not cache that failure', async () => {
    runAiTask.mockRejectedValueOnce(
      new AppError({ status: 503, code: 'AI_UNAVAILABLE', message: 'down' }),
    );
    const first = await insightsService.getInsights('u_down', '2026-06', {});
    expect(first.aiStatus).toBe('unavailable');
    expect(first.scorecard.expenses).toBe(2000);

    runAiTask.mockResolvedValueOnce(validAiResponse);
    const second = await insightsService.getInsights('u_down', '2026-06', {});
    expect(second.aiStatus).toBe('generated');
    expect(runAiTask).toHaveBeenCalledTimes(2);
  });
});
