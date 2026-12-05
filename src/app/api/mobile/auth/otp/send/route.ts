import { sendOtpSchema } from "@/lib/validators";
import { sendOtp } from "@/lib/otp/service";
import { fail, ok, readJson } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function POST(req: Request) {
  const parsed = sendOtpSchema.safeParse(await readJson(req));
  if (!parsed.success) return fail(parsed.error.issues[0]?.message ?? "Enter a valid mobile number.");
  const result = await sendOtp(parsed.data.phone);
  if (!result.ok) {
    return fail("Please wait before asking for another code.", 429, { retryAfterSeconds: result.retryAfterSeconds });
  }
  return ok({ expiresInSeconds: Math.round((result.expiresAt.getTime() - Date.now()) / 1000) });
}
