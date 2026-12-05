import { and, eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { savedLongTrips } from "@/lib/db/schema";
import { listSavedLongTrips } from "@/lib/queries/long-trips";
import { longTripCard } from "@/lib/mobile/shape";
import { fail, ok, readJson, withUser } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request) {
  return withUser(req, async (user) => {
    const rows = await listSavedLongTrips(user.id);
    return ok({ items: rows.map((t) => longTripCard(t, true)) });
  });
}

/** Body { longTripId }. Saves or un-saves; answers the new state. */
export async function POST(req: Request) {
  return withUser(req, async (user) => {
    const body = await readJson<{ longTripId?: unknown }>(req);
    const longTripId = typeof body?.longTripId === "string" ? body.longTripId : "";
    if (!longTripId) return fail("Missing trip.");
    const where = and(eq(savedLongTrips.userId, user.id), eq(savedLongTrips.longTripId, longTripId));
    const [existing] = await db.select().from(savedLongTrips).where(where).limit(1);
    if (existing) await db.delete(savedLongTrips).where(where);
    else await db.insert(savedLongTrips).values({ userId: user.id, longTripId });
    return ok({ saved: !existing });
  });
}
