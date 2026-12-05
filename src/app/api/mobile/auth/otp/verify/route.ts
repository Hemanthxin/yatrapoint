import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";
import { toE164, verifyOtpSchema } from "@/lib/validators";
import { verifyOtp } from "@/lib/otp/service";
import { issueMobileToken } from "@/lib/mobile/token";
import { fail, ok, readJson } from "@/lib/mobile/http";

export const runtime = "nodejs";

const REASONS: Record<string, string> = {
  no_code: "Ask for a code first.",
  expired: "That code has expired. Ask for a new one.",
  too_many_attempts: "Too many tries. Ask for a new code.",
  mismatch: "That code is not right.",
};

export async function POST(req: Request) {
  const parsed = verifyOtpSchema.safeParse(await readJson(req));
  if (!parsed.success) return fail(parsed.error.issues[0]?.message ?? "Enter the 6-digit code.");
  const { phone, code } = parsed.data;

  const result = await verifyOtp(phone, code);
  if (!result.ok) return fail(REASONS[result.reason] ?? "Could not check the code.", 401);

  const e164 = toE164(phone);
  const now = new Date();
  const cols = { id: users.id, name: users.name, phone: users.phone, email: users.email, image: users.image };
  let [user] = await db.select(cols).from(users).where(eq(users.phone, e164)).limit(1);
  if (user) {
    await db.update(users).set({ phoneVerified: now, updatedAt: now }).where(eq(users.id, user.id));
  } else {
    [user] = await db.insert(users).values({ phone: e164, phoneVerified: now }).returning(cols);
  }
  return ok({ token: issueMobileToken(user.id), user });
}
