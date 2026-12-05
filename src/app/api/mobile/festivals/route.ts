import { daysUntil, festivalSlug, festivalsByNextOccurrence } from "@/lib/festivals";
import { listApprovedFestivals } from "@/lib/actions/festival-suggestions";
import { ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET() {
  // Built-in festivals plus community suggestions an admin approved, as on the website.
  const extra = await listApprovedFestivals().catch(() => []);
  return ok({
    items: festivalsByNextOccurrence(undefined, extra).map((f) => ({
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
