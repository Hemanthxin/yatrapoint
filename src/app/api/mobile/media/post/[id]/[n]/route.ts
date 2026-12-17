import { and, eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { communityPosts } from "@/lib/db/schema";
import { getPostsMedia } from "@/lib/queries/community";
import { serveMedia } from "@/lib/mobile/media";

export const runtime = "nodejs";

// One photo or video of a published community post, by position. The list is
// the post's extra media rows, or its single photo when it has none: the same
// rule the feed uses, so position 0 is always the first thing shown.
export async function GET(req: Request, { params }: { params: Promise<{ id: string; n: string }> }) {
  const { id, n } = await params;
  const index = Number.parseInt(n, 10);
  if (!Number.isInteger(index) || index < 0) return new Response("Not found", { status: 404 });

  const [post] = await db
    .select({ photoUrl: communityPosts.photoUrl })
    .from(communityPosts)
    .where(and(eq(communityPosts.id, id), eq(communityPosts.status, "published")))
    .limit(1);
  if (!post) return new Response("Not found", { status: 404 });

  const extra = (await getPostsMedia([id]))[id] ?? [];
  const list = extra.length ? extra.map((m) => m.url) : post.photoUrl ? [post.photoUrl] : [];
  return serveMedia(req, list[index]);
}
