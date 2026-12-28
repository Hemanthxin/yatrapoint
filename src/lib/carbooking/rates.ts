// Car booking with Saafera's travel partner (Shree Kabbalamma Tours & Travels).
// Prices come from the partner's rate card. Admin can change every number from
// Admin › Car bookings; these are the starting values and the fallback.
//
// Pricing rules (the rate card):
//  • Local use: 4 h / 40 km or 8 h / 80 km package, extra hours and extra km on top.
//  • Outstation: per km, at least MIN km a day, plus driver bata per day.
//  • Toll, state permit and parking are extra. Driver bata is extra after 10 PM.
//  • Trips start between 6 AM and 10 PM.
// The traveller only ever sees the total, never the per-km rate.

export const CAR_TYPES = ["hatchback", "sedan", "ertiga", "innova", "crysta"] as const;
export type CarType = (typeof CAR_TYPES)[number];

export interface CarRate {
  carType: CarType;
  label: string;
  models: string;
  seats: number;
  sort: number;
  active: boolean;
  /** 4 h / 40 km package; null when the car has only the 8-hour minimum. */
  local4Price: number | null;
  local8Price: number;
  extraHour: number;
  extraKm: number;
  outPerKm: number;
  bataPerDay: number;
  minKmPerDay: number;
  /** What the same trip costs elsewhere, per km; used only for "you saved". Null hides it. */
  marketPerKm: number | null;
}

export const DEFAULT_RATES: CarRate[] = [
  { carType: "hatchback", label: "Hatchback", models: "Swift, WagonR or similar", seats: 4, sort: 1, active: true,
    local4Price: 1100, local8Price: 1900, extraHour: 150, extraKm: 15, outPerKm: 12, bataPerDay: 400, minKmPerDay: 300, marketPerKm: null },
  { carType: "sedan", label: "Sedan", models: "Dzire, Etios or similar", seats: 4, sort: 2, active: true,
    local4Price: 1100, local8Price: 1900, extraHour: 150, extraKm: 15, outPerKm: 12, bataPerDay: 400, minKmPerDay: 300, marketPerKm: null },
  { carType: "ertiga", label: "Ertiga", models: "Maruti Ertiga", seats: 6, sort: 3, active: true,
    local4Price: null, local8Price: 2700, extraHour: 170, extraKm: 17, outPerKm: 15, bataPerDay: 400, minKmPerDay: 300, marketPerKm: null },
  { carType: "innova", label: "Innova", models: "Toyota Innova", seats: 7, sort: 4, active: true,
    local4Price: null, local8Price: 2800, extraHour: 180, extraKm: 18, outPerKm: 16, bataPerDay: 500, minKmPerDay: 300, marketPerKm: null },
  { carType: "crysta", label: "Innova Crysta", models: "Toyota Innova Crysta", seats: 7, sort: 5, active: true,
    local4Price: null, local8Price: 3100, extraHour: 200, extraKm: 20, outPerKm: 18, bataPerDay: 500, minKmPerDay: 300, marketPerKm: null },
];

/** A one-day trip up to this many km (round trip) is priced as local use; beyond it, outstation. */
export const LOCAL_MAX_KM = 160;
export const EARLIEST_PICKUP = "06:00";
export const LATEST_PICKUP = "22:00";
export const NIGHT_FROM_HOUR = 22;

export const TERMS = [
  "Toll, state permit and parking are extra, paid on actuals.",
  "Driver bata is extra after 10 PM.",
  "Trips start between 6 AM and 10 PM.",
  "Final amount is settled with the driver at the end of the trip, on the actual km and hours.",
];

export interface TripInput {
  /** Total road km for the whole trip, back to the start. */
  km: number;
  days: number;
  /** Hours on the road and at stops, for a one-day trip. */
  hours: number;
  passengers: number;
  /** "HH:MM", 24h. */
  pickupTime?: string | null;
}

export type TripKind = "local4" | "local8" | "outstation";

export interface CarQuote {
  carType: CarType;
  label: string;
  models: string;
  seats: number;
  fits: boolean;
  tripKind: TripKind;
  /** Plain words for what the price covers, with no per-km figure. */
  covers: string;
  total: number;
  saved: number | null;
  breakdown: { label: string; amount: number }[];
}

const r = (n: number) => Math.max(0, Math.round(n));

export function quoteCar(rate: CarRate, t: TripInput): CarQuote {
  const km = Math.max(1, r(t.km));
  const days = Math.max(1, Math.round(t.days));
  const hours = Math.max(1, t.hours);
  const breakdown: { label: string; amount: number }[] = [];
  let tripKind: TripKind;
  let total: number;
  let covers: string;
  let billedKm: number;
  let bataDays = 0;

  if (days === 1 && km <= LOCAL_MAX_KM) {
    const use4 = rate.local4Price != null && km <= 40 && hours <= 4;
    tripKind = use4 ? "local4" : "local8";
    const pkgPrice = use4 ? rate.local4Price! : rate.local8Price;
    const pkgKm = use4 ? 40 : 80;
    const pkgHours = use4 ? 4 : 8;
    const xKm = Math.max(0, km - pkgKm);
    const xHours = Math.max(0, Math.ceil(hours - pkgHours));
    breakdown.push({ label: `${pkgHours} hours / ${pkgKm} km package`, amount: pkgPrice });
    if (xKm) breakdown.push({ label: `${xKm} extra km`, amount: xKm * rate.extraKm });
    if (xHours) breakdown.push({ label: `${xHours} extra ${xHours === 1 ? "hour" : "hours"}`, amount: xHours * rate.extraHour });
    total = pkgPrice + xKm * rate.extraKm + xHours * rate.extraHour;
    covers = `Local use, ${pkgHours} hours / ${pkgKm} km${xKm || xHours ? " plus the extra" : ""}`;
    billedKm = Math.max(km, pkgKm);
  } else {
    tripKind = "outstation";
    billedKm = Math.max(km, days * rate.minKmPerDay);
    bataDays = days;
    breakdown.push({ label: `${billedKm} km${billedKm > km ? ` (minimum ${rate.minKmPerDay} km a day)` : ""}`, amount: billedKm * rate.outPerKm });
    breakdown.push({ label: `Driver bata, ${days} ${days === 1 ? "day" : "days"}`, amount: days * rate.bataPerDay });
    total = billedKm * rate.outPerKm + days * rate.bataPerDay;
    covers = `Outstation, ${days} ${days === 1 ? "day" : "days"}, ${billedKm} km`;
  }

  // A one-day trip that ends after 10 PM pays the night bata.
  if (days === 1 && t.pickupTime && /^\d\d:\d\d$/.test(t.pickupTime)) {
    const start = Number(t.pickupTime.slice(0, 2)) + Number(t.pickupTime.slice(3)) / 60;
    if (start + hours > NIGHT_FROM_HOUR) {
      breakdown.push({ label: "Driver bata after 10 PM", amount: rate.bataPerDay });
      total += rate.bataPerDay;
    }
  }

  const saved = rate.marketPerKm != null && rate.marketPerKm > 0
    ? r(billedKm * rate.marketPerKm + bataDays * rate.bataPerDay - total)
    : null;

  return {
    carType: rate.carType,
    label: rate.label,
    models: rate.models,
    seats: rate.seats,
    fits: t.passengers <= rate.seats,
    tripKind,
    covers,
    total: r(total),
    saved: saved && saved > 0 ? saved : null,
    breakdown,
  };
}

export function quoteAll(rates: CarRate[], t: TripInput): CarQuote[] {
  return rates.filter((x) => x.active).sort((a, b) => a.sort - b.sort).map((x) => quoteCar(x, t));
}
