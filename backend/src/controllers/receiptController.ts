import type { Request, Response } from 'express';
import { AppError } from '../lib/errors.js';
import { receiptService } from '../services/receiptService.js';

export const receiptController = {
  async scan(req: Request, res: Response): Promise<void> {
    if (!req.userId) {
      throw new AppError({
        status: 401,
        code: 'MISSING_TOKEN',
        message: 'Authenticated user required',
      });
    }
    // Left unparsed ({}) when the content type isn't one the route accepts.
    if (!Buffer.isBuffer(req.body) || req.body.length === 0) {
      throw new AppError({
        status: 415,
        code: 'UNSUPPORTED_IMAGE',
        message: 'Send the receipt as a JPEG, PNG or WebP image',
      });
    }
    const receipt = await receiptService.scan(req.userId, {
      mimeType: req.headers['content-type']!.split(';')[0]!.trim(),
      data: req.body,
    });
    res.json({ receipt });
  },
};
