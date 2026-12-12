import type { Request, Response } from 'express';
import { AppError } from '../lib/errors.js';
import {
  createRecurringExpenseBodySchema,
  recurringExpenseIdParamsSchema,
  selectCurrenciesBodySchema,
  updateRecurringExpenseBodySchema,
  upcomingBillsQuerySchema,
} from '../schemas/recurringExpenses.js';
import { exchangeRateService } from '../services/exchangeRateService.js';
import { recurringExpenseService } from '../services/recurringExpenseService.js';

const requireUserId = (req: Request): string => {
  if (!req.userId) {
    throw new AppError({ status: 401, code: 'MISSING_TOKEN', message: 'Authenticated user required' });
  }
  return req.userId;
};

export const recurringExpenseController = {
  async list(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    const recurring = await recurringExpenseService.list(userId);
    res.setHeader('X-Total-Count', recurring.length);
    res.json({ recurring });
  },

  async create(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    const body = createRecurringExpenseBodySchema.parse(req.body);
    const recurring = await recurringExpenseService.create(userId, body);
    res.status(201).json({ recurring });
  },

  async update(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    const { id } = recurringExpenseIdParamsSchema.parse(req.params);
    const body = updateRecurringExpenseBodySchema.parse(req.body);
    const recurring = await recurringExpenseService.update(userId, id, body);
    res.json({ recurring });
  },

  async remove(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    const { id } = recurringExpenseIdParamsSchema.parse(req.params);
    await recurringExpenseService.delete(userId, id);
    res.status(204).send();
  },

  // The user's currencies, and what one unit of each is likely to cost them.
  async exchangeRates(req: Request, res: Response): Promise<void> {
    res.json(await exchangeRateService.list(requireUserId(req)));
  },

  async selectCurrencies(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    const { currencies } = selectCurrenciesBodySchema.parse(req.body);
    res.json(await exchangeRateService.select(userId, currencies));
  },

  async upcoming(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    const { limit } = upcomingBillsQuerySchema.parse(req.query);
    const upcoming = await recurringExpenseService.listUpcoming(userId, limit);
    res.setHeader('X-Total-Count', upcoming.length);
    res.json({ upcoming });
  },
};
