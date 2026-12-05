import { createHmac, timingSafeEqual } from "crypto";
import { eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";

// Sign-in for the native (Flutter) app. The website keeps its cookie session;
// the app sends `Authorization: Bearer <token>` instead. The token is a
// compact HS256 JWT signed with AUTH_SECRET, so no extra table is needed.
// Deleting the account makes every token for it useless, because each request
// looks the user up again.

const TOKEN_DAYS = 90;

function secret(): string {
  const s = process.env.AUTH_SECRET;
  if (!s) throw new Error("AUTH_SECRET is not set");
  return s;
}

const b64 = (b: Buffer | string) => Buffer.from(b).toString("base64url");

function sign(data: string): string {
  return createHmac("sha256", secret()).update(data).digest("base64url");
}

export function issueMobileToken(userId: string): string {
  const header = b64(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const now = Math.floor(Date.now() / 1000);
  const payload = b64(JSON.stringify({ sub: userId, aud: "saafera-mobile", iat: now, exp: now + TOKEN_DAYS * 86400 }));
  return `${header}.${payload}.${sign(`${header}.${payload}`)}`;
}

export function verifyMobileToken(token: string): string | null {
  const parts = token.split(".");
  if (parts.length !== 3) return null;
  const [h, p, s] = parts;
  const expected = Buffer.from(sign(`${h}.${p}`));
  const got = Buffer.from(s);
  if (expected.length !== got.length || !timingSafeEqual(expected, got)) return null;
  try {
    const claims = JSON.parse(Buffer.from(p, "base64url").toString("utf8")) as { sub?: unknown; aud?: unknown; exp?: unknown };
    if (claims.aud !== "saafera-mobile" || typeof claims.sub !== "string") return null;
    if (typeof claims.exp !== "number" || claims.exp * 1000 < Date.now()) return null;
    return claims.sub;
  } catch {
    return null;
  }
}

export interface MobileUser {
  id: string;
  name: string | null;
  phone: string | null;
  email: string | null;
  image: string | null;
}

export async function mobileUserFromRequest(req: Request): Promise<MobileUser | null> {
  const h = req.headers.get("authorization") ?? "";
  if (!h.startsWith("Bearer ")) return null;
  const id = verifyMobileToken(h.slice(7).trim());
  if (!id) return null;
  const [u] = await db
    .select({ id: users.id, name: users.name, phone: users.phone, email: users.email, image: users.image })
    .from(users)
    .where(eq(users.id, id))
    .limit(1);
  return u ?? null;
}
