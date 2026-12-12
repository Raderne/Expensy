import { describe, expect, it } from 'vitest';
import {
  buildFinancialSnapshot,
  contiguousMonthsEnding,
  fallbackNarrative,
  resolveNarrative,
  safeLabel,
  scrubNote,
  snapshotFingerprint,
  toAnalysisPacket,
  type AiNarrative,
  type SnapshotBuildInput,
  type SnapshotExpenseInput,
} from '../src/services/financialSnapshot.js';

const expense = (
  id: string,
  amount: number,
  note: string | null,
  extra: Partial<SnapshotExpenseInput> = {},
): SnapshotExpenseInput => ({
  id,
  amount,
  note,
  categoryId: 'food',
  categoryLabel: 'Food',
  recurring: false,
  occurredAt: '2026-06-10T00:00:00.000Z',
  ...extra,
});

const base = (overrides: Partial<SnapshotBuildInput> = {}): SnapshotBuildInput => ({
  month: '2026-06',
  months: [
    { month: '2026-01', income: 0, expenses: 0, budgetAmount: null },
    { month: '2026-02', income: 3000, expenses: 1800, budgetAmount: 2500 },
    { month: '2026-03', income: 3000, expenses: 2100, budgetAmount: 2500 },
    { month: '2026-04', income: 3000, expenses: 1900, budgetAmount: 2500 },
    { month: '2026-05', income: 2800, expenses: 2000, budgetAmount: 2500 },
    { month: '2026-06', income: 3000, expenses: 2600, budgetAmount: 2400 },
  ],
  categoriesByMonth: {
    '2026-02': [{ categoryId: 'food', label: 'Food', amount: 400 }],
    '2026-03': [{ categoryId: 'food', label: 'Food', amount: 500 }],
    '2026-04': [{ categoryId: 'food', label: 'Food', amount: 450 }],
    '2026-05': [{ categoryId: 'food', label: 'Food', amount: 450 }],
    '2026-06': [
      { categoryId: 'food', label: 'Food', amount: 1500 },
      { categoryId: 'fun', label: 'Fun', amount: 400 },
    ],
  },
  recurringExpenses: [
    { id: 'r_rent', label: 'Rent', monthlyAmount: 1200 },
    { id: 'r_tv', label: 'Netflix', monthlyAmount: 15.99 },
  ],
  recurringIncome: [{ label: 'Salary', monthlyAmount: 3000 }],
  upcoming: [{ label: 'Netflix', amount: 15.99, dueAt: '2026-07-05T00:00:00.000Z' }],
  upcomingIncome: [{ label: 'Salary', amount: 3000, dueAt: '2026-07-01T00:00:00.000Z' }],
  goals: [
    {
      id: 'g_trip',
      name: 'Trip',
      savedAmount: 200,
      targetAmount: 1000,
      targetDate: '2026-12-01T00:00:00.000Z',
    },
  ],
  expenses: [
    expense('t1', 12, 'Lunch'),
    expense('t2', 14, 'lunch!'),
    expense('t3', 16, ' Lunch '),
    expense('t4', 1200, 'Rent June', { recurring: true }),
    expense('t5', 4.5, 'Coffee at Blue Bottle'),
    expense('t6', 5, 'Latte with Sam'),
  ],
  now: '2026-07-02T00:00:00.000Z',
  ...overrides,
});

const ai = (overrides: Partial<AiNarrative> = {}): AiNarrative => ({
  headline: 'You kept $400 of the $3,000 that came in.',
  detail: 'Spending is 108% of the $2,400 budget.',
  opportunities: [{ candidateId: 'habit_1', title: 'Lunches out add up', detail: 'Pack lunch twice a week.' }],
  nextMove: [],
  goingWell: [{ factId: 'income', text: 'Income held steady.' }],
  ...overrides,
});

