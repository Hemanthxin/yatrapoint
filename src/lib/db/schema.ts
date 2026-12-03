import {
  boolean,
  index,
  integer,
  jsonb,
  pgTable,
  primaryKey,
  real,
  text,
  timestamp,
  unique,
  varchar,
} from "drizzle-orm/pg-core";
import { createId } from "@/lib/utils/id";

// --- Application user ---
export const users = pgTable("users", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  name: varchar("name", { length: 120 }),
  email: varchar("email", { length: 255 }).unique(),
  emailVerified: timestamp("email_verified", { mode: "date" }),
  phone: varchar("phone", { length: 20 }).unique(),
  phoneVerified: timestamp("phone_verified", { mode: "date" }),
  image: text("image"),
  // Email/phone + password login (bcrypt hash; null for Google-only users).
  passwordHash: text("password_hash"),
  // Instagram-style profile fields.
  username: varchar("username", { length: 40 }),
  bio: varchar("bio", { length: 300 }),
  createdAt: timestamp("created_at").defaultNow().notNull(),
  updatedAt: timestamp("updated_at").defaultNow().notNull(),
});

// --- NextAuth tables (DrizzleAdapter v5 compatible) ---
export const accounts = pgTable(
  "accounts",
  {
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    type: text("type").notNull(),
    provider: text("provider").notNull(),
    providerAccountId: text("provider_account_id").notNull(),
    refresh_token: text("refresh_token"),
    access_token: text("access_token"),
    expires_at: integer("expires_at"),
    token_type: text("token_type"),
    scope: text("scope"),
    id_token: text("id_token"),
    session_state: text("session_state"),
  },
  (account) => ({
    pk: primaryKey({ columns: [account.provider, account.providerAccountId] }),
  })
);

export const sessions = pgTable("sessions", {
  sessionToken: text("session_token").primaryKey(),
  userId: text("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  expires: timestamp("expires", { mode: "date" }).notNull(),
});

export const verificationTokens = pgTable(
  "verification_tokens",
  {
    identifier: text("identifier").notNull(),
    token: text("token").notNull(),
    expires: timestamp("expires", { mode: "date" }).notNull(),
  },
  (vt) => ({
    pk: primaryKey({ columns: [vt.identifier, vt.token] }),
  })
);

// --- Phone OTP ---
// We store hashed codes (never plaintext) with short expiry and attempt limits.
export const otpCodes = pgTable("otp_codes", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  phone: varchar("phone", { length: 20 }).notNull(),
  codeHash: text("code_hash").notNull(),
  expiresAt: timestamp("expires_at", { mode: "date" }).notNull(),
  attempts: integer("attempts").default(0).notNull(),
  consumed: boolean("consumed").default(false).notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// --- Travel domain ---
// Curated catalogue of places. `slug` is the URL key. `budgetPerDay` is INR
// for one traveller on a mid-range plan; the budget planner scales by people
// and days.
export const destinations = pgTable("destinations", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  slug: varchar("slug", { length: 100 }).notNull().unique(),
  name: varchar("name", { length: 120 }).notNull(),
  state: varchar("state", { length: 60 }).notNull(),
  district: varchar("district", { length: 80 }),
  category: varchar("category", { length: 40 }).notNull(),
  placeType: varchar("place_type", { length: 60 }),
  description: text("description").notNull(),
  shortDescription: varchar("short_description", { length: 220 }).notNull(),
  imageUrl: text("image_url"),
  openingTimings: varchar("opening_timings", { length: 120 }),
  // Indian-adult rate — the figure the budget planner uses for cost calc.
  entryFees: integer("entry_fees").default(0).notNull(),
  // Optional real-world tiers, filled in where researched; null means "not
  // researched / same as the base rate", not "free". Never used for budget
  // math — display only.
  entryFeesForeigner: integer("entry_fees_foreigner"),
  entryFeesChild: integer("entry_fees_child"),
  // Places with genuinely separate ticket types (a zoo with a bus-safari combo,
  // a park with a butterfly-park add-on) store them here as JSON:
  // [{ label: "Zoo only", price: 80 }, ...]. Null for the vast majority of
  // places that just have one entry fee. Never used for budget math directly —
  // the detail page lets the visitor pick one, which then feeds entryFees-style
  // per-person cost into the live budget calculator.
  ticketOptions: text("ticket_options"),
  // Official ticket/permit booking link, where one exists (ASI portal, forest
  // department safari booking, temple darshan site, etc.). Null = no online
  // booking, or not yet researched.
  bookingUrl: text("booking_url"),
  // Practical visitor guidance — dress code, photography rules, what to do at
  // the place, etiquette — kept separate from the narrative `description` so
  // it can be rendered as its own "Know before you go" section.
  visitorGuidelines: text("visitor_guidelines"),
  budgetPerDay: integer("budget_per_day").notNull(),
  recommendedDays: integer("recommended_days").default(2).notNull(),
  bestMonths: text("best_months"),
  isHidden: boolean("is_hidden").default(false).notNull(),
  popularity: integer("popularity").default(50).notNull(),
  latitude: varchar("latitude", { length: 20 }),
  longitude: varchar("longitude", { length: 20 }),
  // Which admin created this place (for per-admin analytics).
  addedByEmail: varchar("added_by_email", { length: 255 }),
  addedByName: varchar("added_by_name", { length: 120 }),
  // Google Places sync (admin-triggered batch, not live-per-view — see
  // src/lib/actions/admin-place-sync.ts). All null until synced; every
  // place starts unsynced, so UI reading these must degrade gracefully.
  googlePlaceId: text("google_place_id"),
  googleRating: real("google_rating"),
  googleRatingCount: integer("google_rating_count"),
  // JSON WeeklyHours array (see src/lib/place-hours.ts) — real per-day
  // Google hours, kept separate from any simple single-range hours field.
  googleWeeklyHours: text("google_weekly_hours"),
  // Google businessStatus: "OPERATIONAL" | "CLOSED_TEMPORARILY" |
  // "CLOSED_PERMANENTLY". Null = never synced / Google had no answer, treated
  // as operational so an unsynced catalogue never goes blank. One shared rule
  // in src/lib/place-visibility.ts decides what each list does with it.
  googleBusinessStatus: varchar("google_business_status", { length: 24 }),
  googleSyncedAt: timestamp("google_synced_at"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  stateIdx: index("destinations_state_idx").on(table.state),
  districtIdx: index("destinations_district_idx").on(table.district),
  categoryIdx: index("destinations_category_idx").on(table.category),
  popularityIdx: index("destinations_popularity_idx").on(table.popularity),
  isHiddenIdx: index("destinations_is_hidden_idx").on(table.isHidden),
}));

// Curated multi-day road-trip itineraries FROM a base city (currently
// Bangalore) INTO a given state — a hand-authored alternative to the
// computed multi-stop planner. `itinerary` is JSON:
// [{ day: 1, items: ["Bangalore → Coorg", "Nisargadhama", ...] }, ...]
export const longTripTemplates = pgTable("long_trip_templates", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  slug: varchar("slug", { length: 140 }).notNull().unique(),
  baseCity: varchar("base_city", { length: 60 }).default("Bangalore").notNull(),
  state: varchar("state", { length: 60 }).notNull(),
  title: varchar("title", { length: 160 }).notNull(),
  days: integer("days").notNull(),
  distanceKm: integer("distance_km"),
  destinationSummary: varchar("destination_summary", { length: 200 }).notNull(),
  itinerary: text("itinerary").notNull(),
  popularity: integer("popularity").default(50).notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  stateIdx: index("long_trip_templates_state_idx").on(table.state),
}));

