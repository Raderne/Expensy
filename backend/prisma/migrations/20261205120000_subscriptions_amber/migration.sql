-- Design refresh: Subscriptions moves from violet (too close to Shop's #7C3AED
-- in charts) to amber. Only touches the system-seeded row.
UPDATE "Category"
SET "color" = '#FBBF24', "bgTint" = '#FEF3C7', "updatedAt" = NOW()
WHERE "key" = 'subscriptions' AND "isSystem" = true;
