import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { communities } from "@/lib/db/schema";
import { serveMedia } from "@/lib/mobile/media";

export const runtime = "nodejs";

// A community's cover photo.
export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [c] = await db.select({ cover: communities.coverImage }).from(communities).where(eq(communities.id, id)).limit(1);
  return serveMedia(req, c?.cover);
}
