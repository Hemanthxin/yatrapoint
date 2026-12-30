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

// Cars that come in more than one fuel let the traveller choose. The rate card is
// the CNG / diesel price; a petrol car costs a little more for every km.
export const FUELS = ["cng", "petrol", "diesel"] as const;
export type Fuel = (typeof FUELS)[number];
export const FUEL_LABEL: Record<Fuel, string> = { cng: "CNG", petrol: "Petrol", diesel: "Diesel" };
/** Rupees added per km for petrol. */
export const PETROL_EXTRA_PER_KM = 1;
const FUEL_CHOICE_CARS: readonly CarType[] = ["hatchback", "sedan", "ertiga"];
export const hasFuelChoice = (carType: CarType) => FUEL_CHOICE_CARS.includes(carType);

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
  /** Average market price, used only for "you saved". Null hides the saving.
   *  Outstation: per km (plus the same bata). Local: the 4 h / 8 h package price. */
  marketPerKm: number | null;
  marketLocal4: number | null;
  marketLocal8: number | null;
}

// Average Bengaluru market prices (Dec 2026), from operators' published rates:
// sedans/hatchbacks ₹12–17/km outstation, Ertiga at the low end of the SUV
// ₹16–22/km band, Innova ~₹18–20, Crysta ~₹20–22; local packages from Savaari's
// Bangalore rates (hatchback ₹1,341 / ₹2,100, sedan ₹1,369 / ₹2,143, Ertiga
// 8 h ₹2,738). Innova and Crysta local packages aren't published, so they are
// the partner's price scaled by the outstation market gap.
const MARKET = {
  hatchback: { marketPerKm: 14, marketLocal4: 1341, marketLocal8: 2100 },
  sedan: { marketPerKm: 14, marketLocal4: 1369, marketLocal8: 2143 },
  ertiga: { marketPerKm: 16, marketLocal4: null, marketLocal8: 2738 },
  innova: { marketPerKm: 19, marketLocal4: null, marketLocal8: 3325 },
  crysta: { marketPerKm: 21, marketLocal4: null, marketLocal8: 3617 },
} as const;
export const DEFAULT_MARKET: Record<CarType, { marketPerKm: number; marketLocal4: number | null; marketLocal8: number }> = MARKET;

export const DEFAULT_RATES: CarRate[] = [
  { carType: "hatchback", label: "Hatchback", models: "Swift, WagonR or similar", seats: 4, sort: 1, active: true,
    local4Price: 1100, local8Price: 1900, extraHour: 150, extraKm: 15, outPerKm: 12, bataPerDay: 400, minKmPerDay: 300, ...MARKET.hatchback },
  { carType: "sedan", label: "Sedan", models: "Dzire, Etios or similar", seats: 4, sort: 2, active: true,
    local4Price: 1100, local8Price: 1900, extraHour: 150, extraKm: 15, outPerKm: 12, bataPerDay: 400, minKmPerDay: 300, ...MARKET.sedan },
  { carType: "ertiga", label: "Ertiga", models: "Maruti Ertiga", seats: 6, sort: 3, active: true,
    local4Price: null, local8Price: 2700, extraHour: 170, extraKm: 17, outPerKm: 15, bataPerDay: 400, minKmPerDay: 300, ...MARKET.ertiga },
  { carType: "innova", label: "Innova", models: "Toyota Innova", seats: 7, sort: 4, active: true,
    local4Price: null, local8Price: 2800, extraHour: 180, extraKm: 18, outPerKm: 16, bataPerDay: 500, minKmPerDay: 300, ...MARKET.innova },
  { carType: "crysta", label: "Innova Crysta", models: "Toyota Innova Crysta", seats: 7, sort: 5, active: true,
    local4Price: null, local8Price: 3100, extraHour: 200, extraKm: 20, outPerKm: 18, bataPerDay: 500, minKmPerDay: 300, ...MARKET.crysta },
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
  /** The price for each fuel, when the car has a choice. The first is the default, priced above. */
  fuels?: { fuel: Fuel; label: string; total: number; saved: number | null; breakdown: { label: string; amount: number }[] }[];
}

const r = (n: number) => Math.max(0, Math.round(n));

