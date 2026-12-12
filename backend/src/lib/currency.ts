// Every stored amount is in dirhams unless a column says otherwise.
export const BASE_CURRENCY = 'MAD';

// Currencies a bill can be priced in, besides the dirham.
export const FOREIGN_CURRENCIES = ['USD', 'EUR'] as const;
export type ForeignCurrency = (typeof FOREIGN_CURRENCIES)[number];
