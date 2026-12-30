import { sql } from "drizzle-orm";
import { createId } from "@/lib/utils/id";
import { db } from "@/lib/db";
import { rowsOf } from "@/lib/cab/core";
import { CAR_TYPES, DEFAULT_MARKET, DEFAULT_RATES, FUEL_LABEL, hasFuelChoice, quoteAll, quoteCar, type CarQuote, type CarRate, type CarType, type Fuel, type TripInput } from "./rates";

// Bookings of the travel partner's cars. Saafera takes the request, the
// partner confirms it and fills in the driver and car; payment is to the
// driver after the trip. Tables are created on first use (additive only).

let ready: Promise<void> | null = null;
function ensureTables(): Promise<void> {
  if (!ready) {
    ready = (async () => {
      await db.execute(sql`CREATE TABLE IF NOT EXISTS "car_rates" (
        "car_type" varchar(20) PRIMARY KEY,
        "label" varchar(40) NOT NULL,
        "models" varchar(120) NOT NULL,
        "seats" integer NOT NULL,
        "sort" integer DEFAULT 0 NOT NULL,
        "active" boolean DEFAULT true NOT NULL,
        "local4_price" integer,
        "local8_price" integer NOT NULL,
        "extra_hour" integer NOT NULL,
        "extra_km" integer NOT NULL,
        "out_per_km" integer NOT NULL,
        "bata_per_day" integer NOT NULL,
        "min_km_per_day" integer DEFAULT 300 NOT NULL,
        "market_per_km" integer,
        "updated_at" timestamp DEFAULT now() NOT NULL
      )`);
      // Market prices for "you saved" arrived later: add the columns once and fill in the averages.
      const [has] = rowsOf<{ n: number }>(await db.execute(sql`SELECT count(*)::int AS n FROM information_schema.columns
        WHERE table_name = 'car_rates' AND column_name = 'market_local8'`));
      if (!has?.n) {
        await db.execute(sql`ALTER TABLE car_rates ADD COLUMN IF NOT EXISTS market_local4 integer`);
        await db.execute(sql`ALTER TABLE car_rates ADD COLUMN IF NOT EXISTS market_local8 integer`);
        for (const [t, m] of Object.entries(DEFAULT_MARKET)) {
          await db.execute(sql`UPDATE car_rates SET market_per_km = ${m.marketPerKm}, market_local4 = ${m.marketLocal4},
            market_local8 = ${m.marketLocal8} WHERE car_type = ${t}`);
        }
      }
      for (const d of DEFAULT_RATES) {
        await db.execute(sql`INSERT INTO car_rates (car_type, label, models, seats, sort, active, local4_price, local8_price,
            extra_hour, extra_km, out_per_km, bata_per_day, min_km_per_day, market_per_km, market_local4, market_local8)
          VALUES (${d.carType}, ${d.label}, ${d.models}, ${d.seats}, ${d.sort}, ${d.active}, ${d.local4Price}, ${d.local8Price},
            ${d.extraHour}, ${d.extraKm}, ${d.outPerKm}, ${d.bataPerDay}, ${d.minKmPerDay}, ${d.marketPerKm}, ${d.marketLocal4}, ${d.marketLocal8})
          ON CONFLICT (car_type) DO NOTHING`);
      }
      // status: requested | confirmed | completed | cancelled
      await db.execute(sql`CREATE TABLE IF NOT EXISTS "car_bookings" (
        "id" text PRIMARY KEY,
        "ref" varchar(16) NOT NULL UNIQUE,
        "user_id" text NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
        "user_name" varchar(120),
        "phone" varchar(20) NOT NULL,
        "source_kind" varchar(20) NOT NULL,
        "source_ref" varchar(140),
        "trip_title" varchar(200) NOT NULL,
        "route_summary" text,
        "start_date" varchar(10) NOT NULL,
        "pickup_time" varchar(5) NOT NULL,
        "pickup_address" varchar(300) NOT NULL,
        "days" integer NOT NULL,
        "km" integer NOT NULL,
        "hours" real NOT NULL,
        "passengers" integer NOT NULL,
        "car_type" varchar(20) NOT NULL,
        "car_label" varchar(40) NOT NULL,
        "trip_kind" varchar(12) NOT NULL,
        "fare_estimate" integer NOT NULL,
        "saved" integer,
        "breakdown_json" text,
        "note" varchar(400),
        "status" varchar(12) DEFAULT 'requested' NOT NULL,
        "driver_name" varchar(120),
        "driver_phone" varchar(20),
        "vehicle_no" varchar(20),
        "final_fare" integer,
        "admin_note" varchar(400),
        "whatsapp_status" varchar(200),
        "created_at" timestamp DEFAULT now() NOT NULL,
        "updated_at" timestamp DEFAULT now() NOT NULL
      )`);
      // Drop details arrived later; bookings from before have none.
      await db.execute(sql`ALTER TABLE car_bookings ADD COLUMN IF NOT EXISTS drop_date varchar(10), ADD COLUMN IF NOT EXISTS drop_address varchar(300)`);
      await db.execute(sql`CREATE INDEX IF NOT EXISTS "car_bookings_user_idx" ON "car_bookings" ("user_id", "created_at")`);
      await db.execute(sql`CREATE INDEX IF NOT EXISTS "car_bookings_status_idx" ON "car_bookings" ("status", "created_at")`);
    })().catch((e) => {
      ready = null;
      throw e;
    });
  }
  return ready;
}