export type LongTripTemplate = typeof longTripTemplates.$inferSelect;
export type NewLongTripTemplate = typeof longTripTemplates.$inferInsert;

// Bookmarked long-trip templates, one row per user per trip.
export const savedLongTrips = pgTable(
  "saved_long_trips",
  {
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    longTripId: text("long_trip_id")
      .notNull()
      .references(() => longTripTemplates.id, { onDelete: "cascade" }),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (t) => ({ pk: primaryKey({ columns: [t.userId, t.longTripId] }) })
);

// Auto-logged every time a user opens/generates a plan (long-trip template or
// a computed budget-planner run), so "Trip history" can list and reopen them.
export const tripHistory = pgTable(
  "trip_history",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    kind: varchar("kind", { length: 20 }).notNull(), // "long-trip" | "budget-plan"
    refSlug: varchar("ref_slug", { length: 140 }),
    title: varchar("title", { length: 200 }).notNull(),
    snapshot: text("snapshot"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => ({
    userCreatedIdx: index("trip_history_user_created_idx").on(table.userId, table.createdAt),
  })
);

export type TripHistoryRow = typeof tripHistory.$inferSelect;

export const tripPlans = pgTable("trip_plans", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  userId: text("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  name: varchar("name", { length: 140 }).notNull(),
  totalBudget: integer("total_budget").notNull(),
  days: integer("days").notNull(),
  travellers: integer("travellers").default(1).notNull(),
  category: varchar("category", { length: 40 }),
  status: varchar("status", { length: 20 }).default("draft").notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  // Every trip-plan query filters by userId then sorts by createdAt desc.
  userCreatedIdx: index("trip_plans_user_created_idx").on(table.userId, table.createdAt),
}));

export const tripPlanItems = pgTable(
  "trip_plan_items",
  {
    tripPlanId: text("trip_plan_id")
      .notNull()
      .references(() => tripPlans.id, { onDelete: "cascade" }),
    destinationId: text("destination_id")
      .notNull()
      .references(() => destinations.id, { onDelete: "cascade" }),
    position: integer("position").default(0).notNull(),
  },
  (t) => ({
    pk: primaryKey({ columns: [t.tripPlanId, t.destinationId] }),
  })
);

// --- Group Trip Planner ---
// A collaborative counterpart to the solo tripPlans above: an admin creates
// the trip, friends join via a short link/code, everyone suggests and votes
// on real catalogue places, and the admin finalizes which ones make the cut
// before Saafera generates a real day-by-day itinerary + budget for the
// group. `placeId` points at the unified `places` table (not the legacy
// `destinations` table tripPlanItems still uses above) since that's what
// every current place lookup (searchPlaces, listDestinations) actually reads.
export const groupTrips = pgTable(
  "group_trips",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    joinCode: varchar("join_code", { length: 12 }).notNull().unique(),
    name: varchar("name", { length: 140 }).notNull(),
    creatorId: text("creator_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    startLabel: varchar("start_label", { length: 200 }).notNull(),
    startLatitude: varchar("start_latitude", { length: 20 }),
    startLongitude: varchar("start_longitude", { length: 20 }),
    destinationState: varchar("destination_state", { length: 80 }).notNull(),
    destinationDistrict: varchar("destination_district", { length: 80 }),
    // Display label for the destination, e.g. "Coorg, Karnataka".
    destinationLabel: varchar("destination_label", { length: 200 }).notNull(),
    startDate: varchar("start_date", { length: 10 }), // "YYYY-MM-DD"
    endDate: varchar("end_date", { length: 10 }),
    // Optional daily window, "HH:MM" 24h (see lib/db/ensure-group-trips.ts).
    startTime: varchar("start_time", { length: 5 }),
    endTime: varchar("end_time", { length: 5 }),
    days: integer("days").default(1).notNull(),
    travellers: integer("travellers").notNull(),
    totalBudget: integer("total_budget").notNull(),
    vehicle: varchar("vehicle", { length: 20 }).notNull(), // a VehicleKind — cost-model input only, never a booking
    status: varchar("status", { length: 20 }).default("planning").notNull(), // "planning" | "finalized"
    // JSON-serialized GeneratedItinerary (stop order, route geometry, cost
    // breakdown) — the same "stringify into a text column" convention used
    // for ticketOptions/legacySlugs on `places` below.
    itineraryJson: text("itinerary_json"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => ({
    joinCodeIdx: index("group_trips_join_code_idx").on(table.joinCode),
    creatorIdx: index("group_trips_creator_idx").on(table.creatorId),
  })
);
export type GroupTrip = typeof groupTrips.$inferSelect;

// One row per (trip, user). No "pending" state — with a link-based join
// there's nothing to pre-register an invitee against, so a member exists
// only once they've actually joined.
export const groupTripMembers = pgTable(
  "group_trip_members",
  {
    groupTripId: text("group_trip_id")
      .notNull()
      .references(() => groupTrips.id, { onDelete: "cascade" }),
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    role: varchar("role", { length: 20 }).default("member").notNull(), // "admin" | "member"
    joinedAt: timestamp("joined_at").defaultNow().notNull(),
  },
  (table) => ({
    pk: primaryKey({ columns: [table.groupTripId, table.userId] }),
    userIdx: index("group_trip_members_user_idx").on(table.userId),
  })
);
export type GroupTripMember = typeof groupTripMembers.$inferSelect;

// A place suggested for the trip by some member. `status` moves from
// "suggested" to "confirmed"/"rejected" only via the admin's decision — never
// implied purely by vote counts, so the itinerary always reflects an explicit
// human decision.
export const groupTripPlaces = pgTable(
  "group_trip_places",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    groupTripId: text("group_trip_id")
      .notNull()
      .references(() => groupTrips.id, { onDelete: "cascade" }),
    placeId: text("place_id")
      .notNull()
      .references(() => places.id, { onDelete: "cascade" }),
    suggestedByUserId: text("suggested_by_user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    status: varchar("status", { length: 20 }).default("suggested").notNull(), // "suggested" | "confirmed" | "rejected"
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => ({
    // A place can only be suggested once per trip — a second member who wants
    // the same place votes on the existing suggestion instead of duplicating it.
    uniquePerTrip: unique("group_trip_places_unique").on(table.groupTripId, table.placeId),
    tripIdx: index("group_trip_places_trip_idx").on(table.groupTripId),
  })
);
export type GroupTripPlace = typeof groupTripPlaces.$inferSelect;

// One vote per (suggestion, user) — same upsert-by-composite-key idiom as
// communityReactions below.
export const groupTripVotes = pgTable(
  "group_trip_votes",
  {
    groupTripPlaceId: text("group_trip_place_id")
      .notNull()
      .references(() => groupTripPlaces.id, { onDelete: "cascade" }),
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    value: varchar("value", { length: 20 }).notNull(), // "interested" | "mustVisit" | "notInterested"
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => ({
    pk: primaryKey({ columns: [table.groupTripPlaceId, table.userId] }),
  })
);
export type GroupTripVote = typeof groupTripVotes.$inferSelect;

export const favorites = pgTable(
  "favorites",
  {
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    destinationId: text("destination_id")
      .notNull()
      .references(() => destinations.id, { onDelete: "cascade" }),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (t) => ({
    pk: primaryKey({ columns: [t.userId, t.destinationId] }),
  })
);

// Day-trips from a base city. Distinct from `destinations` because these are
// near-by spots intended for a single-day return trip and need precise
// driving distance + duration vs the base city.
export const nearbyDestinations = pgTable("nearby_destinations", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  slug: varchar("slug", { length: 100 }).notNull().unique(),
  name: varchar("name", { length: 140 }).notNull(),
  baseCity: varchar("base_city", { length: 60 }).notNull(),
  category: varchar("category", { length: 40 }).notNull(),
  description: text("description").notNull(),
  shortDescription: varchar("short_description", { length: 220 }).notNull(),
  imageUrl: text("image_url"),
  distanceKm: integer("distance_km").notNull(),
  drivingMinutes: integer("driving_minutes").notNull(),
  entryFeePerPerson: integer("entry_fee_per_person").default(0).notNull(),
  idealHoursAtPlace: integer("ideal_hours_at_place").default(3).notNull(),
  bestStartTime: varchar("best_start_time", { length: 10 }),
  highlights: text("highlights"),
  latitude: varchar("latitude", { length: 20 }).notNull(),
  longitude: varchar("longitude", { length: 20 }).notNull(),
  popularity: integer("popularity").default(50).notNull(),
  // Only set for the rare nearby spot with a real official online booking
  // system (e.g. a wildlife-safari permit portal) — most day-trip spots are
  // free/open and have nothing to book.
  bookingUrl: text("booking_url"),
  // Google Places sync (admin-triggered batch — see
  // src/lib/actions/admin-place-sync.ts). All null until synced.
  googlePlaceId: text("google_place_id"),
  googleRating: real("google_rating"),
  googleRatingCount: integer("google_rating_count"),
  googleWeeklyHours: text("google_weekly_hours"),
  googleBusinessStatus: varchar("google_business_status", { length: 24 }),
  googleSyncedAt: timestamp("google_synced_at"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// In-city places (Bengaluru first). One table for every "thing in the city" —
// attractions, restaurants, malls, parks, temples, nightlife — distinguished
// by `kind`. Coordinates are real; opening hours / fees are seeded snapshots
// that get replaced by live Google Places data when GOOGLE_MAPS_API_KEY is set.
export const cityPlaces = pgTable("city_places", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  slug: varchar("slug", { length: 140 }).notNull().unique(),
  name: varchar("name", { length: 200 }).notNull(),
  city: varchar("city", { length: 80 }).notNull(),
  kind: varchar("kind", { length: 40 }).notNull(),
  category: varchar("category", { length: 40 }).notNull(),
  area: varchar("area", { length: 120 }),
  description: text("description").notNull(),
  shortDescription: varchar("short_description", { length: 240 }).notNull(),
  imageUrl: text("image_url"),
  entryFeePerPerson: integer("entry_fee_per_person").default(0).notNull(),
  // For restaurants / pubs; null for attractions.
  avgCostForTwo: integer("avg_cost_for_two"),
  idealMinutesAtPlace: integer("ideal_minutes_at_place").default(60).notNull(),
  openTime: varchar("open_time", { length: 10 }),
  closeTime: varchar("close_time", { length: 10 }),
  openDays: varchar("open_days", { length: 30 }),
  tags: text("tags"),
  latitude: varchar("latitude", { length: 20 }).notNull(),
  longitude: varchar("longitude", { length: 20 }).notNull(),
  googlePlaceId: text("google_place_id"),
  // Google Places sync (admin-triggered batch — see
  // src/lib/actions/admin-place-sync.ts). Separate from the simple
  // openTime/closeTime/openDays above (curated data, untouched) — this is
  // real per-day Google hours for the live open/closed status + weekly table.
  googleRating: real("google_rating"),
  googleRatingCount: integer("google_rating_count"),
  googleWeeklyHours: text("google_weekly_hours"),
  googleBusinessStatus: varchar("google_business_status", { length: 24 }),
  googleSyncedAt: timestamp("google_synced_at"),
  popularity: integer("popularity").default(50).notNull(),
  // Only set for places with a real official online booking system (museums,
  // amusement parks, etc.) — the overwhelming majority (restaurants, temples,
  // parks, malls) have nothing to book and stay null.
  bookingUrl: text("booking_url"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  popularityIdx: index("city_places_popularity_idx").on(table.popularity),
}));

// Photo gallery for a place — up to 4 images with an optional caption each,
// shown on the trip-plan stop card. Attaches to ONE of destinations /
// nearby_destinations / city_places via a polymorphic (placeId, placeType)
// pair rather than a real FK, since a single FK can't reference three
// tables — mirrors the ImageSource discriminator already used by
// src/lib/actions/admin-images.ts. Because there's no DB-level ON DELETE
// CASCADE possible here, deleting a place row must also delete its
// placeImages rows at the app level (see deleteAdminPlace) — any future
// delete action for city_places/nearby_destinations must do the same for
// its placeType.
export const placeImages = pgTable("place_images", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  placeId: text("place_id").notNull(),
  // "destination" | "nearby" | "city" — matches ImageSource exactly.
  placeType: varchar("place_type", { length: 20 }).notNull(),
  url: text("url").notNull(),
  caption: varchar("caption", { length: 140 }),
  position: integer("position").default(0).notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  placeIdx: index("place_images_place_idx").on(table.placeId, table.placeType, table.position),
}));
export type PlaceImageRow = typeof placeImages.$inferSelect;

// --- Communities (topic groups users create & join) ---
// A community is a topic group with its own feed. Joining requires the
// creator's approval (see `communityMembers.status` + notifications below) —
// the creator is auto-approved as "owner" the moment they create it.
export const communities = pgTable("communities", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  slug: varchar("slug", { length: 140 }).notNull().unique(),
  name: varchar("name", { length: 120 }).notNull(),
  description: varchar("description", { length: 500 }).notNull(),
  coverImage: text("cover_image"),
  creatorId: text("creator_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  // Denormalized — only ever touched by createCommunity/approveJoinRequest/
  // leaveCommunity in src/lib/actions/communities.ts, so it stays authoritative.
  memberCount: integer("member_count").default(1).notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  creatorIdx: index("communities_creator_idx").on(table.creatorId),
}));
export type Community = typeof communities.$inferSelect;

// One row per (community, user). status "pending" -> "approved" on approval;
// a rejected request or a member leaving just DELETEs the row — there's no
// "rejected" tombstone state, so a rejected user can simply request again.
export const communityMembers = pgTable("community_members", {
  communityId: text("community_id")
    .notNull()
    .references(() => communities.id, { onDelete: "cascade" }),
  userId: text("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  role: varchar("role", { length: 20 }).default("member").notNull(), // "owner" | "member"
  status: varchar("status", { length: 20 }).default("pending").notNull(), // "pending" | "approved"
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  pk: primaryKey({ columns: [table.communityId, table.userId] }),
  userIdx: index("community_members_user_idx").on(table.userId),
}));
export type CommunityMember = typeof communityMembers.$inferSelect;

// --- Community / Hidden Places (Module 4) ---
// User-submitted hidden gems: photo + live location + description, held for
// admin verification before being published to the community feed.
export const communityPosts = pgTable("community_posts", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  userId: text("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  authorName: varchar("author_name", { length: 120 }),
  authorImage: text("author_image"),
  title: varchar("title", { length: 160 }).notNull(),
  description: text("description").notNull(),
  // 1–5 star rating the author gave the place.
  rating: integer("rating"),
  // Stored as an image URL or a small data URL uploaded by the user.
  photoUrl: text("photo_url"),
  latitude: varchar("latitude", { length: 20 }),
  longitude: varchar("longitude", { length: 20 }),
  locationName: varchar("location_name", { length: 200 }),
  // Posts go live instantly now ("published"); kept for compatibility.
  status: varchar("status", { length: 20 }).default("published").notNull(),
  // Optional — a post can be attributed to a community (see `communities`
  // below) if the author is an approved member of it. Null = ungrouped, still
  // shows in the global feed exactly as before.
  communityId: text("community_id").references(() => communities.id, { onDelete: "set null" }),
  // story | tip | question | photo | event — content-type filter in the feed.
  postType: varchar("post_type", { length: 20 }).default("story").notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  // Feed queries filter by status then sort by createdAt desc; "my posts"
  // filters by userId then sorts by createdAt desc.
  statusCreatedIdx: index("community_posts_status_created_idx").on(table.status, table.createdAt),
  userCreatedIdx: index("community_posts_user_created_idx").on(table.userId, table.createdAt),
  communityCreatedIdx: index("community_posts_community_idx").on(table.communityId, table.createdAt),
}));

export type CommunityPost = typeof communityPosts.$inferSelect;
export type NewCommunityPost = typeof communityPosts.$inferInsert;

// Travel-flavoured reactions — one per user per post. type: love | wantToGo | beenThere
export const communityReactions = pgTable(
  "community_reactions",
  {
    postId: text("post_id")
      .notNull()
      .references(() => communityPosts.id, { onDelete: "cascade" }),
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    type: varchar("type", { length: 20 }).notNull(),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (t) => ({ pk: primaryKey({ columns: [t.postId, t.userId] }) })
);

export const communityComments = pgTable("community_comments", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  postId: text("post_id")
    .notNull()
    .references(() => communityPosts.id, { onDelete: "cascade" }),
  userId: text("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  authorName: varchar("author_name", { length: 120 }),
  authorImage: text("author_image"),
  body: text("body").notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  postCreatedIdx: index("community_comments_post_created_idx").on(table.postId, table.createdAt),
}));

export type CommunityComment = typeof communityComments.$inferSelect;

// Instagram-style follow graph — one row per (follower, following) pair.
export const follows = pgTable(
  "follows",
  {
    followerId: text("follower_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    followingId: text("following_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (t) => ({
    pk: primaryKey({ columns: [t.followerId, t.followingId] }),
    followingIdx: index("follows_following_idx").on(t.followingId),
  })
);

// Extra media for a post beyond its primary `photoUrl` — lets a post carry a
// swipeable carousel of photos, or a video (Reels). Row order = `position`.
// A post's FIRST media item (position 0) mirrors `communityPosts.photoUrl`
// for backward compatibility with older posts that only ever had one photo.
export const communityPostMedia = pgTable(
  "community_post_media",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    postId: text("post_id")
      .notNull()
      .references(() => communityPosts.id, { onDelete: "cascade" }),
    url: text("url").notNull(),
    kind: varchar("kind", { length: 10 }).notNull(), // "image" | "video"
    position: integer("position").default(0).notNull(),
  },
  (t) => ({
    postIdx: index("community_post_media_post_idx").on(t.postId, t.position),
  })
);
export type CommunityPostMedia = typeof communityPostMedia.$inferSelect;

// Simple 1:1 direct messages — a "conversation" is just every message shared
// between two user ids, derived on read rather than stored as its own row.
export const messages = pgTable(
  "messages",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    senderId: text("sender_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    recipientId: text("recipient_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    body: text("body").notNull(),
    createdAt: timestamp("created_at").defaultNow().notNull(),
    readAt: timestamp("read_at"),
  },
  (t) => ({
    threadIdx: index("messages_thread_idx").on(t.senderId, t.recipientId, t.createdAt),
    recipientIdx: index("messages_recipient_idx").on(t.recipientId, t.createdAt),
  })
);
export type Message = typeof messages.$inferSelect;

// Activity notifications — one row per love/react/comment/follow/message so a
// user can see "who did what" without re-deriving it from the source tables.
// `commentBody` snapshots the comment text so a later comment delete doesn't
// blank out the notification.
export const notifications = pgTable(
  "notifications",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }), // recipient
    actorId: text("actor_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    // love | wantToGo | beenThere | comment | follow | message |
    // communityJoinRequest | communityJoinApproved
    type: varchar("type", { length: 32 }).notNull(),
    postId: text("post_id").references(() => communityPosts.id, { onDelete: "cascade" }),
    communityId: text("community_id").references(() => communities.id, { onDelete: "cascade" }),
    commentBody: text("comment_body"),
    read: boolean("read").default(false).notNull(),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (t) => ({
    recipientIdx: index("notifications_recipient_idx").on(t.userId, t.createdAt),
  })
);
export type Notification = typeof notifications.$inferSelect;

// --- Hotels / stays (imported from the Data/ datasets) ---
export const hotels = pgTable("hotels", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  slug: varchar("slug", { length: 160 }).notNull().unique(),
  name: varchar("name", { length: 220 }).notNull(),
  city: varchar("city", { length: 120 }),
  area: varchar("area", { length: 200 }),
  state: varchar("state", { length: 80 }),
  latitude: varchar("latitude", { length: 20 }),
  longitude: varchar("longitude", { length: 20 }),
  pricePerNight: integer("price_per_night"),
  taxPerNight: integer("tax_per_night"),
  rating: real("rating"),
  starRating: integer("star_rating"),
  reviews: integer("reviews"),
  brand: varchar("brand", { length: 120 }),
  propertyType: varchar("property_type", { length: 120 }),
  roomType: varchar("room_type", { length: 200 }),
  nearestLandmark: text("nearest_landmark"),
  source: varchar("source", { length: 40 }),
  createdAt: timestamp("created_at").defaultNow().notNull(),
}, (table) => ({
  priceIdx: index("hotels_price_idx").on(table.pricePerNight),
  ratingIdx: index("hotels_rating_idx").on(table.rating),
  cityIdx: index("hotels_city_idx").on(table.city),
}));

export type Hotel = typeof hotels.$inferSelect;
export type NewHotel = typeof hotels.$inferInsert;

// --- Unified place catalogue ---
//
// ONE row per real place. Replaces the three overlapping catalogues
// (destinations / nearby_destinations / city_places), which duplicated the same
// place across tables — the same fort was a Destination AND a One-day trip, and
// its photo gallery attached to only one of the two copies, so the admin saw it
// twice with the photos on the wrong one.
//
// A place can be several things at once, which is the whole point: Nandi Hills
// is genuinely a destination AND a day trip. `kinds` records which catalogues a
// row belongs to, and the facet columns below hold the fields each catalogue
// needs. A facet's columns are null when the place isn't of that kind.
export const places = pgTable(
  "places",
  {
    // Preserved from the surviving source row, so favourites and saved trip
    // plans that reference a destination id keep working.
    id: text("id").primaryKey().$defaultFn(() => createId()),
    slug: varchar("slug", { length: 160 }).notNull().unique(),
    // JSON array of slugs this place used to be reachable by, from the other
    // catalogues it was merged out of. /destinations/x, /one-day-trips/y and
    // /explore-bangalore/z must all keep resolving after consolidation.
    legacySlugs: text("legacy_slugs"),
    name: varchar("name", { length: 220 }).notNull(),
    // Comma-separated: "destination", "day-trip", "city". Never empty.
    kinds: varchar("kinds", { length: 60 }).notNull(),

    // --- shared by every place ---
    category: varchar("category", { length: 40 }).notNull(),
    description: text("description").notNull(),
    shortDescription: varchar("short_description", { length: 240 }).notNull(),
    imageUrl: text("image_url"),
    latitude: varchar("latitude", { length: 20 }),
    longitude: varchar("longitude", { length: 20 }),
    popularity: integer("popularity").default(50).notNull(),
    bookingUrl: text("booking_url"),
    // Unified per-person entry fee. `destinations.entry_fees` and the other two
    // tables' `entry_fee_per_person` were the same figure under two names.
    entryFeePerPerson: integer("entry_fee_per_person").default(0).notNull(),
    isHidden: boolean("is_hidden").default(false).notNull(),

    // --- destination facet ---
    state: varchar("state", { length: 60 }),
    district: varchar("district", { length: 80 }),
    placeType: varchar("place_type", { length: 60 }),
    openingTimings: varchar("opening_timings", { length: 120 }),
    entryFeesForeigner: integer("entry_fees_foreigner"),
    entryFeesChild: integer("entry_fees_child"),
    ticketOptions: text("ticket_options"),
    visitorGuidelines: text("visitor_guidelines"),
    budgetPerDay: integer("budget_per_day"),
    recommendedDays: integer("recommended_days"),
    bestMonths: text("best_months"),
    addedByEmail: varchar("added_by_email", { length: 255 }),
    addedByName: varchar("added_by_name", { length: 120 }),

    // --- day-trip facet ---
    baseCity: varchar("base_city", { length: 60 }),
    distanceKm: integer("distance_km"),
    drivingMinutes: integer("driving_minutes"),
    idealHoursAtPlace: integer("ideal_hours_at_place"),
    bestStartTime: varchar("best_start_time", { length: 10 }),
    highlights: text("highlights"),

    // --- city facet ---
    city: varchar("city", { length: 120 }),
    cityKind: varchar("city_kind", { length: 40 }),
    area: varchar("area", { length: 200 }),
    avgCostForTwo: integer("avg_cost_for_two"),
    idealMinutesAtPlace: integer("ideal_minutes_at_place"),
    openTime: varchar("open_time", { length: 10 }),
    closeTime: varchar("close_time", { length: 10 }),
    openDays: varchar("open_days", { length: 30 }),
    tags: text("tags"),

    // --- Google Places sync ---
    googlePlaceId: text("google_place_id"),
    googleRating: real("google_rating"),
    googleRatingCount: integer("google_rating_count"),
    googleWeeklyHours: text("google_weekly_hours"),
    googleBusinessStatus: varchar("google_business_status", { length: 24 }),
    googleSyncedAt: timestamp("google_synced_at"),

    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => ({
    kindsIdx: index("places_kinds_idx").on(table.kinds),
    stateIdx: index("places_state_idx").on(table.state),
    districtIdx: index("places_district_idx").on(table.district),
    categoryIdx: index("places_category_idx").on(table.category),
    popularityIdx: index("places_popularity_idx").on(table.popularity),
    baseCityIdx: index("places_base_city_idx").on(table.baseCity),
    cityIdx: index("places_city_idx").on(table.city),
    cityKindIdx: index("places_city_kind_idx").on(table.cityKind),
    // Almost every hot query filters by `notPermanentlyClosed` (isHidden=false
    // AND googleBusinessStatus <> 'CLOSED_PERMANENTLY') as its first predicate
    // — this composite index matches that pair directly instead of leaving
    // Postgres to sequential-scan for it. Run `npm run db:push` after pulling
    // this change to actually create it on the database.
    visibleIdx: index("places_visible_idx").on(table.isHidden, table.googleBusinessStatus),
  })
);
export type Place = typeof places.$inferSelect;
export type NewPlace = typeof places.$inferInsert;

// The three catalogues a place can belong to.
export const PLACE_KIND = {
  destination: "destination",
  dayTrip: "day-trip",
  city: "city",
} as const;
export type PlaceKind = (typeof PLACE_KIND)[keyof typeof PLACE_KIND];

// --- Community-suggested festivals & events (BUG-10) ---
// The built-in festival list is a static JSON file of major national
// festivals, so a locally-organised jatre, temple car festival or town fair
// could never appear no matter how well-known it is locally. Travellers and
// community members submit those here; an admin approves before it goes live
// on /festivals, so the public list can't be spammed.
export const festivalSuggestions = pgTable(
  "festival_suggestions",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    // Null when the submitter's account is later deleted — the festival itself
    // stays live, it just loses its attribution.
    userId: text("user_id").references(() => users.id, { onDelete: "set null" }),
    submittedByName: varchar("submitted_by_name", { length: 120 }),
    name: varchar("name", { length: 140 }).notNull(),
    // Town / city the event is held in, shown as the festival's hub.
    hub: varchar("hub", { length: 160 }),
    // "YYYY-MM-DD". Null for festivals whose date moves with the lunar
    // calendar and hasn't been fixed for the year yet.
    dateISO: varchar("date_iso", { length: 10 }),
    // Free-text date when there's no exact day ("second week of March").
    dateLabel: varchar("date_label", { length: 80 }),
    significance: text("significance"),
    imageUrl: text("image_url"),
    // "pending" | "approved" | "rejected". Only "approved" reaches /festivals.
    status: varchar("status", { length: 20 }).default("pending").notNull(),
    // Why an admin rejected it, shown back to the submitter.
    reviewNote: varchar("review_note", { length: 300 }),
    reviewedAt: timestamp("reviewed_at"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => ({
    statusCreatedIdx: index("festival_suggestions_status_created_idx").on(
      table.status,
      table.createdAt
    ),
    userIdx: index("festival_suggestions_user_idx").on(table.userId),
  })
);
export type FestivalSuggestion = typeof festivalSuggestions.$inferSelect;
export type NewFestivalSuggestion = typeof festivalSuggestions.$inferInsert;

// --- Admin headlines / news ticker ---
export const announcements = pgTable("announcements", {
  id: text("id").primaryKey().$defaultFn(() => createId()),
  message: varchar("message", { length: 300 }).notNull(),
  isActive: boolean("is_active").default(true).notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

export type Announcement = typeof announcements.$inferSelect;

// --- Site-wide content the admin can change without a redeploy (currently
// just the dashboard hero banner image) — one row per `key`. ---
export const siteSettings = pgTable("site_settings", {
  key: varchar("key", { length: 60 }).primaryKey(),
  imageUrl: text("image_url"),
  updatedAt: timestamp("updated_at").defaultNow().notNull(),
});

export type SiteSetting = typeof siteSettings.$inferSelect;

// --- Visitor reviews of a place. One row per (place, user): a user adds,
// edits or deletes their own; everyone signed in can read them all. placeId is
// not a foreign key because reviews attach to rows of several catalogues
// (destinations, city places, one-day trips) whose ids never collide. ---
export const placeReviews = pgTable(
  "place_reviews",
  {
    id: text("id").primaryKey().$defaultFn(() => createId()),
    placeId: text("place_id").notNull(),
    userId: text("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    rating: integer("rating").notNull(),
    body: varchar("body", { length: 1000 }).notNull().default(""),
    // Photos as data URLs; served one by one from /api/reviews/[id]/images/[n].
    images: jsonb("images").$type<string[]>().notNull().default([]),
    createdAt: timestamp("created_at").defaultNow().notNull(),
    updatedAt: timestamp("updated_at").defaultNow().notNull(),
  },
  (t) => ({
    onePerUser: unique("place_reviews_place_user_uq").on(t.placeId, t.userId),
    placeIdx: index("place_reviews_place_idx").on(t.placeId, t.createdAt),
  })
);

export type PlaceReview = typeof placeReviews.$inferSelect;

export type User = typeof users.$inferSelect;
export type NewUser = typeof users.$inferInsert;
export type OtpCode = typeof otpCodes.$inferSelect;
export type Destination = typeof destinations.$inferSelect;
export type NewDestination = typeof destinations.$inferInsert;
export type TripPlan = typeof tripPlans.$inferSelect;
export type NearbyDestination = typeof nearbyDestinations.$inferSelect;
export type NewNearbyDestination = typeof nearbyDestinations.$inferInsert;
export type CityPlace = typeof cityPlaces.$inferSelect;
export type NewCityPlace = typeof cityPlaces.$inferInsert;
