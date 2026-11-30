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
    ...CATEGORIES.map((c) => listDestinations({ category: c.slug, isHidden: false, limit: 6 }).catch(() => [])),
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
      image: catPicks[i]?.find((d) => !!d.imageUrl)?.imageUrl ?? null,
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
