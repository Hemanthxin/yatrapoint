import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { places } from "@/lib/db/schema";
import { servePhoto } from "@/lib/serve-photo";

export const runtime = "nodejs";

// A place's main photo. See lib/place-photo.ts.
export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [p] = await db.select({ image: places.imageUrl }).from(places).where(eq(places.id, id)).limit(1);
  return servePhoto(req, p?.image);
}
