import { z } from "zod";
import { after } from "next/server";
import { auth } from "@/auth";
import { ADMIN_CANNOT_SAVE, isAdminId } from "@/lib/admin";
import { fail, ok, readJson } from "@/lib/cab/api";
import { createCarBooking, setWhatsappStatus, toPublic } from "@/lib/carbooking/core";
import { resolveSource } from "@/lib/carbooking/sources";
import { CAR_TYPES, EARLIEST_PICKUP, FUELS, LATEST_PICKUP } from "@/lib/carbooking/rates";
import { MAX_DAYS, daysBetween } from "@/lib/carbooking/dates";
import { sendBookingReceived, sendPartnerAlert, waNumber } from "@/lib/carbooking/whatsapp";
import { sourceSchema } from "../_shared";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const schema = z.object({
  source: sourceSchema,
  carType: z.enum(CAR_TYPES),
  fuel: z.enum(FUELS).nullish(),
  passengers: z.number().int().min(1).max(20),
  startDate: z.string().regex(/^\d{4}-\d\d-\d\d$/, "Choose the trip date"),
  pickupTime: z.string().regex(/^\d\d:\d\d$/, "Choose the pickup time"),
  pickupAddress: z.string().trim().min(5, "Enter the pickup address").max(300),
  // Optional: app versions from before drop details existed don't send them.
  endDate: z.string().regex(/^\d{4}-\d\d-\d\d$/, "Choose the drop date").nullish(),
  dropAddress: z.string().trim().min(5, "Enter the drop location").max(300).nullish(),
  phone: z.string().trim().min(10, "Enter your mobile number").max(20),
  note: z.string().trim().max(400).nullish(),
});

const todayIst = () => new Date(Date.now() + 5.5 * 3600_000).toISOString().slice(0, 10);

export async function POST(req: Request) {
  const session = await auth();
  if (!session?.user?.id) return fail("Please sign in to book a car.", 401);
  if (isAdminId(session.user.id)) return fail(ADMIN_CANNOT_SAVE, 403);
  const parsed = schema.safeParse(await readJson(req));
  if (!parsed.success) return fail(parsed.error.issues[0]?.message ?? "Check the details.");
  const d = parsed.data;

  if (!waNumber(d.phone)) return fail("Enter a valid 10-digit mobile number.");
  if (d.startDate < todayIst()) return fail("Choose a date from today onwards.");
  if (d.pickupTime < EARLIEST_PICKUP || d.pickupTime > LATEST_PICKUP) return fail("Pickup is between 6 AM and 10 PM.");

  const facts = await resolveSource(d.source.kind, d.source.ref ?? null, session.user.id, d.source);
  if ("error" in facts) return fail(facts.error, 409);

  // Keeping the car longer than the trip needs is priced on the longer stay.
  let days = facts.days;
  if (d.endDate) {
    days = daysBetween(d.startDate, d.endDate);
    if (!Number.isInteger(days) || days < 1) return fail("The drop date can’t be before the pickup date.");
    if (days < facts.days) return fail(`This trip takes ${facts.days} days. Choose a later drop date.`);
    if (days > MAX_DAYS && days > facts.days) return fail(`A car can be booked for up to ${MAX_DAYS} days.`);
  }

  const res = await createCarBooking({
    userId: session.user.id,
    userName: session.user.name ?? null,
    phone: d.phone,
    sourceKind: d.source.kind,
    sourceRef: d.source.ref ?? null,
    tripTitle: facts.title,
    routeSummary: facts.summary,
    startDate: d.startDate,
    pickupTime: d.pickupTime,
    pickupAddress: d.pickupAddress,
    dropDate: d.endDate ?? null,
    dropAddress: d.dropAddress ?? null,
    carType: d.carType,
    fuel: d.fuel ?? null,
    note: d.note ?? null,
    km: facts.km,
    days,
    hours: facts.hours,
    passengers: d.passengers,
  });
  if (!res.ok) return fail(res.error, 409);

  const b = res.booking;
  // The messages go out after the answer, so the traveller isn't kept waiting on WhatsApp.
  after(async () => {
    const [mine, partner] = await Promise.all([sendBookingReceived(b), sendPartnerAlert(b)]);
    await setWhatsappStatus(b.id, `customer ${mine}; ${partner}`);
  });
  return ok({ booking: toPublic(b), saved: b.saved });
}
