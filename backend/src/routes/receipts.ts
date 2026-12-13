import express, { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { receiptController } from '../controllers/receiptController.js';
import { asyncHandler } from '../lib/asyncHandler.js';
import { requireAuth } from '../middleware/requireAuth.js';

// Each scan is a paid model call.
const scanLimiter = rateLimit({
  windowMs: 24 * 60 * 60 * 1000,
  limit: 50,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  keyGenerator: (req) => req.userId!,
  message: {
    type: 'about:blank',
    title: 'Daily limit of 50 receipts reached',
    status: 429,
    code: 'RATE_LIMITED',
  },
});

export const receiptsRouter = Router();

receiptsRouter.post(
  '/me/receipts/scan',
  requireAuth,
  scanLimiter,
  express.raw({ type: ['image/jpeg', 'image/png', 'image/webp'], limit: '5mb' }),
  asyncHandler(receiptController.scan),
);
