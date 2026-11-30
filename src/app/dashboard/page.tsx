import { redirect } from "next/navigation";

import { auth } from "@/auth";
import { AppShell } from "@/components/app/AppShell";
import { getDashboardStats, listUpcomingTrips } from "@/lib/queries/trip-plans";
import { listDestinations } from "@/lib/queries/destinations";
import { listPopularCityPlaces } from "@/lib/queries/city-places";
import { MobileDashboard } from "./MobileDashboard";
import { DesktopDashboard } from "./DesktopDashboard";
import { DashboardIntro } from "@/components/app/dashboard/DashboardIntro";
import { ResponsiveSwitch } from "@/components/app/ResponsiveSwitch";
import { daysUntil, festivalsByNextOccurrence, formatFestivalDate } from "@/lib/festivals";

export default async function DashboardPage() {
  const session = await auth();
  if (!session?.user) redirect("/");
  const u = session.user;
  const displayName = u.name || u.email || u.phone || "Traveller";
  const firstName = displayName.split(" ")[0] || displayName;

  // Everything here is independent, so it's one parallel batch (each Neon
  // round-trip is 200ms+). `citySeed` = a popularity slice of curated city
  // places for the FIRST paint; <NearbyPlaces> then pulls the real nearest ones
  // for the user's location. Degrade gracefully on DB hiccups so a transient
  // timeout never 500s the page.
  const [stats, citySeed, popularTrips, upcoming] = await Promise.all([
    getDashboardStats(u.id ?? ""),
    listPopularCityPlaces(60).catch(() => []),
    listDestinations({ state: "Karnataka", isHidden: false, limit: 8 }).catch(() => []),
    listUpcomingTrips(u.id ?? ""),
  ]);

  // The genuinely next festival, for the dashboard's festival card.
  const nextFest = festivalsByNextOccurrence()[0];
  const festival = nextFest
    ? { name: nextFest.name, dateLabel: formatFestivalDate(nextFest.nextISO), emoji: nextFest.emoji, days: daysUntil(nextFest.nextISO), iso: nextFest.nextISO }
    : null;

  return (
    <AppShell userLabel={displayName} userImage={u.image}>
      {/* Only ONE of these ever mounts — a CSS-hidden tree would still run its
          effects, fire its API calls and preload its images. */}
      <ResponsiveSwitch
        mobile={
          // Mobile (< lg): bespoke app UI, unchanged
          <>
            <DashboardIntro />
            <MobileDashboard firstName={firstName} stats={stats} citySeed={citySeed} popularTrips={popularTrips} />
          </>
        }
        desktop={
          // Desktop (≥ lg): clean travel dashboard — photo hero with search,
          // quick actions, popular places, nearby places and a widgets rail.
          <DesktopDashboard
            firstName={firstName}
            stats={stats}
            citySeed={citySeed}
            popularTrips={popularTrips}
            upcoming={upcoming}
            festival={festival}
          />
        }
      />
    </AppShell>
  );
}
