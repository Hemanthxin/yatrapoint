import { NextResponse } from "next/server";
import { mobileUserFromRequest, type MobileUser } from "./token";

const headers = { "Cache-Control": "no-store" };

export function ok(data: unknown, status = 200) {
  return NextResponse.json(data, { status, headers });
}

export function fail(error: string, status = 400, extra: Record<string, unknown> = {}) {
  return NextResponse.json({ error, ...extra }, { status, headers });
}

export async function readJson<T = Record<string, unknown>>(req: Request): Promise<T | null> {
  try {
    return (await req.json()) as T;
  } catch {
    return null;
  }
}

/** Runs `fn` with the signed-in user, or answers 401. */
export async function withUser(req: Request, fn: (user: MobileUser) => Promise<Response>): Promise<Response> {
  const user = await mobileUserFromRequest(req);
  if (!user) return fail("Please sign in again.", 401);
  return fn(user);
}

export function intParam(url: URL, name: string, fallback?: number): number | undefined {
  const v = url.searchParams.get(name);
  if (v == null || v === "") return fallback;
  const n = Number.parseInt(v, 10);
  return Number.isFinite(n) ? n : fallback;
}

export function strParam(url: URL, name: string): string | undefined {
  const v = url.searchParams.get(name)?.trim();
  return v ? v.slice(0, 200) : undefined;
}

/** Turns a site-relative image path into an absolute URL the app can load. */
export function absUrl(req: Request, u: string | null | undefined): string | null {
  if (!u) return null;
  if (/^https?:\/\//i.test(u)) return u;
  if (u.startsWith("data:")) return null;
  const origin = process.env.AUTH_URL?.replace(/\/$/, "") || new URL(req.url).origin;
  return `${origin}${u.startsWith("/") ? "" : "/"}${u}`;
}
