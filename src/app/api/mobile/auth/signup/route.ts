import bcrypt from "bcryptjs";
import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";
import { recordConsents } from "@/lib/consent";
import { normalisePhone, signupSchema } from "@/lib/validators";
import { issueMobileToken } from "@/lib/mobile/token";
import { fail, ok, readJson } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function POST(req: Request) {
  const parsed = signupSchema.safeParse(await readJson(req));
  if (!parsed.success) return fail(parsed.error.issues[0]?.message ?? "Check your details.");
  const phone = normalisePhone(parsed.data.phone);
  if (!phone) return fail("Enter a valid 10-digit Indian mobile number.");

  const [existing] = await db.select({ id: users.id }).from(users).where(eq(users.phone, phone)).limit(1);
  if (existing) return fail("That mobile number is already registered. Please log in.", 409);

  const passwordHash = await bcrypt.hash(parsed.data.password, 10);
  const [created] = await db
    .insert(users)
    .values({ name: parsed.data.name.trim(), phone, passwordHash })
    .returning({ id: users.id, name: users.name, phone: users.phone, email: users.email, image: users.image });
  await recordConsents(created.id, [
    { kind: "privacy", granted: true },
    { kind: "terms", granted: true },
  ]);
  return ok({ token: issueMobileToken(created.id), user: created }, 201);
}
