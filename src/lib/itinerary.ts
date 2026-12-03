// Day-bucketing + cost breakdown for a FIXED, already-decided list of stops —
// used by the Group Trip Planner's itinerary generation. This solves a
// different problem than the solo Budget Planner's `planMultiStop`
// (src/lib/multi-stop.ts): that algorithm decides WHICH places to include
// from a large candidate pool; here the admin has already chosen the exact
// places, so all that's left is ordering them (via fetchTrip's real OSRM
// TSP solve) and splitting the ordered list across the trip's days.

export interface ItineraryStop {
  placeId: string;
  name: string;
  category: string;
  imageUrl: string | null;
  entryFeePerPerson: number;
  idealMinutes: number;
  lat: number;
  lng: number;
  // Real road distance/time from the PREVIOUS stop (or the start, for the
  // first stop of each day), from OSRM via fetchTrip.
  arrivalKmFromPrev: number;
  arrivalMinutesFromPrev: number;
}

export interface ItineraryDay {
  day: number;
  stops: ItineraryStop[];
}

export interface ItineraryCostBreakdown {
  fuelTotal: number;
  entryFeesTotal: number;
  foodTotal: number;
  total: number;
  perPersonCost: number;
}

export interface GeneratedItinerary {
  days: ItineraryDay[];
  totalDistanceKm: number;
  totalDurationMinutes: number;
  geometry: [number, number][] | null;
  cost: ItineraryCostBreakdown;
  generatedAt: string; // ISO
}

// Same meals-per-person-per-day estimate the solo planner reserves
// (src/app/api/multi-stop/plan/route.ts's MEALS_PER_PERSON_PER_DAY).
export const GROUP_FOOD_PER_PERSON_PER_DAY = 350;

const toMinutes = (hhmm: string) => Number(hhmm.slice(0, 2)) * 60 + Number(hhmm.slice(3, 5));

// "14:05" → "2:05 pm"
export function formatTime(hhmm: string): string {
  return formatDayMinute(toMinutes(hhmm));
}

function formatDayMinute(total: number): string {
  const m = ((Math.round(total) % 1440) + 1440) % 1440;
  const h = Math.floor(m / 60);
  return `${h % 12 || 12}:${String(m % 60).padStart(2, "0")} ${h < 12 ? "am" : "pm"}`;
}

// Minutes available per day. Undefined (→ the 8-hour default) unless both ends are set.
export function dayWindowMinutes(start: string | null, end: string | null): number | undefined {
  if (!start || !end) return undefined;
  const mins = toMinutes(end) - toMinutes(start);
  return mins > 0 ? mins : undefined;
}

// When the group reaches each stop of a day that sets off at `start`.
export function arrivalTimes(stops: ItineraryStop[], start: string): string[] {
  let t = toMinutes(start);
  return stops.map((s) => {
    t += s.arrivalMinutesFromPrev;
    const at = formatDayMinute(t);
    t += s.idealMinutes;
    return at;
  });
}

// Greedily fills each day up to `minutesPerDay` (dwell time + travel time),
// spilling extra stops into the next day. Preserves the given order (the
// real routed visit order), so a day never jumps around geographically.
export function bucketStopsByDay(
  stops: ItineraryStop[],
  days: number,
  minutesPerDay = 8 * 60
): ItineraryDay[] {
  const buckets: ItineraryDay[] = Array.from({ length: Math.max(1, days) }, (_, i) => ({ day: i + 1, stops: [] }));
  let dayIdx = 0;
  let minutesUsed = 0;

  for (const stop of stops) {
    const stopMinutes = stop.idealMinutes + stop.arrivalMinutesFromPrev;
    const isFirstOfDay = buckets[dayIdx].stops.length === 0;
    // Always place at least one stop per day even if it alone exceeds the
    // budget (a single far/long stop shouldn't vanish from the plan), but
    // otherwise roll over to the next day once the current one is full.
    if (!isFirstOfDay && minutesUsed + stopMinutes > minutesPerDay && dayIdx < buckets.length - 1) {
      dayIdx += 1;
      minutesUsed = 0;
    }
    buckets[dayIdx].stops.push(stop);
    minutesUsed += stopMinutes;
  }

  return buckets.filter((b) => b.stops.length > 0);
}
