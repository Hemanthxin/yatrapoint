import Link from "next/link";
import { notFound, redirect } from "next/navigation";
import { ArrowLeft } from "lucide-react";
import { auth } from "@/auth";
import { AppShell } from "@/components/app/AppShell";
import { LocationBanner } from "@/components/app/LocationBanner";
import { getNearbyBySlug } from "@/lib/queries/nearby";
import { IMAGE_SOURCE } from "@/lib/queries/admin-images";
import { listGalleryImages } from "@/lib/queries/place-gallery";
import { TripDetail } from "./TripDetail";
import { CarPackages } from "@/components/app/carbooking/CarPackages";
import { PlaceReviews } from "@/components/app/reviews/PlaceReviews";

interface PageProps {
  params: Promise<{ slug: string }>;
}

export default async function NearbyDetailPage({ params }: PageProps) {
  const session = await auth();
  if (!session?.user) redirect("/");
  const u = session.user;

  const { slug } = await params;
  const trip = await getNearbyBySlug(slug);
  if (!trip) notFound();
  const gallery = await listGalleryImages(trip.id, IMAGE_SOURCE);

  return (
    <AppShell userLabel={u.name || u.email || u.phone || "Traveller"} userImage={u.image}>
      <Link
        href="/one-day-trips"
        className="mb-3 inline-flex min-h-[44px] items-center gap-1.5 rounded-2xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-700 shadow-sm transition hover:bg-slate-50 active:scale-95"
      >
        <ArrowLeft className="h-4 w-4" /> All one-day trips
      </Link>
      <LocationBanner />
      <TripDetail trip={trip} gallery={gallery} />
      <CarPackages kind="one-day" slug={trip.slug} userId={u.id ?? ""} className="mt-6" />
      <PlaceReviews placeId={trip.id} placeName={trip.name} className="mt-8" />
    </AppShell>
  );
}
