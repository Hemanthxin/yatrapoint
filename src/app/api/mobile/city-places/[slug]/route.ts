import { getCityPlaceBySlug } from "@/lib/queries/city-places";
import { listGalleryImages } from "@/lib/queries/place-gallery";
import { IMAGE_SOURCE } from "@/lib/queries/admin-images";
import { cityPlaceCard } from "@/lib/mobile/shape";
import { absUrl, fail, ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request, { params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const place = await getCityPlaceBySlug(slug);
  if (!place) return fail("Place not found.", 404);
  const gallery = await listGalleryImages(place.id, IMAGE_SOURCE);
  return ok({
    place: cityPlaceCard(req, place),
    gallery: gallery.map((g) => ({ url: absUrl(req, g.url, `gallery/${g.id}`), caption: g.caption })).filter((g) => g.url),
  });
}
