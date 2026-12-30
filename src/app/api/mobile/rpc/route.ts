import { eq } from "drizzle-orm";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { users } from "@/lib/db/schema";
import { fail, ok, readJson } from "@/lib/mobile/http";
import { siteOrigin, slimMedia } from "@/lib/mobile/media";
import { getContributorTier } from "@/lib/contributorTier";

import * as communityActions from "@/lib/actions/community";
import * as communitiesActions from "@/lib/actions/communities";
import * as followActions from "@/lib/actions/follows";
import * as messageActions from "@/lib/actions/messages";
import * as notificationActions from "@/lib/actions/notifications";
import * as profileActions from "@/lib/actions/profile";
import * as reviewActions from "@/lib/actions/reviews";
import * as searchActions from "@/lib/actions/search";
import * as groupTripActions from "@/lib/actions/group-trips";
import * as festivalActions from "@/lib/actions/festival-suggestions";
import * as consentActions from "@/lib/actions/consent";
import * as tripPlanActions from "@/lib/actions/trip-plans";
import * as tripCartActions from "@/lib/actions/trip-cart";
import * as longTripActions from "@/lib/actions/long-trips";
import * as favoriteActions from "@/lib/actions/favorites";
import * as areaActions from "@/lib/actions/areas";
import * as geoActions from "@/lib/actions/geo";

import { getFeedSocial, getPostsMedia, listMyPosts, listVideoPosts } from "@/lib/queries/community";
import {
  getAuthorPostCounts,
  getCommunityBySlug,
  getCommunityStats,
  getMembership as getCommunityMembership,
  getMembershipsForUser,
  getTopContributors,
  getTrendingCommunities,
  listCommunities,
  listPendingRequests,
} from "@/lib/queries/communities";
import { listPublishedPosts } from "@/lib/queries/community";
import { getFollowCounts, getPublicProfile, isFollowing, listFollowers, listFollowing } from "@/lib/queries/follows";
import { listConversations, listThread } from "@/lib/queries/messages";
import { listNotifications } from "@/lib/queries/notifications";
import {
  countMembers,
  getGroupTripByJoinCode,
  getMembership as getTripMembership,
  listMembers,
  listMyGroupTrips,
  listSuggestionsWithVotes,
} from "@/lib/queries/group-trips";
import { getDashboardStats, listUpcomingTrips, listUserTripPlans } from "@/lib/queries/trip-plans";
import { listTripHistory } from "@/lib/queries/trip-history";
import { listDestinations } from "@/lib/queries/destinations";
import { listSavedLongTrips } from "@/lib/queries/long-trips";

export const runtime = "nodejs";
export const maxDuration = 60;

// One endpoint for the app to reach the website's own server code.
//
// Actions ("community.setReaction", …) are the website's server actions,
// called unchanged: each one reads the signer from auth(), which accepts the
// app's Bearer token, so the app gets exactly the website's rules. Only
// user-facing actions are listed — never admin, moderation or
// createNotification (which trusts its caller).
//
// Reads ("q.feed", …) cover data the website loads in server components.
// They always use the signed-in user's id, never one sent by the app, and
// apply the same access checks as the matching web page.

type Fn = (...args: never[]) => Promise<unknown>;