describe('financial snapshot', () => {
  it('uses six contiguous months ending on the focal month, across a year boundary', () => {
    expect(contiguousMonthsEnding('2026-01', 6)).toEqual([
      '2025-08',
      '2025-09',
      '2025-10',
      '2025-11',
      '2025-12',
      '2026-01',
    ]);
  });

  it('computes the scorecard and an "over" verdict when spending passes the budget', () => {
    const snapshot = buildFinancialSnapshot(base());
    expect(snapshot.scorecard).toMatchObject({
      income: 3000,
      expenses: 2600,
      net: 400,
      savingsRatePct: 13,
      budgetPct: 108,
      expenseChangePct: 30,
    });
    expect(snapshot.verdict).toEqual({ tone: 'over', label: 'Over the line' });
  });

  it('calls a high-saving month within budget strong', () => {
    const months = base().months.slice(0, -1);
    const snapshot = buildFinancialSnapshot(
      base({ months: [...months, { month: '2026-06', income: 3000, expenses: 1000, budgetAmount: 2400 }] }),
    );
    expect(snapshot.verdict.tone).toBe('strong');
  });

  it('finds habits from repeated notes and skips recurring bills', () => {
    const snapshot = buildFinancialSnapshot(base());
    const habit = snapshot.opportunities.find((o) => o.id === 'habit_1');
    expect(habit).toMatchObject({
      kind: 'habit',
      monthlySaving: 21,
      transactionIds: ['t1', 't2', 't3'],
      target: 'transactions',
    });
    expect(habit?.chips[1]).toEqual({ label: 'Total', amount: 42 });
    expect(snapshot.opportunities.some((o) => o.transactionIds.includes('t4'))).toBe(false);
  });

  it('turns a category well above its usual into a saving equal to the excess', () => {
    const snapshot = buildFinancialSnapshot(base());
    const cat = snapshot.opportunities.find((o) => o.id === 'cat_1');
    expect(cat).toMatchObject({ categoryId: 'food', monthlySaving: 1050 });
  });

  it('offers bills as candidates but the fallback ranks them after habits', () => {
    const snapshot = buildFinancialSnapshot(base());
    expect(snapshot.opportunities.filter((o) => o.kind === 'bill').map((o) => o.id)).toEqual([
      'bill_1',
      'bill_2',
    ]);
    const fallback = fallbackNarrative(snapshot);
    expect(fallback.opportunities.map((o) => o.kind)).toEqual(['category', 'habit', 'bill']);
  });

  it('scrubs contact names, emails and long numbers from notes', () => {
    expect(scrubNote('Dinner with Sam, card 4111 1111 1111', ['Sam'])).toBe(
      'Dinner with someone, card [number]',
    );
    expect(scrubNote('Paid jo@x.com back', [])).toBe('Paid [email] back');
    const packet = JSON.stringify(toAnalysisPacket(buildFinancialSnapshot(base({ scrubNames: ['Sam'] }))));
    expect(packet).toContain('Latte with someone');
    expect(packet).not.toContain('Sam');
  });

  it('strips template braces from user-entered labels', () => {
    expect(safeLabel('Food {{analysisPacket}}')).toBe('Food analysisPacket');
  });

  it('moves a finished month leftover to the goal, net of what was already allocated', () => {
    const months = base().months.slice(0, -1);
    const snapshot = buildFinancialSnapshot(
      base({
        months: [...months, { month: '2026-06', income: 3000, expenses: 2000, budgetAmount: 2400 }],
        monthlyBudget: { allocated: 100, closed: true },
      }),
    );
    expect(snapshot.nextMove).toMatchObject({
      goalId: 'g_trip',
      amount: 300,
      remaining: 800,
      basis: 'surplus',
    });
  });

  it('suggests the monthly amount a goal needs while the month is in progress', () => {
    const months = base().months.slice(0, -1);
    const snapshot = buildFinancialSnapshot(
      base({
        months: [...months, { month: '2026-06', income: 3000, expenses: 1000, budgetAmount: 2400 }],
        monthProgress: 0.5,
        now: '2026-06-15T00:00:00.000Z',
      }),
    );
    // 800 to go over 7 months (June to December) is 115 a month.
    expect(snapshot.nextMove).toMatchObject({ amount: 115, basis: 'monthly_need' });
  });

  it('sets bills aside when judging a month in progress', () => {
    const months = base().months.slice(0, -1);
    const verdict = (recurring: boolean) =>
      buildFinancialSnapshot(
        base({
          months: [...months, { month: '2026-06', income: 3000, expenses: 1300, budgetAmount: 2400 }],
          expenses: [expense('t1', 1200, 'Rent June', { recurring }), expense('t2', 100, 'Food')],
          upcoming: [],
          monthProgress: 0.1,
          now: '2026-06-03T00:00:00.000Z',
        }),
      ).verdict.tone;
    expect(verdict(true)).not.toBe('watch');
    expect(verdict(false)).toBe('watch');
  });

  it('has no next move when nothing is left over', () => {
    expect(buildFinancialSnapshot(base({ monthlyBudget: { allocated: 0, closed: false } })).nextMove).toBeNull();
  });

  it('lists bills and expected income together by date', () => {
    const snapshot = buildFinancialSnapshot(base());
    expect(snapshot.comingUp.map((c) => [c.label, c.kind])).toEqual([
      ['Salary', 'income'],
      ['Netflix', 'bill'],
    ]);
  });

  it('changes fingerprint when notes change', () => {
    const a = snapshotFingerprint(buildFinancialSnapshot(base()));
    const b = snapshotFingerprint(
      buildFinancialSnapshot(base({ expenses: [expense('t1', 12, 'Taxi')] })),
    );
    expect(a).not.toBe(b);
  });
});

