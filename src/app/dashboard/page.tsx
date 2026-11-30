import { redirect } from "next/navigation";

import { auth } from "@/auth";
import { AppShell } from "@/components/app/AppShell";
import { getDashboardStats, listUpcomingTrips } from "@/lib/queries/trip-plans";
import { DashboardHome } from "@/components/app/home/DashboardHome";
import { JourneyStory } from "@/components/app/journey/JourneyStory";


export default async function DashboardPage() {
  const session = await auth();
  if (!session?.user) redirect("/");
  const u = session.user;
  const displayName = u.name || u.email || u.phone || "Traveller";
  const firstName = displayName.split(" ")[0] || displayName;

  // Both independent, so fetched in one round-trip batch (each Neon call is
  // 200ms+ from here).
  const [stats, upcoming] = await Promise.all([
    getDashboardStats(u.id ?? ""),
    listUpcomingTrips(u.id ?? ""),
  ]);


  return (
    <AppShell userLabel={displayName} userImage={u.image}>
      {/* One UI on every screen size: the painted basecamp that welcomes the
          traveller by the real time of day, a "today" row of live cards and —
          below — the scroll-driven story of their journey. Phones used to get a
          separate dashboard; they now get the same one, laid out for a narrow
          screen by home.css's container queries. (The old narrow-window crash
          came from mounting this tree while it was display:none and 0×0 — it is
          never hidden now, and JourneyStory waits for a real stage size.) */}
      <div className="space-y-8 lg:space-y-10">
        <DashboardHome firstName={firstName} stats={stats} upcoming={upcoming} />
        <JourneyStory firstName={firstName} stats={stats} />
      </div>
    </AppShell>
  );
}