async function q<T = Record<string, unknown>>(query: ReturnType<typeof sql>): Promise<T[]> {
  await ensureTables();
  return rowsOf<T>(await db.execute(query));
}

export async function getRates(): Promise<CarRate[]> {
  try {
    const rows = await q<CarRate>(sql`SELECT * FROM car_rates ORDER BY sort`);
    return rows.length ? rows : DEFAULT_RATES;
  } catch {
    return DEFAULT_RATES;
  }
}

export async function quoteTrip(t: TripInput): Promise<CarQuote[]> {
  return quoteAll(await getRates(), t);
}

export type RateInput = Omit<CarRate, "carType" | "sort">;

export async function saveRate(carType: CarType, v: RateInput): Promise<void> {
  if (!CAR_TYPES.includes(carType)) throw new Error("Unknown car type");
  await q(sql`UPDATE car_rates SET label = ${v.label}, models = ${v.models}, seats = ${v.seats}, active = ${v.active},
      local4_price = ${v.local4Price}, local8_price = ${v.local8Price}, extra_hour = ${v.extraHour}, extra_km = ${v.extraKm},
      out_per_km = ${v.outPerKm}, bata_per_day = ${v.bataPerDay}, min_km_per_day = ${v.minKmPerDay},
      market_per_km = ${v.marketPerKm}, market_local4 = ${v.marketLocal4}, market_local8 = ${v.marketLocal8}, updated_at = now()
    WHERE car_type = ${carType}`);
}

export type CarBookingStatus = "requested" | "confirmed" | "completed" | "cancelled";

export interface CarBooking {
  id: string;
  ref: string;
  userId: string;
  userName: string | null;
  phone: string;
  sourceKind: string;
  sourceRef: string | null;
  tripTitle: string;
  routeSummary: string | null;
  startDate: string;
  pickupTime: string;
  pickupAddress: string;
  dropDate: string | null;
  dropAddress: string | null;
  days: number;
  km: number;
  hours: number;
  passengers: number;
  carType: CarType;
  carLabel: string;
  tripKind: string;
  fareEstimate: number;
  saved: number | null;
  breakdownJson: string | null;
  note: string | null;
  status: CarBookingStatus;
  driverName: string | null;
  driverPhone: string | null;
  vehicleNo: string | null;
  finalFare: number | null;
  adminNote: string | null;
  whatsappStatus: string | null;
  createdAt: string;
  updatedAt: string;
}

/** What the traveller sees: totals per line (never a per-km rate), no admin notes. */
export type PublicCarBooking = Omit<CarBooking, "breakdownJson" | "adminNote" | "whatsappStatus" | "userId"> & {
  breakdown: { label: string; amount: number }[];
};

export function toPublic(b: CarBooking): PublicCarBooking {
  const { breakdownJson, adminNote: _a, whatsappStatus: _w, userId: _u, ...rest } = b;
  let breakdown: { label: string; amount: number }[] = [];
  try {
    breakdown = breakdownJson ? JSON.parse(breakdownJson) : [];
  } catch {}
  return { ...rest, breakdown };
}

const REF_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const newRef = () => "SF-" + Array.from({ length: 6 }, () => REF_CHARS[Math.floor(Math.random() * REF_CHARS.length)]).join("");

export interface NewCarBooking extends TripInput {
  userId: string;
  userName: string | null;
  phone: string;
  sourceKind: string;
  sourceRef: string | null;
  tripTitle: string;
  routeSummary: string | null;
  startDate: string;
  pickupTime: string;
  pickupAddress: string;
  dropDate: string | null;
  dropAddress: string | null;
  carType: CarType;
  /** Only for cars with a fuel choice; ignored for the rest. */
  fuel?: Fuel | null;
  note: string | null;
}

