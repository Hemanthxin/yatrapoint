import { daysUntil, festivalSlug, festivalsByNextOccurrence } from "@/lib/festivals";
import { ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET() {
  return ok({
    items: festivalsByNextOccurrence().map((f) => ({
      slug: festivalSlug(f.name),
      name: f.name,
      hub: f.hub,
      emoji: f.emoji,
      significance: f.significance,
      dateLabel: f.dateLabel,
      date: f.nextISO,
      daysUntil: daysUntil(f.nextISO),
    })),
  });
}
