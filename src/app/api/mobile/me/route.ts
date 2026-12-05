import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";
import { fail, ok, readJson, withUser } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request) {
  return withUser(req, async (user) => ok({ user }));
}

/** Update the display name. */
export async function PATCH(req: Request) {
  return withUser(req, async (user) => {
    const body = await readJson<{ name?: unknown }>(req);
    const name = typeof body?.name === "string" ? body.name.trim() : "";
    if (name.length < 2 || name.length > 120) return fail("Enter a name between 2 and 120 letters.");
    await db.update(users).set({ name, updatedAt: new Date() }).where(eq(users.id, user.id));
    return ok({ user: { ...user, name } });
  });
}

/** Permanently delete the account. Every user-owned table cascades from users. */
export async function DELETE(req: Request) {
  return withUser(req, async (user) => {
    await db.delete(users).where(eq(users.id, user.id));
    return ok({ deleted: true });
  });
}
