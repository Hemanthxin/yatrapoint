import { and, eq } from "drizzle-orm";
import { revalidatePath } from "next/cache";
import { db } from "@/lib/db";
import { favorites } from "@/lib/db/schema";
import { listFavoritedDestinations } from "@/lib/queries/destinations";
import { destinationCard } from "@/lib/mobile/shape";
import { fail, ok, readJson, withUser } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request) {
  return withUser(req, async (user) => {
    const rows = await listFavoritedDestinations(user.id);
    return ok({ items: rows.map((d) => destinationCard(req, d)) });
  });
}

/** Body { destinationId }. Adds or removes the place; answers the new state. */
export async function POST(req: Request) {
  return withUser(req, async (user) => {
    const body = await readJson<{ destinationId?: unknown }>(req);
    const destinationId = typeof body?.destinationId === "string" ? body.destinationId : "";
    if (!destinationId) return fail("Missing place.");
    const where = and(eq(favorites.userId, user.id), eq(favorites.destinationId, destinationId));
    const [existing] = await db.select().from(favorites).where(where).limit(1);
    if (existing) await db.delete(favorites).where(where);
    else await db.insert(favorites).values({ userId: user.id, destinationId });
    revalidatePath("/dashboard");
    return ok({ favorite: !existing });
  });
}
