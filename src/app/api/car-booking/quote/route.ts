import { z } from "zod";
import { auth } from "@/auth";
import { fail, ok, readJson } from "@/lib/cab/api";
import { quoteTrip } from "@/lib/carbooking/core";
import { resolveSource } from "@/lib/carbooking/sources";
import { MAX_DAYS } from "@/lib/carbooking/dates";
import { TERMS } from "@/lib/carbooking/rates";
import { sourceSchema } from "../_shared";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const schema = z.object({
  source: sourceSchema,
  passengers: z.number().int().min(1).max(20).default(2),
  pickupTime: z.string().regex(/^\d\d:\d\d$/).nullish(),
  /** Days the car is kept, when the traveller picks a later drop date than the trip needs. */
  days: z.number().int().min(1).max(MAX_DAYS).nullish(),
});

// The price of every car for one trip. Totals only; never the per-km rate.
export async function POST(req: Request) {
  const session = await auth();
  if (!session?.user?.id) return fail("Please sign in to book a car.", 401);
  const parsed = schema.safeParse(await readJson(req));
  if (!parsed.success) return fail(parsed.error.issues[0]?.message ?? "Check the details.");
  const { source, passengers, pickupTime, days } = parsed.data;

  const facts = await resolveSource(source.kind, source.ref ?? null, session.user.id, source);
  if ("error" in facts) return fail(facts.error, 409);
  const quotes = await quoteTrip({ km: facts.km, days: Math.max(facts.days, days ?? 0), hours: facts.hours, passengers, pickupTime });
  return ok({
    trip: { title: facts.title, summary: facts.summary, days: facts.days, km: Math.round(facts.km), passengers, startDate: facts.startDate ?? null, pickup: facts.pickup ?? null, route: facts.route ?? null },
    cars: quotes,
    terms: TERMS,
  });
}
