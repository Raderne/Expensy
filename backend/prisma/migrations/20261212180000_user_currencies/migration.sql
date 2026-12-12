-- Currencies the user added to the ones every account has (dirham and dollar).
ALTER TABLE "User" ADD COLUMN "extraCurrencies" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];
