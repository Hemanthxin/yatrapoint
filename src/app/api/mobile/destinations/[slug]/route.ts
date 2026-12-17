import { getDestinationBySlug, listDestinationsNear, listFavoriteIds } from "@/lib/queries/destinations";
import { listGalleryImages } from "@/lib/queries/place-gallery";
import { IMAGE_SOURCE } from "@/lib/queries/admin-images";
import { getPlaceReviews } from "@/lib/queries/reviews";
import { mobileUserFromRequest } from "@/lib/mobile/token";
import { destinationCard, destinationDetail } from "@/lib/mobile/shape";
import { absUrl, fail, ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request, { params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const d = await getDestinationBySlug(slug);
  if (!d) return fail("Place not found.", 404);

  const user = await mobileUserFromRequest(req);
  const [gallery, reviews, near, favIds] = await Promise.all([
    listGalleryImages(d.id, IMAGE_SOURCE),
    getPlaceReviews(d.id),
    listDestinationsNear(d, { limit: 8 }).catch(() => []),
    user ? listFavoriteIds(user.id) : Promise.resolve(new Set<string>()),
  ]);

  return ok({
    place: destinationDetail(req, d),
    favorite: favIds.has(d.id),
    gallery: gallery.map((g) => ({ url: absUrl(req, g.url, `gallery/${g.id}`), caption: g.caption })).filter((g) => g.url),
    reviews: {
      count: reviews.count,
      average: reviews.average,
      items: reviews.reviews.slice(0, 30).map((r) => ({
        id: r.id,
        userId: r.userId,
        mine: user ? r.userId === user.id : false,
        authorName: r.authorName,
        authorImage: absUrl(req, r.authorImage, `user/${r.userId}`),
        rating: r.rating,
        body: r.body,
        images: r.images.map((u) => absUrl(req, u)).filter(Boolean),
        createdAt: r.createdAt,
      })),
    },
    nearby: near.filter((n) => n.id !== d.id).map((n) => destinationCard(req, n)),
  });
}
