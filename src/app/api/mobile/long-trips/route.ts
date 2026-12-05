import { listLongTripStates, listLongTripsByState, listSavedLongTripIds } from "@/lib/queries/long-trips";
import { mobileUserFromRequest } from "@/lib/mobile/token";
import { longTripCard } from "@/lib/mobile/shape";
import { ok, strParam } from "@/lib/mobile/http";

export const runtime = "nodejs";

/** Without ?state= lists the states; with it, that state's trips. */
export async function GET(req: Request) {
  const url = new URL(req.url);
  const state = strParam(url, "state");
  if (!state) return ok({ states: await listLongTripStates() });
  const user = await mobileUserFromRequest(req);
  const [trips, saved] = await Promise.all([
    listLongTripsByState(state),
    user ? listSavedLongTripIds(user.id) : Promise.resolve(new Set<string>()),
  ]);
  return ok({ state, items: trips.map((t) => longTripCard(t, saved.has(t.id))) });
}
