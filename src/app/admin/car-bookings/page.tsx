import { redirect } from "next/navigation";
import { auth } from "@/auth";
import { AdminShell } from "@/components/admin/AdminShell";
import { isAdminSession } from "@/lib/admin";
import { adminCarBookings, getRates } from "@/lib/carbooking/core";
import { whatsappConfigured } from "@/lib/carbooking/whatsapp";
import { BookingAdminList } from "./BookingAdminList";
import { RateEditor } from "./RateEditor";

export const dynamic = "force-dynamic";

export default async function AdminCarBookingsPage({ searchParams }: { searchParams: Promise<{ status?: string }> }) {
  const session = await auth();
  if (!session || !isAdminSession(session.user)) redirect("/admin-login");
  const u = session.user;
  const { status = "requested" } = await searchParams;

  const [bookings, rates, all] = await Promise.all([adminCarBookings(status), getRates(), adminCarBookings("requested")]);

  return (
    <AdminShell adminName={u.name || u.email || "Admin"} adminEmail={u.email}>
      <div className="mb-6">
        <h1 className="text-2xl font-extrabold tracking-tight text-slate-900 md:text-3xl">Car bookings</h1>
        <p className="mt-1 text-sm text-slate-500">
          Bookings of Shree Kabbalamma Tours &amp; Travels cars. Confirm a booking by filling in the driver and car; the traveller then sees them in the app and gets them on WhatsApp.
        </p>
        <div className="mt-2 flex flex-wrap gap-2">
          <span className="inline-block rounded-full bg-amber-100 px-3 py-1 text-xs font-bold text-amber-800">{all.length} waiting to be confirmed</span>
          {!whatsappConfigured() && (
            <span className="inline-block rounded-full bg-slate-100 px-3 py-1 text-xs font-bold text-slate-600">WhatsApp not set up yet: messages are not being sent</span>
          )}
        </div>
      </div>
      <BookingAdminList bookings={JSON.parse(JSON.stringify(bookings))} status={status} />
      <RateEditor rates={JSON.parse(JSON.stringify(rates))} />
    </AdminShell>
  );
}
