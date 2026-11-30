import { redirect } from "next/navigation";
import { auth } from "@/auth";
import { isAdminSession } from "@/lib/admin";
import { AuthCard } from "@/components/AuthCard";
import { MobileLogin } from "@/components/MobileLogin";
import { LoginSwitch } from "@/components/LoginSwitch";
import { DesktopLanding, type LandingData } from "@/components/landing/DesktopLanding";
import { countDestinations, listDestinations, listStates } from "@/lib/queries/destinations";
import { FESTIVALS, daysUntil, festivalsByNextOccurrence, formatFestivalDate } from "@/lib/festivals";
import { CATEGORIES } from "@/lib/catalog/categories";

export default async function HomePage() {
  const session = await auth();
  if (isAdminSession(session?.user)) redirect("/admin/dashboard");
  if (session?.user) redirect("/dashboard");

  const googleClientId = process.env.AUTH_GOOGLE_ID;
  // Real catalogue figures only — never made-up marketing numbers. Each query
  // degrades to an empty value rather than 500ing the landing page if the DB
  // has a hiccup (the sections that depend on it simply hide).
  const [placesCount, statesList, popular] = await Promise.all([
    countDestinations().catch(() => 0),
    listStates().catch(() => [] as string[]),
    listDestinations({ isHidden: false, limit: 12 }).catch(() => []),
  ]);

  const data: LandingData = {
    places: placesCount,
    states: statesList.length,
    festivalCount: FESTIVALS.length,
    categories: CATEGORIES.map((c) => ({ slug: c.slug, label: c.label })),
    upcoming: festivalsByNextOccurrence()
      .slice(0, 4)
      .map((f) => ({ name: f.name, dateLabel: formatFestivalDate(f.nextISO), days: daysUntil(f.nextISO), emoji: f.emoji })),
    spotlight: popular.map((d) => ({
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
