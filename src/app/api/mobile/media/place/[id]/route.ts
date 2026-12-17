import { eq, or } from "drizzle-orm";
import { db } from "@/lib/db";
import { places } from "@/lib/db/schema";
import { serveMedia } from "@/lib/mobile/media";

export const runtime = "nodejs";

// A place's main photo, by id or by slug.
export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [p] = await db
    .select({ image: places.imageUrl })
    .from(places)
    .where(or(eq(places.id, id), eq(places.slug, id)))
    .limit(1);
  return serveMedia(req, p?.image);
}
