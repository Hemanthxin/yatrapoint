import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { placeImages } from "@/lib/db/schema";
import { serveMedia } from "@/lib/mobile/media";

export const runtime = "nodejs";

// One photo from a place's gallery.
export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [g] = await db.select({ url: placeImages.url }).from(placeImages).where(eq(placeImages.id, id)).limit(1);
  return serveMedia(req, g?.url);
}
