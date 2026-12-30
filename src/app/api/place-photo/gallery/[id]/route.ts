import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { placeImages } from "@/lib/db/schema";
import { servePhoto } from "@/lib/serve-photo";

export const runtime = "nodejs";

// One photo from a place's gallery. See lib/place-photo.ts.
export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [g] = await db.select({ url: placeImages.url }).from(placeImages).where(eq(placeImages.id, id)).limit(1);
  return servePhoto(req, g?.url);
}
