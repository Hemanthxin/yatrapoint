"use server";

import { revalidatePath } from "next/cache";
import { auth } from "@/auth";
import { isAdminSession } from "@/lib/admin";
import { adminUpdateCarBooking, getCarBooking, saveRate, setWhatsappStatus, type CarBookingStatus } from "@/lib/carbooking/core";
import { CAR_TYPES, type CarType } from "@/lib/carbooking/rates";
import { sendBookingConfirmed, sendBookingReceived } from "@/lib/carbooking/whatsapp";

type Result = { ok: true; whatsapp?: string } | { ok: false; error: string };

const STATUSES: CarBookingStatus[] = ["requested", "confirmed", "completed", "cancelled"];
const clean = (s: unknown, max: number) => (typeof s === "string" && s.trim() ? s.trim().slice(0, max) : null);
const int = (v: unknown) => {
  const n = Number(v);
  return v === "" || v == null || !Number.isFinite(n) ? null : Math.round(n);
};

async function guard(): Promise<string | null> {
  const session = await auth();
  return isAdminSession(session?.user) ? null : "Not authorized.";
}

export async function updateCarBooking(id: string, form: Record<string, unknown>): Promise<Result> {
  const denied = await guard();
  if (denied) return { ok: false, error: denied };
  const before = await getCarBooking(id);
  if (!before) return { ok: false, error: "Booking not found." };
  const status = STATUSES.includes(form.status as CarBookingStatus) ? (form.status as CarBookingStatus) : before.status;
  const update = {
    status,
    driverName: clean(form.driverName, 120),
    driverPhone: clean(form.driverPhone, 20),
    vehicleNo: clean(form.vehicleNo, 20),
    finalFare: int(form.finalFare),
    adminNote: clean(form.adminNote, 400),
  };
  if (status === "confirmed" && (!update.driverName || !update.driverPhone || !update.vehicleNo)) {
    return { ok: false, error: "Fill in the driver name, driver phone and car number to confirm." };
  }
  const b = await adminUpdateCarBooking(id, update);
  if (!b) return { ok: false, error: "Couldn’t save." };
  let whatsapp: string | undefined;
  if (status === "confirmed" && before.status !== "confirmed") {
    whatsapp = await sendBookingConfirmed(b);
    await setWhatsappStatus(id, `confirmed: ${whatsapp}`);
  }
  revalidatePath("/admin/car-bookings");
  return { ok: true, whatsapp };
}

export async function resendBookingWhatsapp(id: string): Promise<Result> {
  const denied = await guard();
  if (denied) return { ok: false, error: denied };
  const b = await getCarBooking(id);
  if (!b) return { ok: false, error: "Booking not found." };
  const whatsapp = b.status === "confirmed" ? await sendBookingConfirmed(b) : await sendBookingReceived(b);
  await setWhatsappStatus(id, `resent: ${whatsapp}`);
  revalidatePath("/admin/car-bookings");
  return { ok: true, whatsapp };
}

export async function updateCarRate(carType: string, form: Record<string, unknown>): Promise<Result> {
  const denied = await guard();
  if (denied) return { ok: false, error: denied };
  if (!CAR_TYPES.includes(carType as CarType)) return { ok: false, error: "Unknown car." };
  const need = (k: string) => {
    const n = int(form[k]);
    if (n == null || n < 0) throw new Error(`Enter ${k}`);
    return n;
  };
  try {
    await saveRate(carType as CarType, {
      label: clean(form.label, 40) ?? carType,
      models: clean(form.models, 120) ?? "",
      seats: need("seats"),
      active: form.active !== false && form.active !== "false",
      local4Price: int(form.local4Price),
      local8Price: need("local8Price"),
      extraHour: need("extraHour"),
      extraKm: need("extraKm"),
      outPerKm: need("outPerKm"),
      bataPerDay: need("bataPerDay"),
      minKmPerDay: need("minKmPerDay"),
      marketPerKm: int(form.marketPerKm),
      marketLocal4: int(form.marketLocal4),
      marketLocal8: int(form.marketLocal8),
    });
  } catch (e) {
    return { ok: false, error: e instanceof Error ? e.message : "Check the numbers." };
  }
  revalidatePath("/admin/car-bookings");
  return { ok: true };
}
