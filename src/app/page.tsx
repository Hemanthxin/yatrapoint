import { redirect } from "next/navigation";
import { auth } from "@/auth";
import { isAdminSession } from "@/lib/admin";
import { AuthCard } from "@/components/AuthCard";
import { MobileLogin } from "@/components/MobileLogin";
import { LoginSwitch } from "@/components/LoginSwitch";
import { DesktopLanding, type LandingData } from "@/components/landing/DesktopLanding";
import { countDestinations, countsByCategory, listDestinations, listStates } from "@/lib/queries/destinations";
import { FESTIVALS, daysUntil, festivalsByNextOccurrence, formatFestivalDate } from "@/lib/festivals";
import { CATEGORIES } from "@/lib/catalog/categories";

export default async function HomePage() {
  const session = await auth();
  if (isAdminSession(session?.user)) redirect("/admin/dashboard");
  if (session?.user) redirect("/dashboard");

  const googleClientId = process.env.AUTH_GOOGLE_ID;
  // Real catalogue figures and places only — never made-up marketing numbers.
  // Every query degrades to an empty value rather than 500ing the landing page
  // on a DB hiccup; the sections that depend on it simply hide.
  const [placesCount, statesList, popular, counts, ...catPicks] = await Promise.all([
    countDestinations().catch(() => 0),
    listStates().catch(() => [] as string[]),
    listDestinations({ isHidden: false, limit: 12 }).catch(() => []),
    countsByCategory().catch(() => []),
    // One photographed place per trip type, for the "six ways" cards.
    ...CATEGORIES.map((c) => listDestinations({ category: c.slug, isHidden: false, limit: 40 }).catch(() => [])),
  ]);

  const countBy = new Map(counts.map((c) => [c.category, c.total]));
  // Prefer places that actually have a photo for the spotlight grid.
  const withPhoto = [...popular].sort((a, b) => Number(!!b.imageUrl) - Number(!!a.imageUrl));

  const data: LandingData = {
    places: placesCount,
    states: statesList,
    festivalCount: FESTIVALS.length,
    categories: CATEGORIES.map((c, i) => ({
      slug: c.slug,
      label: c.label,
      count: countBy.get(c.slug) ?? 0,
      image: pickCategoryPhoto(c.slug, catPicks[i] ?? []),
    })),
    upcoming: festivalsByNextOccurrence()
      .slice(0, 4)
      .map((f) => ({ name: f.name, iso: f.nextISO, dateLabel: formatFestivalDate(f.nextISO), days: daysUntil(f.nextISO) })),
    spotlight: withPhoto.map((d) => ({
      slug: d.slug,
      name: d.name,
      state: d.state,
      district: d.district,
      category: d.category,
      imageUrl: d.imageUrl,
    })),
  };

  return (
    <LoginSwitch
      mobile={<MobileLogin googleClientId={googleClientId} />}
      desktop={<DesktopLanding data={data} auth={<AuthCard key="auth" googleClientId={googleClientId} />} />}
    />
  );
}

// Names that make a photo an honest picture of the trip type (a "Beach" card
// should show a beach, not the fort that happens to sit beside it).
const NAME_HINT: Record<string, RegExp> = {
  beach: /\bbeach\b/i,
  hill_station: /\b(hills?|ghat|ooty|munnar|coorg|kodaikanal|chikmagalur|station)\b/i,
  wildlife: /\b(national park|sanctuary|tiger|reserve|safari)\b/i,
  heritage: /\b(fort|palace|mahal|temple|ruins|caves?)\b/i,
  pilgrimage: /\b(temple|mandir|math|shrine|church|masjid|dargah)\b/i,
  adventure: /\b(trek|peak|falls|rafting|valley)\b/i,
};

/**
 * Best photo for a trip-type card. Scores each https photo: the photo's own
 * file name matching the trip type counts most (it describes what's IN the
 * picture), the place name next; tiny thumbnails are penalised.
 */
function pickCategoryPhoto(slug: string, places: { name: string; imageUrl: string | null }[]): string | null {
  const hint = NAME_HINT[slug];
  let best: { url: string; score: number } | null = null;
  for (const p of places) {
    const url = p.imageUrl;
    if (!url?.startsWith("https://")) continue;
    const file = decodeURIComponent(url.split("/").pop() ?? "").replace(/[_-]+/g, " ");
    const px = Number(/\/(\d+)px-/.exec(url)?.[1] ?? 9999);
    const junk = /\b(board|sign|signage|map|logo|plaque|entrance|gate)\b/i.test(file);
    const score = (hint?.test(file) ? 3 : 0) + (hint?.test(p.name) ? 1 : 0) - (px < 600 ? 3 : 0) - (junk ? 5 : 0);
    if (!best || score > best.score) best = { url, score };
  }
  return best?.url ?? null;
}
