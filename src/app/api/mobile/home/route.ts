import { CATEGORIES } from "@/lib/catalog/categories";
import { festivalsByNextOccurrence } from "@/lib/festivals";
import { listApprovedFestivals } from "@/lib/actions/festival-suggestions";
import { listDestinations } from "@/lib/queries/destinations";
import { listNearby } from "@/lib/queries/nearby";
import { listLongTripStates } from "@/lib/queries/long-trips";
import { dayTripCard, destinationCard } from "@/lib/mobile/shape";
import { ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request) {
  const [popular, hidden, dayTrips, longTripStates, extraFestivals] = await Promise.all([
    listDestinations({ limit: 12 }),
    listDestinations({ isHidden: true, limit: 10 }),
    listNearby({ limit: 10 }),
    listLongTripStates(),
    listApprovedFestivals().catch(() => []),
  ]);
  return ok({
    categories: CATEGORIES.map((c) => ({ slug: c.slug, label: c.label, emoji: c.emoji })),
    festivals: festivalsByNextOccurrence(undefined, extraFestivals).slice(0, 8).map((f) => ({ name: f.name, hub: f.hub, emoji: f.emoji, significance: f.significance, dateLabel: f.dateLabel, date: f.nextISO })),
    popular: popular.map((d) => destinationCard(req, d)),
    hidden: hidden.map((d) => destinationCard(req, d)),
    dayTrips: dayTrips.map((n) => dayTripCard(req, n)),
    longTripStates,
  });
}
