import { createHash } from 'node:crypto';
import { monthLabel } from '../lib/month.js';

/** Bump when the report shape or grounding rules change so old caches miss. */
export const INSIGHTS_REPORT_VERSION = 3;
export const INSIGHTS_HISTORY_MONTHS = 6;
export const INSIGHTS_CURRENCY_CODE = 'MAD';

const TOP_CATEGORIES = 5;
const TOP_BILLS = 4;
const TOP_HABITS = 4;
const TOP_GOALS = 5;
const TOP_COMING_UP = 6;
const PACKET_EXPENSES = 80;
const MAX_OPPORTUNITIES = 3;

export type InsightActionTarget =
  | 'transactions'
  | 'recurring_expenses'
  | 'income_sources'
  | 'goals'
  | 'budget';

export type VerdictTone = 'strong' | 'steady' | 'watch' | 'over';
export type OpportunityKind = 'bill' | 'habit' | 'category' | 'group';

export interface SnapshotMonthInput {
  month: string;
  income: number;
  expenses: number;
  /** Recorded cap, or the template cap for the focal month only. */
  budgetAmount: number | null;
}

export interface SnapshotCategoryInput {
  categoryId: string;
  label: string;
  amount: number;
}

export interface SnapshotExpenseInput {
  id: string;
  note: string | null;
  /** The user's own share, positive. */
  amount: number;
  categoryId: string;
  categoryLabel: string;
  /** Created by a recurring bill. */
  recurring: boolean;
  occurredAt: string;
}

export interface SnapshotBuildInput {
  /** Focal `YYYY-MM`. `months` must be the contiguous window ending here. */
  month: string;
  months: SnapshotMonthInput[];
  categoriesByMonth: Record<string, SnapshotCategoryInput[]>;
  recurringExpenses: { id: string; label: string; monthlyAmount: number; categoryId?: string }[];
  recurringIncome: { label: string; monthlyAmount: number }[];
  /** Bills due in the next 30 days. */
  upcoming: { label: string; amount: number; dueAt: string }[];
  /** Recurring income expected in the next 30 days. */
  upcomingIncome?: { label: string; amount: number; dueAt: string }[];
  goals: {
    id?: string;
    name: string;
    savedAmount: number;
    targetAmount: number;
    targetDate: string | null;
  }[];
  /** The month's own budget row: what was already moved to goals from it. */
  monthlyBudget?: { allocated: number; closed: boolean } | null;
  /** Focal-month expenses with notes. */
  expenses?: SnapshotExpenseInput[];
  /** Share of the focal month elapsed, 0..1 (1 for a past month). */
  monthProgress?: number;
  /** Names to remove from notes before they reach the model (contacts). */
  scrubNames?: string[];
  /** ISO "now", for months-left math on goals. */
  now?: string;
}

export interface Scorecard {
  income: number;
  expenses: number;
  net: number;
  savingsRatePct: number | null;
  budgetAmount: number | null;
  budgetPct: number | null;
  incomeChangePct: number | null;
  expenseChangePct: number | null;
}

export interface TrendPoint {
  month: string;
  income: number;
  expenses: number;
  net: number;
  savingsRatePct: number | null;
  hasActivity: boolean;
}

export interface CategoryChange {
  categoryId: string;
  label: string;
  amount: number;
  sharePct: number;
  baselineAmount: number | null;
  changePct: number | null;
}

export interface Commitments {
  recurringExpenseMonthly: number;
  recurringIncomeMonthly: number;
  /** Recurring income ÷ recurring expenses × 100. Null when there are no bills. */
  coveragePct: number | null;
}

export interface GoalOutlookItem {
  id: string | null;
  name: string;
  savedAmount: number;
  targetAmount: number;
  progressPct: number;
  targetDate: string | null;
}

export interface DataCoverage {
  historyMonths: number;
  windowMonths: number;
  hasBudget: boolean;
  hasRecurringIncome: boolean;
  hasRecurringExpenses: boolean;
  hasGoals: boolean;
  notesAnalysed: number;
  limitations: string[];
}

export interface InsightFact {
  id: string;
  text: string;
}

export interface Chip {
  label: string;
  amount: number | null;
}

/** A place the user could save, with the amount worked out by the server. */
export interface OpportunityCandidate {
  id: string;
  kind: OpportunityKind;
  target: InsightActionTarget;
  categoryId: string | null;
  transactionIds: string[];
  monthlySaving: number;
  title: string;
  reason: string;
  chips: Chip[];
  /** Fallback ranks bills last: only the model can tell rent from a streaming plan. */
  discretionary: boolean;
}

export interface ComingUpItem {
  label: string;
  amount: number;
  dueAt: string;
  kind: 'bill' | 'income';
}

export interface NextMove {
  goalId: string | null;
  goalName: string;
  amount: number;
  remaining: number;
  /** Where the amount comes from, for the prose. */
  basis: 'surplus' | 'monthly_need';
  reason: string;
}