const ACTIONS: Record<string, Fn> = {
  "community.refreshFeed": communityActions.refreshFeed,
  "community.submitCommunityPost": communityActions.submitCommunityPost,
  "community.setReaction": communityActions.setReaction,
  "community.addComment": communityActions.addComment,
  "community.fetchComments": communityActions.fetchComments,
  "community.deleteComment": communityActions.deleteComment,
  "community.deleteCommunityPost": communityActions.deleteCommunityPost,
  "community.updateCommunityPost": communityActions.updateCommunityPost,
  "communities.createCommunity": communitiesActions.createCommunity,
  "communities.requestToJoin": communitiesActions.requestToJoin,
  "communities.approveJoinRequest": communitiesActions.approveJoinRequest,
  "communities.rejectJoinRequest": communitiesActions.rejectJoinRequest,
  "communities.leaveCommunity": communitiesActions.leaveCommunity,
  "follows.toggleFollow": followActions.toggleFollow,
  "messages.sendMessage": messageActions.sendMessage,
  "messages.getMyUnreadMessageCount": messageActions.getMyUnreadMessageCount,
  "messages.markThreadRead": messageActions.markThreadRead,
  "messages.refreshThread": messageActions.refreshThread,
  "notifications.getMyUnreadNotificationCount": notificationActions.getMyUnreadNotificationCount,
  "notifications.markAllNotificationsRead": notificationActions.markAllNotificationsRead,
  "profile.updateProfile": profileActions.updateProfile,
  "reviews.saveReview": reviewActions.saveReview,
  "reviews.deleteReview": reviewActions.deleteReview,
  "search.searchCommunity": searchActions.searchCommunity,
  "search.searchSuggestions": searchActions.searchSuggestions,
  "groupTrips.listDistrictsForState": groupTripActions.listDistrictsForState,
  "groupTrips.searchPlacesForGroupTrip": groupTripActions.searchPlacesForGroupTrip,
  "groupTrips.createGroupTrip": groupTripActions.createGroupTrip,
  "groupTrips.joinGroupTripByCode": groupTripActions.joinGroupTripByCode,
  "groupTrips.leaveGroupTrip": groupTripActions.leaveGroupTrip,
  "groupTrips.deleteGroupTrip": groupTripActions.deleteGroupTrip,
  "groupTrips.suggestPlace": groupTripActions.suggestPlace,
  "groupTrips.voteOnSuggestion": groupTripActions.voteOnSuggestion,
  "groupTrips.decideSuggestion": groupTripActions.decideSuggestion,
  "groupTrips.generateItinerary": groupTripActions.generateItinerary,
  "festivals.suggestFestival": festivalActions.suggestFestival,
  "festivals.listApprovedFestivals": festivalActions.listApprovedFestivals,
  "festivals.listMyFestivalSuggestions": festivalActions.listMyFestivalSuggestions,
  "consent.getMyConsentStatus": consentActions.getMyConsentStatus,
  "consent.acceptRequiredConsents": consentActions.acceptRequiredConsents,
  "consent.setLocationConsent": consentActions.setLocationConsent,
  "tripPlans.saveTripPlan": tripPlanActions.saveTripPlan,
  "tripCart.resolveTripStops": tripCartActions.resolveTripStops,
  "longTrips.toggleSaveLongTrip": longTripActions.toggleSaveLongTrip,
  "longTrips.logTripHistory": longTripActions.logTripHistory,
  "longTrips.clearTripHistory": longTripActions.clearTripHistory,
  "longTrips.deleteTripHistoryItem": longTripActions.deleteTripHistoryItem,
  "favorites.toggleFavorite": favoriteActions.toggleFavorite,
  "areas.listStatesAction": areaActions.listStatesAction,
  "areas.listDistricts": areaActions.listDistricts,
  "areas.listTaluks": areaActions.listTaluks,
  "areas.geocodeArea": areaActions.geocodeArea,
  "areas.listAreaPlaces": areaActions.listAreaPlaces,
  "geo.geocodePlace": geoActions.geocodePlace,
  "geo.searchLocation": geoActions.searchLocation,
  "geo.reverseGeocode": geoActions.reverseGeocode,
  "geo.reverseGeocodeAddress": geoActions.reverseGeocodeAddress,
};

class Denied extends Error {}

async function me(): Promise<string> {
  const s = await auth();
  if (!s?.user?.id) throw new Denied("Please sign in first.");
  return s.user.id;
}

const str = (v: unknown) => (typeof v === "string" ? v.slice(0, 200) : "");

async function postsBundle(posts: Awaited<ReturnType<typeof listPublishedPosts>>, viewer: string) {
  const ids = posts.map((p) => p.id);
  const [social, media, counts] = await Promise.all([
    getFeedSocial(ids, viewer),
    getPostsMedia(ids),
    getAuthorPostCounts([...new Set(posts.map((p) => p.userId))]),
  ]);
  const tiers: Record<string, string> = {};
  for (const [uid, n] of Object.entries(counts)) {
    const t = getContributorTier(n);
    if (t) tiers[uid] = t;
  }
  return { posts, social, media, tiers };
}

