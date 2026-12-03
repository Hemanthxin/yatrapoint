"use client";

import { showToast } from "@/lib/toast";

// Share text through the phone's own share sheet; where there isn't one, copy
// the text and open WhatsApp with it filled in. Links belong inside `text` —
// passing the same link again as `url` made apps paste it twice.
export async function shareText(title: string, text: string): Promise<void> {
  const data: ShareData = { title, text };
  if (typeof navigator.share === "function" && (navigator.canShare?.(data) ?? true)) {
    try {
      await navigator.share(data);
    } catch {
      // sheet dismissed
    }
    return;
  }
  navigator.clipboard
    ?.writeText(text)
    .then(() => showToast("Copied — paste it anywhere", "🔗"))
    .catch(() => {});
  window.open(`https://wa.me/?text=${encodeURIComponent(text)}`, "_blank", "noopener,noreferrer");
}

// A driving route through `stops`, starting at `origin` when it is known.
export function routeUrl(
  stops: { lat: number; lng: number }[],
  origin?: { lat: number; lng: number } | null
): string | null {
  const pts = stops.map((s) => `${s.lat},${s.lng}`);
  if (pts.length === 0) return null;
  const params = new URLSearchParams({ api: "1", travelmode: "driving", destination: pts[pts.length - 1] });
  if (origin) params.set("origin", `${origin.lat},${origin.lng}`);
  if (pts.length > 1) params.set("waypoints", pts.slice(0, -1).join("|"));
  return `https://www.google.com/maps/dir/?${params.toString()}`;
}
