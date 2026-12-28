import { auth } from "@/auth";
import { fail, ok, readJson } from "@/lib/cab/api";
import { cancelCarBookingByUser, toPublic } from "@/lib/carbooking/core";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function POST(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const session = await auth();
  if (!session?.user?.id) return fail("Please sign in.", 401);
  const { id } = await params;
  const body = await readJson<{ action?: string }>(req);
  if (body?.action !== "cancel") return fail("Unknown action.");
  const b = await cancelCarBookingByUser(session.user.id, id);
  if (!b) return fail("This booking can no longer be cancelled.", 409);
  return ok({ booking: toPublic(b) });
}
