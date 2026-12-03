import { NextResponse } from "next/server";
import { eq, sql } from "drizzle-orm";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { placeReviews } from "@/lib/db/schema";
import { ensureReviewsTable } from "@/lib/db/ensure-reviews";
import { MAX_REVIEW_IMAGES, REVIEW_IMAGE_RE } from "@/lib/review-images";

export const runtime = "nodejs";

// One photo of one review. Photos are stored as data URLs in Postgres, so they
// are served one at a time here instead of being inlined into the place page,
// where a few dozen reviews would add many megabytes.
export async function GET(_req: Request, { params }: { params: Promise<{ id: string; n: string }> }) {
  const session = await auth();
  if (!session?.user) return new NextResponse(null, { status: 401 });

  const { id, n } = await params;
  const index = Number(n);
  if (!Number.isInteger(index) || index < 0 || index >= MAX_REVIEW_IMAGES) {
    return new NextResponse(null, { status: 404 });
  }

  await ensureReviewsTable();
  const [row] = await db
    .select({ src: sql<string | null>`${placeReviews.images} ->> ${index}::int` })
    .from(placeReviews)
    .where(eq(placeReviews.id, id))
    .limit(1);
  const m = row?.src?.match(REVIEW_IMAGE_RE);
  if (!m) return new NextResponse(null, { status: 404 });

  return new NextResponse(new Uint8Array(Buffer.from(m[2], "base64")), {
    headers: {
      "Content-Type": m[1],
      "X-Content-Type-Options": "nosniff",
      // The URL carries the review's edit time, so a changed photo has a new URL.
      "Cache-Control": "private, max-age=31536000, immutable",
    },
  });
}
