-- Everything the app stores is in dirhams. A bill can now be priced in another
-- currency, and a payment keeps what it was in that currency.
ALTER TABLE "RecurringExpense" ADD COLUMN "currency" TEXT NOT NULL DEFAULT 'MAD';

ALTER TABLE "Transaction"
  ADD COLUMN "originalAmount" DECIMAL(12,2),
  ADD COLUMN "originalCurrency" TEXT,
  ADD COLUMN "exchangeRate" DECIMAL(18,8);

CREATE TABLE "ExchangeRate" (
    "id" TEXT NOT NULL,
    "currency" TEXT NOT NULL,
    "date" DATE NOT NULL,
    "rate" DECIMAL(18,8) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    "createdById" TEXT,
    "updatedById" TEXT,
    "deletedAt" TIMESTAMP(3),

    CONSTRAINT "ExchangeRate_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "ExchangeRate_currency_date_key" ON "ExchangeRate"("currency", "date");
CREATE INDEX "ExchangeRate_deletedAt_idx" ON "ExchangeRate"("deletedAt");

-- Bank Al-Maghrib rates, so there is always one to use before the first daily
-- update has run.
INSERT INTO "ExchangeRate" ("id", "currency", "date", "rate", "updatedAt") VALUES
  ('seed_rate_usd', 'USD', '2026-12-10', 10.153, NOW()),
  ('seed_rate_eur', 'EUR', '2026-12-10', 11.0063, NOW());