export async function createCarBooking(input: NewCarBooking): Promise<{ ok: true; booking: CarBooking; quote: CarQuote } | { ok: false; error: string }> {
  const rates = await getRates();
  const rate = rates.find((x) => x.carType === input.carType && x.active);
  if (!rate) return { ok: false, error: "That car is not available. Choose another." };
  if (input.passengers > rate.seats) return { ok: false, error: `${rate.label} seats ${rate.seats}. Choose a bigger car.` };
  const fuel = hasFuelChoice(rate.carType) ? input.fuel : null;
  const quote = quoteCar(rate, input, fuel);
  // Kept in the car's name so the partner, admin and WhatsApp messages all show it.
  const suffix = fuel ? ` (${FUEL_LABEL[fuel]})` : "";
  const carLabel = rate.label.slice(0, 40 - suffix.length) + suffix;
  const id = createId();
  for (let attempt = 0; attempt < 4; attempt++) {
    try {
      const [row] = await q<CarBooking>(sql`INSERT INTO car_bookings (id, ref, user_id, user_name, phone, source_kind, source_ref,
          trip_title, route_summary, start_date, pickup_time, pickup_address, drop_date, drop_address, days, km, hours, passengers, car_type, car_label,
          trip_kind, fare_estimate, saved, breakdown_json, note)
        VALUES (${id}, ${newRef()}, ${input.userId}, ${input.userName}, ${input.phone}, ${input.sourceKind}, ${input.sourceRef},
          ${input.tripTitle.slice(0, 200)}, ${input.routeSummary?.slice(0, 2000) ?? null}, ${input.startDate}, ${input.pickupTime},
          ${input.pickupAddress.slice(0, 300)}, ${input.dropDate}, ${input.dropAddress?.slice(0, 300) ?? null}, ${Math.round(input.days)}, ${Math.round(input.km)}, ${input.hours}, ${input.passengers},
          ${rate.carType}, ${carLabel}, ${quote.tripKind}, ${quote.total}, ${quote.saved}, ${JSON.stringify(quote.breakdown)},
          ${input.note?.slice(0, 400) || null})
        RETURNING *`);
      return { ok: true, booking: row, quote };
    } catch (e) {
      // A duplicate ref (very unlikely) gets a new one; anything else is a real error.
      if (!String(e).includes("car_bookings_ref")) throw e;
    }
  }
  return { ok: false, error: "Couldn’t save the booking. Please try again." };
}

export async function userCarBookings(userId: string): Promise<CarBooking[]> {
  return q<CarBooking>(sql`SELECT * FROM car_bookings WHERE user_id = ${userId} ORDER BY created_at DESC LIMIT 100`);
}

export async function getCarBooking(id: string): Promise<CarBooking | null> {
  const [row] = await q<CarBooking>(sql`SELECT * FROM car_bookings WHERE id = ${id}`);
  return row ?? null;
}

export async function cancelCarBookingByUser(userId: string, id: string): Promise<CarBooking | null> {
  const [row] = await q<CarBooking>(sql`UPDATE car_bookings SET status = 'cancelled', updated_at = now()
    WHERE id = ${id} AND user_id = ${userId} AND status IN ('requested', 'confirmed') RETURNING *`);
  return row ?? null;
}

export async function adminCarBookings(status?: string): Promise<CarBooking[]> {
  return status && status !== "all"
    ? q<CarBooking>(sql`SELECT * FROM car_bookings WHERE status = ${status} ORDER BY start_date ASC, created_at DESC LIMIT 300`)
    : q<CarBooking>(sql`SELECT * FROM car_bookings ORDER BY created_at DESC LIMIT 300`);
}

export interface AdminBookingUpdate {
  status: CarBookingStatus;
  driverName: string | null;
  driverPhone: string | null;
  vehicleNo: string | null;
  finalFare: number | null;
  adminNote: string | null;
}

export async function adminUpdateCarBooking(id: string, v: AdminBookingUpdate): Promise<CarBooking | null> {
  const [row] = await q<CarBooking>(sql`UPDATE car_bookings SET status = ${v.status}, driver_name = ${v.driverName},
      driver_phone = ${v.driverPhone}, vehicle_no = ${v.vehicleNo ? v.vehicleNo.toUpperCase() : null},
      final_fare = ${v.finalFare}, admin_note = ${v.adminNote}, updated_at = now()
    WHERE id = ${id} RETURNING *`);
  return row ?? null;
}

export async function setWhatsappStatus(id: string, status: string): Promise<void> {
  await q(sql`UPDATE car_bookings SET whatsapp_status = ${status.slice(0, 200)} WHERE id = ${id}`);
}
