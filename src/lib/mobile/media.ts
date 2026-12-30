import { createHash } from "crypto";

// The website stores most photos and videos inside the database as `data:` text
// (a 1280 px photo is ~150 KB of text). Its pages stream, so that works there.
// The app's API returns one JSON body, and a serverless response over 4.5 MB is
// refused, so a community feed of 60 posts could never load. The app's API sends
// short links instead, and these helpers serve each file on demand.

export const isDataUrl = (v: unknown): v is string => typeof v === "string" && v.startsWith("data:");

export function siteOrigin(req: Request): string {
  return process.env.AUTH_URL?.replace(/\/$/, "") || new URL(req.url).origin;
}

/** Link to a file served by /api/mobile/media/<path>. */
export const mediaLink = (origin: string, path: string) => `${origin}/api/mobile/media/${path}`;

// A key that holds an image, the key beside it that says whose it is, and where
// the file is served from.
const RULES: { key: string; idKey: string; path: (id: string) => string }[] = [
  { key: "authorImage", idKey: "userId", path: (id) => `user/${id}` },
  { key: "image", idKey: "userId", path: (id) => `user/${id}` },
  { key: "image", idKey: "id", path: (id) => `user/${id}` },
  { key: "actorImage", idKey: "actorId", path: (id) => `user/${id}` },
  { key: "otherUserImage", idKey: "otherUserId", path: (id) => `user/${id}` },
  { key: "photoUrl", idKey: "id", path: (id) => `post/${id}/0` },
  { key: "postPhotoUrl", idKey: "postId", path: (id) => `post/${id}/0` },
  { key: "coverImage", idKey: "id", path: (id) => `community/${id}` },
  { key: "imageUrl", idKey: "id", path: (id) => `place/${id}` },
];

// Anything still inline after the rules is dropped past this size, so one stray
// photo can never push a response over the limit.
const MAX_INLINE = 20_000;

/**
 * Walks a result and swaps inline photos for links. Mutates and returns [value].
 * `media` maps (post id → [{url, kind}]) are linked by position, matching
 * /api/mobile/media/post/<id>/<n>.
 */
export function slimMedia<T>(value: T, origin: string): T {
  const walk = (node: unknown, parentKey?: string): unknown => {
    if (Array.isArray(node)) {
      for (let i = 0; i < node.length; i++) node[i] = walk(node[i], parentKey);
      return node;
    }
    if (node && typeof node === "object") {
      const o = node as Record<string, unknown>;
      for (const r of RULES) {
        const v = o[r.key];
        const id = o[r.idKey];
        if (isDataUrl(v) && typeof id === "string" && id) o[r.key] = mediaLink(origin, r.path(id));
        // Place photos are already links, but the app needs the full address.
        else if (typeof v === "string" && v.startsWith("/api/place-photo/")) o[r.key] = origin + v;
      }
      for (const k of Object.keys(o)) {
        const v = o[k];
        if (k === "media" && v && typeof v === "object" && !Array.isArray(v)) {
          // { [postId]: [{ url, kind }] }
          for (const [postId, items] of Object.entries(v as Record<string, unknown>)) {
            if (!Array.isArray(items)) continue;
            items.forEach((it, i) => {
              if (it && typeof it === "object" && isDataUrl((it as { url?: unknown }).url)) {
                (it as { url: string }).url = mediaLink(origin, `post/${postId}/${i}`);
              }
            });
          }
          continue;
        }
        if (typeof v === "string") {
          if (isDataUrl(v) && v.length > MAX_INLINE) o[k] = null;
        } else if (v && typeof v === "object") {
          o[k] = walk(v, k);
        }
      }
      return o;
    }
    return node;
  };
  return walk(value) as T;
}

const CHUNK = 256 * 1024;

/**
 * Answers with a stored file: a `data:` URL is decoded and streamed (with Range
 * support, so videos can seek and the body is not size-limited); a normal link is
 * redirected to.
 */
export async function serveMedia(req: Request, src: string | null | undefined): Promise<Response> {
  if (!src) return new Response("Not found", { status: 404 });
  if (/^https?:\/\//i.test(src)) return Response.redirect(src, 302);
  if (src.startsWith("/")) return Response.redirect(`${siteOrigin(req)}${src}`, 302);

  const m = /^data:([^;,]+)((?:;[^;,=]+=[^;,]*)*)(;base64)?,([\s\S]*)$/.exec(src);
  if (!m) return new Response("Not found", { status: 404 });
  const mime = m[1] || "application/octet-stream";
  const bytes = m[3] ? Buffer.from(m[4], "base64") : Buffer.from(decodeURIComponent(m[4]), "utf8");
  const total = bytes.length;

  const etag = `"${createHash("sha1").update(bytes).digest("base64url").slice(0, 22)}"`;
  const headers: Record<string, string> = {
    "Content-Type": mime,
    "Accept-Ranges": "bytes",
    "Cache-Control": "public, max-age=86400, stale-while-revalidate=604800",
    ETag: etag,
  };
  if (req.headers.get("if-none-match") === etag) return new Response(null, { status: 304, headers });

  let start = 0;
  let end = total - 1;
  let status = 200;
  const range = /^bytes=(\d*)-(\d*)$/.exec(req.headers.get("range") ?? "");
  if (range && (range[1] || range[2])) {
    if (range[1]) {
      start = Number(range[1]);
      end = range[2] ? Math.min(Number(range[2]), total - 1) : total - 1;
    } else {
      start = Math.max(0, total - Number(range[2]));
    }
    if (start > end || start >= total) {
      return new Response(null, { status: 416, headers: { ...headers, "Content-Range": `bytes */${total}` } });
    }
    status = 206;
    headers["Content-Range"] = `bytes ${start}-${end}/${total}`;
  }
  const length = end - start + 1;
  headers["Content-Length"] = String(length);

  const slice = bytes.subarray(start, end + 1);
  const body = new ReadableStream<Uint8Array>({
    start(controller) {
      for (let o = 0; o < slice.length; o += CHUNK) controller.enqueue(slice.subarray(o, Math.min(o + CHUNK, slice.length)));
      controller.close();
    },
  });
  return new Response(body, { status, headers });
}