describe('resolveNarrative', () => {
  const snapshot = buildFinancialSnapshot(base());

  it('keeps grounded prose and attaches server amounts', () => {
    const narrative = resolveNarrative(ai(), snapshot);
    expect(narrative?.opportunities[0]).toMatchObject({
      id: 'habit_1',
      title: 'Lunches out add up',
      monthlySaving: 21,
    });
    expect(narrative?.goingWell?.factId).toBe('income');
  });

  it('rejects an unknown candidate id', () => {
    expect(
      resolveNarrative(
        ai({ opportunities: [{ candidateId: 'bill_99', title: 'x', detail: 'y' }] }),
        snapshot,
      ),
    ).toBeNull();
  });

  it('rejects a figure the packet does not contain', () => {
    expect(resolveNarrative(ai({ detail: 'You could save $5,321 a year.' }), snapshot)).toBeNull();
  });

  it('sums a model-made group of expenses on the server', () => {
    const refs = snapshot.expenseRefs
      .filter((e) => e.id === 't5' || e.id === 't6')
      .map((e) => e.ref);
    const narrative = resolveNarrative(
      ai({
        opportunities: [
          { candidateId: 'group', expenseRefs: refs, title: 'Coffee runs', detail: 'Brew at home on weekdays.' },
        ],
      }),
      snapshot,
    );
    expect(narrative?.opportunities[0]).toMatchObject({
      kind: 'group',
      transactionIds: expect.arrayContaining(['t5', 't6']),
      monthlySaving: 5,
    });
  });

  it('rejects a group that includes a recurring bill', () => {
    const refs = snapshot.expenseRefs.filter((e) => e.id === 't4' || e.id === 't5').map((e) => e.ref);
    expect(
      resolveNarrative(
        ai({ opportunities: [{ candidateId: 'group', expenseRefs: refs, title: 'x', detail: 'y' }] }),
        snapshot,
      ),
    ).toBeNull();
  });

  it('fills the next move from the server when the model leaves it out', () => {
    const months = base().months.slice(0, -1);
    const withMove = buildFinancialSnapshot(
      base({ months: [...months, { month: '2026-06', income: 3000, expenses: 2000, budgetAmount: 2400 }] }),
    );
    const narrative = resolveNarrative(
      ai({ headline: 'You kept $1,000 of the $3,000 that came in.', detail: 'Food led spending.' }),
      withMove,
    );
    expect(narrative?.nextMove?.title).toBe('Add to Trip');
  });
});
