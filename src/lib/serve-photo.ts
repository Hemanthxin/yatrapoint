import sharp from "sharp";
import { PHOTO_WIDTHS } from "@/lib/photo-src";

/** Answers with a stored `data:` photo, resized to `?w=` and kept by the CDN. */
export async function servePhoto(req: Request, src: string | null | undefined): Promise<Response> {
  const notFound = () => new Response("Not found", { status: 404, headers: { "Cache-Control": "public, max-age=60" } });
  if (!src) return notFound();
  if (/^https?:\/\//i.test(src)) return Response.redirect(src, 302);
  const m = /^data:(image\/[a-z0-9.+-]+)(?:;[^;,=]+=[^;,]*)*;base64,/i.exec(src);
  if (!m) return notFound();

  const params = new URL(req.url).searchParams;
  const asked = Number(params.get("w"));
  const width = PHOTO_WIDTHS.find((w) => w === asked) ?? PHOTO_WIDTHS[PHOTO_WIDTHS.length - 1];
  const original = Buffer.from(src.slice(m[0].length), "base64");

  let body: Uint8Array = original;
  let type = m[1];
  try {
    body = await sharp(original).rotate().resize({ width, withoutEnlargement: true }).webp({ quality: 74 }).toBuffer();
    type = "image/webp";
  } catch {
    // An image sharp cannot read is sent as stored, unless it could run script.
    if (/svg/i.test(type)) return notFound();
  }
  return new Response(new Uint8Array(body), {
    headers: {
      "Content-Type": type,
      "Content-Length": String(body.length),
      "X-Content-Type-Options": "nosniff",
      // With `v` the link changes when the photo does, so it can be kept for good.
      "Cache-Control": params.has("v")
        ? "public, max-age=31536000, s-maxage=31536000, immutable"
        : "public, max-age=3600, s-maxage=86400",
    },
  });
}
