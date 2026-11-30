import { redirect } from "next/navigation";

import { auth } from "@/auth";
import { AppShell } from "@/components/app/AppShell";
import { getDashboardStats, listUpcomingTrips } from "@/lib/queries/trip-plans";
import { listDestinations } from "@/lib/queries/destinations";
import { listPopularCityPlaces } from "@/lib/queries/city-places";
import { DesktopDashboard } from "./DesktopDashboard";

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


  return (
    <AppShell userLabel={displayName} userImage={u.image}>
      {/* One dashboard on every screen size — the clean travel dashboard
          (photo hero with search, quick actions, popular and nearby places,
          widgets). Its classes lay it out for phones and switch to the
          desktop layout at lg. */}
      <DesktopDashboard
        firstName={firstName}
        stats={stats}
        citySeed={citySeed}
        popularTrips={popularTrips}
        upcoming={upcoming}
      />
    </AppShell>
  );
}