export function quoteCar(rate: CarRate, t: TripInput, fuel?: Fuel | null): CarQuote {
  const km = Math.max(1, r(t.km));
  const days = Math.max(1, Math.round(t.days));
  const hours = Math.max(1, t.hours);
  const breakdown: { label: string; amount: number }[] = [];
  let tripKind: TripKind;
  let total: number;
  let covers: string;
  let billedKm: number;
  let bataDays = 0;
  let marketTotal: number | null = null;

  if (days === 1 && km <= LOCAL_MAX_KM) {
    // Price the trip on each package with its extra km and extra hours, and
    // charge the cheaper one: a 27 km outing of 5 hours is the 4-hour package
    // plus an hour, not the 8-hour package.
    const price = (pkg: number, pkgKm: number, pkgHours: number) =>
      pkg + Math.max(0, km - pkgKm) * rate.extraKm + Math.max(0, Math.ceil(hours - pkgHours)) * rate.extraHour;
    const use4 = rate.local4Price != null && price(rate.local4Price, 40, 4) < price(rate.local8Price, 80, 8);
    tripKind = use4 ? "local4" : "local8";
    const pkgPrice = use4 ? rate.local4Price! : rate.local8Price;
    const pkgKm = use4 ? 40 : 80;
    const pkgHours = use4 ? 4 : 8;
    const xKm = Math.max(0, km - pkgKm);
    const xHours = Math.max(0, Math.ceil(hours - pkgHours));
    breakdown.push({ label: `Local package (${pkgHours} hours / ${pkgKm} km)`, amount: pkgPrice });
    if (xKm) breakdown.push({ label: `Extra distance (${xKm} km)`, amount: xKm * rate.extraKm });
    if (xHours) breakdown.push({ label: `Extra time (${xHours} ${xHours === 1 ? "hour" : "hours"})`, amount: xHours * rate.extraHour });
    total = pkgPrice + xKm * rate.extraKm + xHours * rate.extraHour;
    covers = `Local use, ${pkgHours} hours / ${pkgKm} km${xKm || xHours ? " plus the extra" : ""}`;
    billedKm = Math.max(km, pkgKm);
    // Market: the same package and extras at the market's package price.
    const marketPkg = use4 ? rate.marketLocal4 : rate.marketLocal8;
    if (marketPkg) marketTotal = total * (marketPkg / pkgPrice);
  } else {
    tripKind = "outstation";
    billedKm = Math.max(km, days * rate.minKmPerDay);
    bataDays = days;
    breakdown.push({ label: `Distance (${billedKm} km${billedKm > km ? `, minimum ${rate.minKmPerDay} km a day` : ""})`, amount: billedKm * rate.outPerKm });
    breakdown.push({ label: `Driver bata, ${days} ${days === 1 ? "day" : "days"}`, amount: days * rate.bataPerDay });
    total = billedKm * rate.outPerKm + days * rate.bataPerDay;
    covers = `Outstation, ${days} ${days === 1 ? "day" : "days"}, ${billedKm} km`;
    if (rate.marketPerKm) marketTotal = billedKm * rate.marketPerKm + bataDays * rate.bataPerDay;
  }

  // A one-day trip that ends after 10 PM pays the night bata.
  if (days === 1 && t.pickupTime && /^\d\d:\d\d$/.test(t.pickupTime)) {
    const start = Number(t.pickupTime.slice(0, 2)) + Number(t.pickupTime.slice(3)) / 60;
    if (start + hours > NIGHT_FROM_HOUR) {
      breakdown.push({ label: "Driver bata after 10 PM", amount: rate.bataPerDay });
      total += rate.bataPerDay;
      if (marketTotal != null) marketTotal += rate.bataPerDay;
    }
  }

  // Petrol: a little more for each km charged (the real km on a local package).
  if (fuel === "petrol" && hasFuelChoice(rate.carType)) {
    const extra = (tripKind === "outstation" ? billedKm : km) * PETROL_EXTRA_PER_KM;
    breakdown.push({ label: "Petrol car", amount: extra });
    total += extra;
  }

  const saved = marketTotal != null ? r(marketTotal - total) : null;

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
  return rates.filter((x) => x.active).sort((a, b) => a.sort - b.sort).map((x) => {
    const base = quoteCar(x, t);
    if (!hasFuelChoice(x.carType)) return base;
    const fuels = FUELS.map((fuel) => {
      const { total, saved, breakdown } = quoteCar(x, t, fuel);
      return { fuel, label: FUEL_LABEL[fuel], total, saved, breakdown };
    });
    return { ...base, fuels };
  });
}