export interface Verdict {
  tone: VerdictTone;
  label: string;
}

export interface PacketExpense {
  ref: string;
  id: string;
  amount: number;
  recurring: boolean;
}

export interface FinancialSnapshot {
  version: number;
  currencyCode: typeof INSIGHTS_CURRENCY_CODE;
  month: string;
  monthLabel: string;
  monthProgress: number;
  verdict: Verdict;
  scorecard: Scorecard;
  trend: TrendPoint[];
  categoryChanges: CategoryChange[];
  commitments: Commitments;
  goalOutlook: GoalOutlookItem[];
  dataCoverage: DataCoverage;
  facts: InsightFact[];
  opportunities: OpportunityCandidate[];
  comingUp: ComingUpItem[];
  nextMove: NextMove | null;
  /** Expense lines shown to the model, keyed by a short ref like `e12`. */
  expenseRefs: PacketExpense[];
  expenseLines: string[];
}

export interface AnalysisPacket {
  currencyCode: typeof INSIGHTS_CURRENCY_CODE;
  monthLabel: string;
  monthStatus: string;
  verdict: VerdictTone;
  historyMonths: number;
  limitations: string[];
  facts: InsightFact[];
  candidates: { id: string; kind: OpportunityKind; monthlySaving: number; reason: string }[];
  nextMove: string | null;
  expenses: string[];
}

export interface AiNarrative {
  headline: string;
  detail: string;
  opportunities: {
    candidateId: string;
    expenseRefs?: string[];
    title: string;
    detail: string;
  }[];
  nextMove: { title: string; detail: string }[];
  goingWell: { factId: string; text: string }[];
}

export interface ResolvedOpportunity {
  id: string;
  kind: OpportunityKind;
  target: InsightActionTarget;
  categoryId: string | null;
  transactionIds: string[];
  monthlySaving: number;
  title: string;
  detail: string;
  chips: Chip[];
}

export interface ResolvedNarrative {
  headline: string;
  detail: string;
  opportunities: ResolvedOpportunity[];
  nextMove: { title: string; detail: string } | null;
  goingWell: { factId: string; text: string } | null;
}

export interface InsightsReport {
  version: number;
  currencyCode: typeof INSIGHTS_CURRENCY_CODE;
  month: string;
  generatedAt: string;
  aiStatus: 'generated' | 'unavailable';
  verdict: { tone: VerdictTone; label: string; headline: string; detail: string };
  opportunities: ResolvedOpportunity[];
  comingUp: ComingUpItem[];
  nextMove:
    | (Omit<NextMove, 'reason' | 'basis'> & { title: string; detail: string })
    | null;
  goingWell: { text: string } | null;
  scorecard: Scorecard;
  trend: TrendPoint[];
  categoryChanges: CategoryChange[];
  dataCoverage: DataCoverage;
}

const round2 = (n: number): number => Math.round(n * 100) / 100;

/** `1,234 DH` for whole-ish or large amounts, `12.50 DH` otherwise. */
export const dirhams = (n: number): string => {
  const abs = Math.abs(round2(n));
  const whole = abs >= 100 || Number.isInteger(abs);
  const text = abs.toLocaleString('en-US', {
    minimumFractionDigits: whole ? 0 : 2,
    maximumFractionDigits: whole ? 0 : 2,
  });
  return `${n < 0 ? '-' : ''}${text} DH`;
};

/** Strip template braces so a user-chosen label cannot rewrite the prompt. */
export const safeLabel = (value: string): string =>
  value.replaceAll('{{', '').replaceAll('}}', '').replace(/\s+/g, ' ').trim().slice(0, 60);

const escapeRegex = (s: string): string => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/**
 * Notes go to the model, so take out what identifies people or accounts:
 * contact names, emails, and long digit runs (card, phone, IBAN pieces).
 */
export const scrubNote = (note: string, names: string[] = []): string => {
  let out = note
    .replace(/[\w.+-]+@[\w-]+\.[\w.]+/g, '[email]')
    .replace(/\d[\d\s-]{5,}\d/g, '[number]');
  for (const name of names) {
    const trimmed = name.trim();
    if (trimmed.length < 2) continue;
    out = out.replace(new RegExp(`\\b${escapeRegex(trimmed)}\\b`, 'gi'), 'someone');
  }
  return safeLabel(out);
};