const READS: Record<string, (args: unknown[]) => Promise<unknown>> = {
  "q.dashboard": async () => {
    const uid = await me();
    const [stats, upcoming, popular] = await Promise.all([
      getDashboardStats(uid),
      listUpcomingTrips(uid, 5),
      listDestinations({ state: "Karnataka", isHidden: false, limit: 8 }),
    ]);
    return { stats, upcoming, popular };
  },

  "q.myProfile": async () => {
    const uid = await me();
    const [[user], counts, posts, plans, savedTrips] = await Promise.all([
      db
        .select({ id: users.id, name: users.name, username: users.username, bio: users.bio, image: users.image, phone: users.phone, email: users.email })
        .from(users)
        .where(eq(users.id, uid))
        .limit(1),
      getFollowCounts(uid),
      listMyPosts(uid),
      listUserTripPlans(uid),
      listSavedLongTrips(uid),
    ]);
    return { user, counts, plans, savedTrips, ...(await postsBundle(posts, uid)) };
  },

  "q.publicProfile": async ([userId]) => {
    const uid = await me();
    const target = str(userId);
    const profile = await getPublicProfile(target);
    if (!profile) throw new Denied("Profile not found.");
    const [posts, counts, following] = await Promise.all([listMyPosts(target), getFollowCounts(target), isFollowing(uid, target)]);
    return { profile, counts, following, isMe: uid === target, ...(await postsBundle(posts, uid)) };
  },

  "q.followers": async ([userId]) => {
    await me();
    return listFollowers(str(userId));
  },
  "q.following": async ([userId]) => {
    await me();
    return listFollowing(str(userId));
  },

  "q.feed": async ([communityId]) => {
    const uid = await me();
    const posts = await listPublishedPosts(60, typeof communityId === "string" ? communityId : undefined);
    return postsBundle(posts, uid);
  },

  "q.reels": async () => {
    const uid = await me();
    return postsBundle(await listVideoPosts(40), uid);
  },

  "q.communityHome": async () => {
    await me();
    const [stats, trending, contributors] = await Promise.all([getCommunityStats(), getTrendingCommunities(5), getTopContributors(5)]);
    return { stats, trending, contributors };
  },

  "q.communities": async ([search]) => {
    const uid = await me();
    const [list, memberships] = await Promise.all([
      listCommunities({ search: str(search) || undefined }),
      getMembershipsForUser(uid),
    ]);
    return { communities: list, memberships };
  },

  "q.community": async ([slug]) => {
    const uid = await me();
    const community = await getCommunityBySlug(str(slug));
    if (!community) throw new Denied("Community not found.");
    const [membership, posts] = await Promise.all([getCommunityMembership(community.id, uid), listPublishedPosts(60, community.id)]);
    const status = !membership ? "none" : membership.role === "owner" ? "owner" : membership.status === "approved" ? "approved" : "pending";
    const pending = status === "owner" ? await listPendingRequests(community.id) : [];
    return { community, status, pending, ...(await postsBundle(posts, uid)) };
  },

  "q.conversations": async () => listConversations(await me()),

  "q.thread": async ([otherUserId]) => {
    const uid = await me();
    const other = str(otherUserId);
    const [profile, messages] = await Promise.all([getPublicProfile(other), listThread(uid, other)]);
    if (!profile) throw new Denied("User not found.");
    return { profile, messages };
  },

  "q.notifications": async () => listNotifications(await me()),

  "q.myGroupTrips": async () => {
    const uid = await me();
    const trips = await listMyGroupTrips(uid);
    const counts = await Promise.all(trips.map((t) => countMembers(t.id)));
    return trips.map((t, i) => ({ ...t, memberCount: counts[i] }));
  },

  "q.groupTrip": async ([code]) => {
    const uid = await me();
    const trip = await getGroupTripByJoinCode(str(code));
    if (!trip) throw new Denied("Trip not found.");
    const membership = await getTripMembership(trip.id, uid);
    if (!membership) {
      // Not a member yet: enough to show a "Join this trip" screen, like /join/[code].
      return {
        member: false,
        trip: { id: trip.id, name: trip.name, joinCode: trip.joinCode, destinationState: trip.destinationState, memberCount: await countMembers(trip.id) },
      };
    }
    const [members, suggestions, popularPlaces] = await Promise.all([
      listMembers(trip.id),
      listSuggestionsWithVotes(trip.id, uid),
      listDestinations({ state: trip.destinationState || undefined, district: trip.destinationDistrict ?? undefined, limit: 20 }),
    ]);
    return {
      member: true,
      role: membership.role,
      currentUserId: uid,
      trip,
      members,
      suggestions,
      popularPlaces,
      itinerary: trip.itineraryJson ? JSON.parse(trip.itineraryJson) : null,
    };
  },

  "q.tripHistory": async () => listTripHistory(await me()),
  "q.tripPlans": async () => listUserTripPlans(await me()),
};

export async function POST(req: Request) {
  const body = await readJson<{ fn?: unknown; args?: unknown }>(req);
  const fn = typeof body?.fn === "string" ? body.fn : "";
  const args = Array.isArray(body?.args) ? body!.args.slice(0, 8) : [];

  try {
    // Photos and videos are sent as links (see src/lib/mobile/media.ts), never inline.
    const origin = siteOrigin(req);
    if (fn in READS) return ok({ result: slimMedia(await READS[fn](args), origin) });
    if (fn in ACTIONS) return ok({ result: slimMedia(await (ACTIONS[fn] as (...a: unknown[]) => Promise<unknown>)(...args), origin) });
    return fail("Unknown request.", 404);
  } catch (e) {
    if (e instanceof Denied) return fail(e.message, 401);
    // Some actions redirect when signed out; report that plainly instead of a 500.
    const digest = (e as { digest?: unknown })?.digest;
    if (typeof digest === "string" && digest.startsWith("NEXT_REDIRECT")) return fail("Please sign in first.", 401);
    console.error("[mobile/rpc]", fn, e);
    return fail("Something went wrong. Please try again.", 500);
  }
}
