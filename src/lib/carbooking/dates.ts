// Apart from rates.ts so the booking form can use these without shipping the rate card to the browser.

/** Longest car booking, in days. */
export const MAX_DAYS = 30;

/** Days a car is kept, counting both the pickup and the drop day. NaN when a date is not real. */
export const daysBetween = (startDate: string, endDate: string) =>
  Math.round((Date.parse(endDate + "T00:00:00Z") - Date.parse(startDate + "T00:00:00Z")) / 86_400_000) + 1;
