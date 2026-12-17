import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";
import { serveMedia } from "@/lib/mobile/media";

export const runtime = "nodejs";

// A traveller's profile photo.
export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [u] = await db.select({ image: users.image }).from(users).where(eq(users.id, id)).limit(1);
  return serveMedia(req, u?.image);
}