/** Grouping key for a note: lower case, letters only, single spaces. */
export const noteKey = (note: string): string =>
  note
    .toLowerCase()
    .replace(/[^\p{L}\s]/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim();

export const shiftMonth = (month: string, delta: number): string => {
  const sep = month.indexOf('-');
  const year = Number(month.slice(0, sep));
  const m = Number(month.slice(sep + 1));
  const index = year * 12 + (m - 1) + delta;
  const shiftedYear = Math.floor(index / 12);
  const shiftedMonth = (((index % 12) + 12) % 12) + 1;
  return `${shiftedYear}-${String(shiftedMonth).padStart(2, '0')}`;
};

export const contiguousMonthsEnding = (month: string, count: number): string[] =>
  Array.from({ length: count }, (_, i) => shiftMonth(month, i - (count - 1)));

const pctChange = (current: number, previous: number): number | null =>
  previous > 0 ? Math.round(((current - previous) / previous) * 100) : null;

const savingsRate = (income: number, expenses: number): number | null =>
  income > 0 ? Math.round(((income - expenses) / income) * 100) : null;

const shortDate = (iso: string): string =>
  new Date(iso).toLocaleDateString('en-US', { month: 'short', day: 'numeric', timeZone: 'UTC' });

const monthsBetween = (fromIso: string, toIso: string): number => {
  const from = new Date(fromIso);
  const to = new Date(toIso);
  return (
    (to.getUTCFullYear() - from.getUTCFullYear()) * 12 + (to.getUTCMonth() - from.getUTCMonth())
  );
};

const VERDICT_LABELS: Record<VerdictTone, string> = {
  strong: 'Strong month',
  steady: 'Steady month',
  watch: 'Worth a look',
  over: 'Over the line',
};

const verdictTone = (
  scorecard: Scorecard,
  progress: number,
  bills: { paid: number; due: number },
): VerdictTone => {
  const { budgetAmount, budgetPct, expenses, savingsRatePct, income, net } = scorecard;
  if ((budgetPct != null && budgetPct > 100) || (income > 0 && net < 0)) return 'over';
  // Mid-month, set this month's bills aside and compare the rest of the spending
  // with how much of the month has gone by, as Home does. 10% of slack.
  const overPace =
    budgetAmount != null &&
    progress < 1 &&
    expenses >
      bills.paid + (budgetAmount - bills.paid - bills.due) * progress + budgetAmount * 0.1;
  if (overPace || (savingsRatePct != null && savingsRatePct < 10 && progress >= 1)) return 'watch';
  if (savingsRatePct != null && savingsRatePct >= 20 && (budgetPct == null || budgetPct <= 100)) {
    return 'strong';
  }
  return 'steady';
};

export const buildFinancialSnapshot = (input: SnapshotBuildInput): FinancialSnapshot => {
  const focal = input.months[input.months.length - 1];
  if (!focal || focal.month !== input.month || input.months.length === 0) {
    throw new Error('snapshot window must end on the focal month');
  }
  const progress = Math.min(1, Math.max(0, input.monthProgress ?? 1));
  const now = input.now ?? new Date().toISOString();
  const previous = input.months[input.months.length - 2];
  const label = monthLabel(input.month);
  const income = round2(focal.income);
  const expenses = round2(focal.expenses);
  const net = round2(income - expenses);
  const budgetAmount =
    focal.budgetAmount != null && focal.budgetAmount > 0 ? round2(focal.budgetAmount) : null;
  const scorecard: Scorecard = {
    income,
    expenses,
    net,
    savingsRatePct: savingsRate(income, expenses),
    budgetAmount,
    budgetPct: budgetAmount != null ? Math.round((expenses / budgetAmount) * 100) : null,
    incomeChangePct: previous ? pctChange(income, previous.income) : null,
    expenseChangePct: previous ? pctChange(expenses, previous.expenses) : null,
  };

  const trend: TrendPoint[] = input.months.map((m) => ({
    month: m.month,
    income: round2(m.income),
    expenses: round2(m.expenses),
    net: round2(m.income - m.expenses),
    savingsRatePct: savingsRate(m.income, m.expenses),
    hasActivity: m.income > 0 || m.expenses > 0,
  }));

  const priorActive = input.months.slice(0, -1).filter((m) => m.expenses > 0);
  const focalCategories = [...(input.categoriesByMonth[input.month] ?? [])]
    .filter((c) => c.amount > 0)
    .sort((a, b) => b.amount - a.amount);
  const categoryChanges: CategoryChange[] = focalCategories.map((cat) => {
    const samples =
      priorActive.length === 0
        ? null
        : priorActive.map((m) => {
            const match = (input.categoriesByMonth[m.month] ?? []).find(
              (c) => c.categoryId === cat.categoryId,
            );
            return match?.amount ?? 0;
          });
    const baseline =
      samples == null ? null : round2(samples.reduce((sum, n) => sum + n, 0) / samples.length);
    return {
      categoryId: cat.categoryId,
      label: safeLabel(cat.label) || 'Category',
      amount: round2(cat.amount),
      sharePct: expenses > 0 ? Math.round((cat.amount / expenses) * 100) : 0,
      baselineAmount: baseline,
      changePct: baseline != null && baseline > 0 ? pctChange(cat.amount, baseline) : null,
    };
  });

  const bills = [...input.recurringExpenses]
    .filter((r) => r.monthlyAmount > 0)
    .sort((a, b) => b.monthlyAmount - a.monthlyAmount);
  const recurringExpenseMonthly = round2(bills.reduce((sum, r) => sum + r.monthlyAmount, 0));
  const recurringIncomeMonthly = round2(
    input.recurringIncome.reduce((sum, r) => sum + Math.max(0, r.monthlyAmount), 0),
  );
  const commitments: Commitments = {
    recurringExpenseMonthly,
    recurringIncomeMonthly,
    coveragePct:
      recurringExpenseMonthly > 0
        ? Math.round((recurringIncomeMonthly / recurringExpenseMonthly) * 100)
        : null,
  };

  const goalOutlook: GoalOutlookItem[] = input.goals
    .map((g) => {
      const target = round2(Math.max(0, g.targetAmount));
      const saved = round2(Math.max(0, g.savedAmount));
      return {
        id: g.id ?? null,
        name: safeLabel(g.name) || 'Goal',
        savedAmount: saved,
        targetAmount: target,
        progressPct: target > 0 ? Math.round((saved / target) * 100) : 0,
        targetDate: g.targetDate,
      };
    })
    .sort((a, b) => b.targetAmount - b.savedAmount - (a.targetAmount - a.savedAmount))
    .slice(0, TOP_GOALS);

  // ── Expenses and notes ────────────────────────────────────────────────
  const names = input.scrubNames ?? [];
  const focalExpenses = (input.expenses ?? []).filter((e) => e.amount > 0);
  const notesAnalysed = focalExpenses.filter((e) => e.note && e.note.trim()).length;

  // Habits: the same note on two or more one-off expenses.
  const clusters = new Map<string, SnapshotExpenseInput[]>();
  for (const e of focalExpenses) {
    if (e.recurring || !e.note) continue;
    const key = noteKey(e.note);
    if (key.length < 2) continue;
    clusters.set(key, [...(clusters.get(key) ?? []), e]);
  }
  const habits = [...clusters.values()]
    .filter((rows) => rows.length >= 2)
    .map((rows) => ({ rows, total: round2(rows.reduce((s, r) => s + r.amount, 0)) }))
    .filter((h) => h.total >= 10)
    .sort((a, b) => b.total - a.total)
    .slice(0, TOP_HABITS);

  const opportunities: OpportunityCandidate[] = [];
  habits.forEach((h, i) => {
    const note = scrubNote(h.rows[0]!.note!, names) || 'Repeated expense';
    const category = mostCommon(h.rows.map((r) => r.categoryId));
    opportunities.push({
      id: `habit_${i + 1}`,
      kind: 'habit',
      target: 'transactions',
      categoryId: category,
      transactionIds: h.rows.map((r) => r.id),
      monthlySaving: Math.round(h.total / 2),
      title: `"${note}" adds up`,
      reason: `Notes say "${note}" ${h.rows.length} times in ${label}, ${dirhams(h.total)} in total. Halving it keeps about ${dirhams(Math.round(h.total / 2))} a month.`,
      chips: [
        { label: `${h.rows.length} times`, amount: null },
        { label: 'Total', amount: h.total },
      ],
      discretionary: true,
    });
  });

  categoryChanges
    .filter(
      (c) =>
        c.baselineAmount != null &&
        c.changePct != null &&
        c.changePct >= 25 &&
        c.amount - c.baselineAmount >= 20,
    )
    .sort((a, b) => b.amount - b.baselineAmount! - (a.amount - a.baselineAmount!))
    .slice(0, 2)
    .forEach((c, i) => {
      const extra = Math.round(c.amount - c.baselineAmount!);
      opportunities.push({
        id: `cat_${i + 1}`,
        kind: 'category',
        target: 'transactions',
        categoryId: c.categoryId,
        transactionIds: focalExpenses
          .filter((e) => e.categoryId === c.categoryId && !e.recurring)
          .map((e) => e.id),
        monthlySaving: extra,
        title: `${c.label} is above usual`,
        reason: `${c.label} is ${dirhams(c.amount)} in ${label}, ${c.changePct}% over its ${dirhams(c.baselineAmount!)} average. Getting back to usual keeps about ${dirhams(extra)}.`,
        chips: [
          { label: 'This month', amount: c.amount },
          { label: 'Usual', amount: c.baselineAmount },
        ],
        discretionary: true,
      });
    });

  bills.slice(0, TOP_BILLS).forEach((b, i) => {
    const billLabel = safeLabel(b.label) || 'Bill';
    const monthly = round2(b.monthlyAmount);
    const sharePct = expenses > 0 ? Math.round((monthly / expenses) * 100) : null;
    opportunities.push({
      id: `bill_${i + 1}`,
      kind: 'bill',
      target: 'recurring_expenses',
      categoryId: b.categoryId ?? null,
      transactionIds: [],
      monthlySaving: monthly,
      title: `Review ${billLabel}`,
      reason: `${billLabel} renews at ${dirhams(monthly)} a month${
        sharePct != null ? `, ${sharePct}% of ${label} spending` : ''
      }. Cancelling or downgrading it saves up to that.`,
      chips: [{ label: billLabel, amount: monthly }],
      discretionary: false,
    });
  });

  // Expense lines the model may group by meaning (coffee shops, rides…).
  const lined = [...focalExpenses]
    .sort((a, b) => Number(Boolean(b.note)) - Number(Boolean(a.note)) || b.amount - a.amount)
    .slice(0, PACKET_EXPENSES)
    .sort((a, b) => a.occurredAt.localeCompare(b.occurredAt));
  const expenseRefs: PacketExpense[] = [];
  const expenseLines: string[] = [];
  lined.forEach((e, i) => {
    const ref = `e${i + 1}`;
    expenseRefs.push({ ref, id: e.id, amount: round2(e.amount), recurring: e.recurring });
    const note = e.note ? scrubNote(e.note, names) : '';
    expenseLines.push(
      `${ref} | ${shortDate(e.occurredAt)} | ${safeLabel(e.categoryLabel)} | ${dirhams(e.amount)}${
        e.recurring ? ' | recurring bill' : ''
      }${note ? ` | ${note}` : ''}`,
    );
  });

  // ── Coming up ────────────────────────────────────────────────────────
  const comingUp: ComingUpItem[] = [
    ...input.upcoming.map((u) => ({
      label: safeLabel(u.label) || 'Bill',
      amount: round2(u.amount),
      dueAt: u.dueAt,
      kind: 'bill' as const,
    })),
    ...(input.upcomingIncome ?? []).map((u) => ({
      label: safeLabel(u.label) || 'Income',
      amount: round2(u.amount),
      dueAt: u.dueAt,
      kind: 'income' as const,
    })),
  ]
    .sort((a, b) => a.dueAt.localeCompare(b.dueAt))
    .slice(0, TOP_COMING_UP);

  // ── Next move: the month's leftover toward a goal ─────────────────────
  const allocated = round2(Math.max(0, input.monthlyBudget?.allocated ?? 0));
  const budgetLeft = budgetAmount != null ? budgetAmount - expenses : net;
  const available = Math.floor(Math.max(0, Math.min(budgetLeft, net) - allocated));
  let nextMove: NextMove | null = null;
  const open = goalOutlook.filter((g) => g.targetAmount > g.savedAmount);
  if (open.length > 0 && available >= 1) {
    // Nearest deadline first, then the biggest gap.
    const goal = [...open].sort((a, b) => {
      if (a.targetDate && b.targetDate) return a.targetDate.localeCompare(b.targetDate);
      if (a.targetDate) return -1;
      if (b.targetDate) return 1;
      return b.targetAmount - b.savedAmount - (a.targetAmount - a.savedAmount);
    })[0]!;
    const remaining = round2(goal.targetAmount - goal.savedAmount);
    let need: number | null = null;
    if (progress < 1 && goal.targetDate) {
      const monthsLeft = Math.max(1, monthsBetween(now, goal.targetDate) + 1);
      need = Math.ceil(remaining / monthsLeft);
    }
    const basis: NextMove['basis'] = need != null ? 'monthly_need' : 'surplus';
    const amount = Math.floor(Math.min(remaining, need ?? remaining, available));
    if (amount >= 1) {
      const finishes = amount >= remaining;
      const due = goal.targetDate ? shortDate(goal.targetDate) : null;
      nextMove = {
        goalId: goal.id,
        goalName: goal.name,
        amount,
        remaining,
        basis,
        reason:
          `${goal.name} has ${dirhams(goal.savedAmount)} of ${dirhams(goal.targetAmount)}, ${dirhams(remaining)} to go${
            due ? `, target ${due}` : ''
          }. ` +
          (basis === 'monthly_need'
            ? `Staying on track takes about ${dirhams(need!)} a month; ${label} has ${dirhams(available)} left to put aside.`
            : `${label} left ${dirhams(available)} unspent after ${
                allocated > 0 ? `the ${dirhams(allocated)} already moved to goals` : 'spending'
              }. Moving ${dirhams(amount)} ${finishes ? 'completes the goal' : 'brings it closer'}.`),
      };
    }
  }

  const verdict: Verdict = (() => {
    const tone = verdictTone(scorecard, progress, {
      paid: (input.expenses ?? []).reduce((sum, e) => sum + (e.recurring ? e.amount : 0), 0),
      due: input.upcoming.reduce(
        (sum, u) => sum + (u.dueAt.startsWith(input.month) ? u.amount : 0),
        0,
      ),
    });
    return { tone, label: VERDICT_LABELS[tone] };
  })();

  // ── Coverage ─────────────────────────────────────────────────────────
  const historyMonths = trend.filter((p) => p.hasActivity).length;
  const limitations: string[] = [];
  if (progress < 1) {
    limitations.push(`${label} is ${Math.round(progress * 100)}% through, so totals are partial.`);
  }
  if (historyMonths < 3) {
    limitations.push(
      `Only ${historyMonths} of ${input.months.length} months have activity, so comparisons are limited.`,
    );
  }
  if (budgetAmount == null) limitations.push('No monthly budget is set.');
  if (scorecard.savingsRatePct == null) limitations.push('No income is recorded this month.');
  if (goalOutlook.length === 0) limitations.push('No goals are set.');

  const dataCoverage: DataCoverage = {
    historyMonths,
    windowMonths: input.months.length,
    hasBudget: budgetAmount != null,
    hasRecurringIncome: recurringIncomeMonthly > 0,
    hasRecurringExpenses: recurringExpenseMonthly > 0,
    hasGoals: goalOutlook.length > 0,
    notesAnalysed,
    limitations,
  };

  // ── Facts the model may cite in "going well" and quote in prose ───────
  const facts: InsightFact[] = [
    { id: 'income', text: `Income in ${label} is ${dirhams(income)}.` },
    { id: 'expenses', text: `Spending in ${label} is ${dirhams(expenses)}.` },
    { id: 'net', text: `${label} kept ${dirhams(net)} (income minus spending).` },
  ];
  if (scorecard.savingsRatePct != null) {
    facts.push({
      id: 'savings_rate',
      text: `${label} kept ${scorecard.savingsRatePct}% of income.`,
    });
  }
  if (budgetAmount != null && scorecard.budgetPct != null) {
    facts.push({
      id: 'budget',
      text: `The ${label} budget is ${dirhams(budgetAmount)}; spending is ${scorecard.budgetPct}% of it${
        progress < 1 ? ` with ${Math.round(progress * 100)}% of the month gone` : ''
      }${allocated > 0 ? `, and ${dirhams(allocated)} of it was already moved to goals` : ''}.`,
    });
  }
  if (previous && scorecard.expenseChangePct != null) {
    facts.push({
      id: 'expense_change',
      text: `Spending is ${Math.abs(scorecard.expenseChangePct)}% ${
        scorecard.expenseChangePct >= 0 ? 'higher' : 'lower'
      } than ${monthLabel(previous.month)}.`,
    });
  }
  if (previous && scorecard.incomeChangePct != null) {
    facts.push({
      id: 'income_change',
      text: `Income is ${Math.abs(scorecard.incomeChangePct)}% ${
        scorecard.incomeChangePct >= 0 ? 'higher' : 'lower'
      } than ${monthLabel(previous.month)}.`,
    });
  }
  const topCategories = categoryChanges.slice(0, TOP_CATEGORIES);
  if (topCategories.length > 0) {
    facts.push({
      id: 'categories',
      text: `Largest categories: ${topCategories
        .map(
          (c) =>
            `${c.label} ${dirhams(c.amount)} (${c.sharePct}%${
              c.changePct != null ? `, ${c.changePct >= 0 ? '+' : ''}${c.changePct}% vs usual` : ''
            })`,
        )
        .join('; ')}.`,
    });
  }
  if (bills.length > 0) {
    facts.push({
      id: 'recurring',
      text: `Recurring bills total ${dirhams(recurringExpenseMonthly)} a month${
        recurringIncomeMonthly > 0 ? ` against ${dirhams(recurringIncomeMonthly)} of recurring income` : ''
      }.`,
    });
  }
  if (goalOutlook.length > 0) {
    facts.push({
      id: 'goals',
      text: `Goals: ${goalOutlook
        .map(
          (g) =>
            `${g.name} ${dirhams(g.savedAmount)} of ${dirhams(g.targetAmount)} (${g.progressPct}%${
              g.targetDate ? `, by ${shortDate(g.targetDate)}` : ''
            })`,
        )
        .join('; ')}.`,
    });
  }
  if (focalExpenses.length > 0) {
    const tagged = focalExpenses.filter((e) => e.note && e.note.trim()).length;
    facts.push({
      id: 'notes',
      text: `${tagged} of ${focalExpenses.length} expenses in ${label} have a note.`,
    });
  }

  return {
    version: INSIGHTS_REPORT_VERSION,
    currencyCode: INSIGHTS_CURRENCY_CODE,
    month: input.month,
    monthLabel: label,
    monthProgress: progress,
    verdict,
    scorecard,
    trend,
    categoryChanges: topCategories,
    commitments,
    goalOutlook,
    dataCoverage,
    facts,
    opportunities,
    comingUp,
    nextMove,
    expenseRefs,
    expenseLines,
  };
};

function mostCommon(values: string[]): string | null {
  const counts = new Map<string, number>();
  for (const v of values) counts.set(v, (counts.get(v) ?? 0) + 1);
  let best: string | null = null;
  let bestCount = 0;
  for (const [v, c] of counts) {
    if (c > bestCount) {
      best = v;
      bestCount = c;
    }
  }
  return best;
}

/** The prompt payload: facts, candidates and scrubbed expense lines. */
export const toAnalysisPacket = (snapshot: FinancialSnapshot): AnalysisPacket => ({
  currencyCode: snapshot.currencyCode,
  monthLabel: snapshot.monthLabel,
  monthStatus:
    snapshot.monthProgress < 1
      ? `in progress, ${Math.round(snapshot.monthProgress * 100)}% of the month has passed`
      : 'finished',
  verdict: snapshot.verdict.tone,
  historyMonths: snapshot.dataCoverage.historyMonths,
  limitations: snapshot.dataCoverage.limitations,
  facts: snapshot.facts,
  candidates: snapshot.opportunities.map((o) => ({
    id: o.id,
    kind: o.kind,
    monthlySaving: o.monthlySaving,
    reason: o.reason,
  })),
  nextMove: snapshot.nextMove?.reason ?? null,
  expenses: snapshot.expenseLines,
});

export const snapshotFingerprint = (snapshot: FinancialSnapshot): string => {
  const payload = {
    version: snapshot.version,
    month: snapshot.month,
    progress: Math.round(snapshot.monthProgress * 30),
    scorecard: snapshot.scorecard,
    trend: snapshot.trend,
    facts: snapshot.facts,
    opportunities: snapshot.opportunities.map((o) => [o.id, o.monthlySaving, o.reason]),
    nextMove: snapshot.nextMove,
    comingUp: snapshot.comingUp,
    expenses: snapshot.expenseLines,
  };
  return createHash('sha256').update(JSON.stringify(payload)).digest('hex').slice(0, 16);
};

const resolveCandidate = (o: OpportunityCandidate, title?: string, detail?: string) => ({
  id: o.id,
  kind: o.kind,
  target: o.target,
  categoryId: o.categoryId,
  transactionIds: o.transactionIds,
  monthlySaving: o.monthlySaving,
  title: title?.trim() || o.title,
  detail: detail?.trim() || o.reason,
  chips: o.chips,
});

const fallbackHeadline = (snapshot: FinancialSnapshot): string => {
  const { income, expenses, net } = snapshot.scorecard;
  const label = snapshot.monthLabel.split(' ')[0];
  if (income > 0 && net >= 0) return `You kept ${dirhams(net)} of the ${dirhams(income)} that came in.`;
  if (income > 0) return `You spent ${dirhams(-net)} more than came in.`;
  return `You spent ${dirhams(expenses)} in ${label}.`;
};

const fallbackDetail = (snapshot: FinancialSnapshot): string => {
  const { budgetPct, budgetAmount } = snapshot.scorecard;
  const parts: string[] = [];
  if (budgetPct != null && budgetAmount != null) {
    parts.push(`Spending is ${budgetPct}% of your ${dirhams(budgetAmount)} budget.`);
  }
  const top = snapshot.categoryChanges[0];
  if (top) parts.push(`${top.label} is your biggest category at ${dirhams(top.amount)}.`);
  return parts.join(' ') || `Spending is ${dirhams(snapshot.scorecard.expenses)} so far.`;
};

const fallbackGoingWell = (snapshot: FinancialSnapshot): { factId: string; text: string } | null => {
  const { scorecard } = snapshot;
  if (scorecard.expenseChangePct != null && scorecard.expenseChangePct <= -10) {
    return {
      factId: 'expense_change',
      text: `Spending is ${Math.abs(scorecard.expenseChangePct)}% lower than last month.`,
    };
  }
  if (scorecard.savingsRatePct != null && scorecard.savingsRatePct >= 20) {
    return { factId: 'savings_rate', text: `You kept ${scorecard.savingsRatePct}% of your income.` };
  }
  if (scorecard.budgetPct != null && scorecard.budgetPct <= Math.round(snapshot.monthProgress * 100)) {
    return { factId: 'budget', text: `Spending is within budget at ${scorecard.budgetPct}%.` };
  }
  const goal = snapshot.goalOutlook.find((g) => g.progressPct >= 50 && g.progressPct < 100);
  if (goal) {
    return { factId: 'goals', text: `${goal.name} is ${goal.progressPct}% funded.` };
  }
  return null;
};

export const fallbackNarrative = (snapshot: FinancialSnapshot): ResolvedNarrative => {
  const ranked = [...snapshot.opportunities].sort(
    (a, b) =>
      Number(b.discretionary) - Number(a.discretionary) || b.monthlySaving - a.monthlySaving,
  );
  const move = snapshot.nextMove;
  return {
    headline: fallbackHeadline(snapshot),
    detail: fallbackDetail(snapshot),
    opportunities: ranked.slice(0, MAX_OPPORTUNITIES).map((o) => resolveCandidate(o)),
    nextMove: move
      ? {
          title: move.amount >= move.remaining ? `Finish ${move.goalName}` : `Add to ${move.goalName}`,
          detail: move.reason,
        }
      : null,
    goingWell: fallbackGoingWell(snapshot),
  };
};

/** Numbers written in a text, as plain values: "$1,234.50" → 1234.5, "45%" → 45. */
const numbersIn = (text: string): number[] =>
  [...text.matchAll(/\d[\d,]*(?:\.\d+)?/g)].map((m) => Number(m[0].replaceAll(',', '')));

/**
 * Every number the model writes must come from the packet (or be a small
 * count like "3 times"); otherwise it made a figure up.
 */
const groundedNumbers = (texts: string[], allowed: Set<number>): boolean =>
  texts.every((t) =>
    numbersIn(t).every(
      (n) =>
        n <= 12 ||
        (Number.isInteger(n) && n >= 1900 && n <= 2100) ||
        allowed.has(n) ||
        allowed.has(Math.round(n)) ||
        [...allowed].some((a) => Math.round(a) === n),
    ),
  );

const MIN_GROUP = 2;

/**
 * Keep model prose only when every cited id exists and every number it writes
 * is in the packet. Anything else drops the whole narrative, so invented
 * evidence cannot ship beside real figures.
 */
export const resolveNarrative = (
  ai: AiNarrative,
  snapshot: FinancialSnapshot,
): ResolvedNarrative | null => {
  if (!ai.headline.trim() || !ai.detail.trim()) return null;
  const candidates = new Map(snapshot.opportunities.map((o) => [o.id, o]));
  const refs = new Map(snapshot.expenseRefs.map((e) => [e.ref, e]));
  const facts = new Map(snapshot.facts.map((f) => [f.id, f]));

  const opportunities: ResolvedOpportunity[] = [];
  const seen = new Set<string>();
  let groupCount = 0;
  for (const item of ai.opportunities) {
    if (item.candidateId === 'group') {
      const picked = [...new Set(item.expenseRefs ?? [])].map((r) => refs.get(r));
      if (picked.length < MIN_GROUP || picked.some((e) => !e || e.recurring)) return null;
      const rows = picked as PacketExpense[];
      const total = round2(rows.reduce((s, r) => s + r.amount, 0));
      groupCount += 1;
      opportunities.push({
        id: `group_${groupCount}`,
        kind: 'group',
        target: 'transactions',
        categoryId: null,
        transactionIds: rows.map((r) => r.id),
        monthlySaving: Math.round(total / 2),
        title: item.title.trim(),
        detail: item.detail.trim(),
        chips: [
          { label: `${rows.length} expenses`, amount: null },
          { label: 'Total', amount: total },
        ],
      });
      continue;
    }
    const candidate = candidates.get(item.candidateId);
    if (!candidate || seen.has(item.candidateId)) return null;
    seen.add(item.candidateId);
    opportunities.push(resolveCandidate(candidate, item.title, item.detail));
  }

  let goingWell: ResolvedNarrative['goingWell'] = null;
  const well = ai.goingWell[0];
  if (well) {
    if (!facts.has(well.factId) || !well.text.trim()) return null;
    goingWell = { factId: well.factId, text: well.text.trim() };
  }

  let nextMove: ResolvedNarrative['nextMove'] = null;
  const move = ai.nextMove[0];
  if (snapshot.nextMove) {
    nextMove = move?.title.trim() && move.detail.trim()
      ? { title: move.title.trim(), detail: move.detail.trim() }
      : fallbackNarrative(snapshot).nextMove;
  }

  const allowed = new Set<number>(
    numbersIn(JSON.stringify(toAnalysisPacket(snapshot))).concat(
      opportunities.flatMap((o) => [o.monthlySaving, ...o.chips.map((c) => c.amount ?? 0)]),
    ),
  );
  const prose = [
    ai.headline,
    ai.detail,
    ...opportunities.flatMap((o) => [o.title, o.detail]),
    ...(goingWell ? [goingWell.text] : []),
    ...(nextMove ? [nextMove.title, nextMove.detail] : []),
  ];
  if (!groundedNumbers(prose, allowed)) return null;

  return {
    headline: ai.headline.trim(),
    detail: ai.detail.trim(),
    opportunities: opportunities.slice(0, MAX_OPPORTUNITIES),
    nextMove,
    goingWell,
  };
};

export const assembleReport = (
  snapshot: FinancialSnapshot,
  narrative: ResolvedNarrative,
  aiStatus: InsightsReport['aiStatus'],
  generatedAt: string,
): InsightsReport => ({
  version: snapshot.version,
  currencyCode: snapshot.currencyCode,
  month: snapshot.month,
  generatedAt,
  aiStatus,
  verdict: {
    tone: snapshot.verdict.tone,
    label: snapshot.verdict.label,
    headline: narrative.headline,
    detail: narrative.detail,
  },
  opportunities: narrative.opportunities,
  comingUp: snapshot.comingUp,
  nextMove:
    snapshot.nextMove && narrative.nextMove
      ? {
          goalId: snapshot.nextMove.goalId,
          goalName: snapshot.nextMove.goalName,
          amount: snapshot.nextMove.amount,
          remaining: snapshot.nextMove.remaining,
          title: narrative.nextMove.title,
          detail: narrative.nextMove.detail,
        }
      : null,
  goingWell: narrative.goingWell ? { text: narrative.goingWell.text } : null,
  scorecard: snapshot.scorecard,
  trend: snapshot.trend,
  categoryChanges: snapshot.categoryChanges,
  dataCoverage: snapshot.dataCoverage,
});
