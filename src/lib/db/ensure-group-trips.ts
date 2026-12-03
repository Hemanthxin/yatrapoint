import { sql } from "drizzle-orm";
import { db } from "@/lib/db";

// Adds the group trip start/end time columns if they are missing. Idempotent
// and memoised like ensure-reviews, so a deploy works without a manual
// migration. Call it before any query that selects or inserts whole rows.
let ready: Promise<void> | null = null;

export function ensureGroupTripTimes(): Promise<void> {
  if (!ready) {
    ready = db
      .execute(
        sql`ALTER TABLE "group_trips" ADD COLUMN IF NOT EXISTS "start_time" varchar(5), ADD COLUMN IF NOT EXISTS "end_time" varchar(5)`
      )
      .then(() => undefined)
      .catch((err) => {
        ready = null; // let the next request retry
        throw err;
      });
  }
  return ready;
}
