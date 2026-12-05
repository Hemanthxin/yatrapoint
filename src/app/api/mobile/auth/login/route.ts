import bcrypt from "bcryptjs";
import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";
import { loginSchema, normalisePhone } from "@/lib/validators";
import { issueMobileToken } from "@/lib/mobile/token";
import { fail, ok, readJson } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function POST(req: Request) {
  const parsed = loginSchema.safeParse(await readJson(req));
  if (!parsed.success) return fail(parsed.error.issues[0]?.message ?? "Check your details.");
  const phone = normalisePhone(parsed.data.phone);
  if (!phone) return fail("Enter a valid 10-digit Indian mobile number.");

  const [user] = await db.select().from(users).where(eq(users.phone, phone)).limit(1);
  if (!user?.passwordHash || !(await bcrypt.compare(parsed.data.password, user.passwordHash))) {
    return fail("Mobile number or password is not right.", 401);
  }
  return ok({
    token: issueMobileToken(user.id),
    user: { id: user.id, name: user.name, phone: user.phone, email: user.email, image: user.image },
  });
}
