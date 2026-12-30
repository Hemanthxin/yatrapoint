import { revalidateTag, unstable_cache } from "next/cache";

// Catalogue lists are the same for every visitor and rarely change, but each
// page view read them from the database again. They are kept for five minutes,
// and dropped at once when an admin changes a place.
const TAG = "places";
const SECONDS = 300;
const DATE_KEYS = new Set(["createdAt", "googleSyncedAt"]);

// The cache stores JSON, so dates come back as text.
function reviveDates<T>(value: T): T {
  if (!Array.isArray(value)) return value;
  for (const row of value) {
    if (!row || typeof row !== "object") continue;
    const o = row as Record<string, unknown>;
    for (const k of DATE_KEYS) if (typeof o[k] === "string") o[k] = new Date(o[k] as string);
  }
  return value;
}

export function cachedCatalog<A extends unknown[], T>(name: string, fn: (...args: A) => Promise<T>) {
  const run = unstable_cache(fn, ["catalog", name], { revalidate: SECONDS, tags: [TAG] });
  return async (...args: A): Promise<T> => reviveDates(await run(...args));
}

export const refreshCatalog = () => revalidateTag(TAG);
