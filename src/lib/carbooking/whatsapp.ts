import type { CarBooking } from "./core";

// WhatsApp messages through Meta's WhatsApp Cloud API. A business may only start
// a chat with a message template Meta has approved, so each message here is a
// template whose body has numbered placeholders ({{1}}, {{2}} …) filled in order.
//
// Set in Vercel → Environment variables (nothing is sent until the first two exist):
//   WHATSAPP_TOKEN             permanent access token of the system user
//   WHATSAPP_PHONE_NUMBER_ID   the official number's id (not the number itself)
//   WHATSAPP_TEMPLATE_BOOKED     default "car_booking_received"  (to the traveller)
//   WHATSAPP_TEMPLATE_CONFIRMED  default "car_booking_confirmed" (to the traveller)
//   WHATSAPP_TEMPLATE_PARTNER    default "car_booking_new"       (to the travel partner)
//   WHATSAPP_PARTNER_NUMBER    the travel partner's WhatsApp number, e.g. 9198xxxxxxxx
//   WHATSAPP_TEMPLATE_LANG     default "en"

const API = "https://graph.facebook.com/v21.0";

export const whatsappConfigured = () => Boolean(process.env.WHATSAPP_TOKEN && process.env.WHATSAPP_PHONE_NUMBER_ID);

/** Indian mobile numbers to the international form WhatsApp wants: 91 + 10 digits. */
export function waNumber(phone: string): string | null {
  const d = phone.replace(/\D/g, "");
  if (/^[6-9]\d{9}$/.test(d)) return "91" + d;
  if (/^0[6-9]\d{9}$/.test(d)) return "91" + d.slice(1);
  if (/^91[6-9]\d{9}$/.test(d)) return d;
  return null;
}

const inr = (n: number) => "₹" + n.toLocaleString("en-IN");
const niceDate = (ymd: string) => {
  const d = new Date(ymd + "T00:00:00+05:30");
  return Number.isNaN(d.getTime()) ? ymd : d.toLocaleDateString("en-IN", { day: "numeric", month: "short", year: "numeric", timeZone: "Asia/Kolkata" });
};
const niceTime = (hhmm: string) => {
  const [h, m] = hhmm.split(":").map(Number);
  return `${((h + 11) % 12) + 1}:${String(m).padStart(2, "0")} ${h < 12 ? "AM" : "PM"}`;
};

/** Pickup and drop together, so the approved templates keep their number of placeholders. */
const pickupAndDrop = (b: CarBooking) => {
  if (!b.dropDate && !b.dropAddress) return b.pickupAddress;
  const where = !b.dropAddress || b.dropAddress === b.pickupAddress ? "same place" : b.dropAddress;
  return `${b.pickupAddress} (drop: ${where}${b.dropDate ? `, ${niceDate(b.dropDate)}` : ""})`;
};

async function sendTemplate(to: string, template: string, params: string[]): Promise<string> {
  if (!whatsappConfigured()) return "not sent: WhatsApp is not set up yet";
  const number = waNumber(to);
  if (!number) return `not sent: ${to} is not a valid mobile number`;
  try {
    const res = await fetch(`${API}/${process.env.WHATSAPP_PHONE_NUMBER_ID}/messages`, {
      method: "POST",
      headers: { Authorization: `Bearer ${process.env.WHATSAPP_TOKEN}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to: number,
        type: "template",
        template: {
          name: template,
          language: { code: process.env.WHATSAPP_TEMPLATE_LANG ?? "en" },
          components: [{ type: "body", parameters: params.map((text) => ({ type: "text", text: text.replace(/\s+/g, " ").slice(0, 900) || "-" })) }],
        },
      }),
      signal: AbortSignal.timeout(10_000),
    });
    if (res.ok) return `sent ${new Date().toISOString()}`;
    const body = (await res.json().catch(() => null)) as { error?: { message?: string } } | null;
    return `failed: ${body?.error?.message ?? res.status}`;
  } catch (e) {
    return `failed: ${e instanceof Error ? e.message : String(e)}`;
  }
}

/**
 * To the traveller, right after booking. Template body, e.g.:
 * "Hi {{1}}, your Saafera car booking {{2}} is received. Trip: {{3}}. Pickup: {{4}} at {{5}} from {{6}}.
 *  Car: {{7}}. Estimated fare: {{8}} (toll, permit and parking extra). We'll send the driver details soon."
 */
export function sendBookingReceived(b: CarBooking): Promise<string> {
  return sendTemplate(b.phone, process.env.WHATSAPP_TEMPLATE_BOOKED ?? "car_booking_received", [
    b.userName?.split(" ")[0] || "traveller",
    b.ref,
    b.tripTitle,
    niceDate(b.startDate),
    niceTime(b.pickupTime),
    pickupAndDrop(b),
    b.carLabel,
    inr(b.fareEstimate),
  ]);
}

/**
 * To the traveller, once the partner confirms. Template body, e.g.:
 * "Your Saafera car {{1}} is confirmed for {{2}} at {{3}}. Driver: {{4}}, {{5}}. Car number: {{6}}."
 */
export function sendBookingConfirmed(b: CarBooking): Promise<string> {
  return sendTemplate(b.phone, process.env.WHATSAPP_TEMPLATE_CONFIRMED ?? "car_booking_confirmed", [
    b.ref,
    niceDate(b.startDate),
    niceTime(b.pickupTime),
    b.driverName ?? "-",
    b.driverPhone ?? "-",
    b.vehicleNo ?? "-",
  ]);
}

/**
 * To the travel partner, for every new booking. Template body, e.g.:
 * "New Saafera booking {{1}}: {{2}}, {{3}} passengers, {{4}}. {{5}} at {{6}} from {{7}}. Customer: {{8}}, {{9}}. Estimate {{10}}."
 */
export function sendPartnerAlert(b: CarBooking): Promise<string> {
  const partner = process.env.WHATSAPP_PARTNER_NUMBER;
  if (!partner) return Promise.resolve("partner: no number set");
  return sendTemplate(partner, process.env.WHATSAPP_TEMPLATE_PARTNER ?? "car_booking_new", [
    b.ref,
    b.tripTitle,
    String(b.passengers),
    b.carLabel,
    niceDate(b.startDate),
    niceTime(b.pickupTime),
    pickupAndDrop(b),
    b.userName ?? "Traveller",
    b.phone,
    inr(b.fareEstimate),
  ]);
}
