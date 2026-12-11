// Midtrans Snap payments for the mobile app. Runs on Supabase Edge Functions.
//
// Secrets (Supabase dashboard > Edge Functions > Secrets):
//   MIDTRANS_SERVER_KEY      Server Key from the Midtrans dashboard
//   MIDTRANS_IS_PRODUCTION   "true" for real money; anything else = Sandbox
//
// Requests (POST, JSON):
//   {action:"checkout", items:[{service_id, quantity}]}   (logged-in user)
//     -> {order_id, payment_url, finish_url}
//   {action:"status", order_id, cancel_if_not_started?}   (logged-in user)
//     -> {order_id, status}
//   {action:"change_method", order_id}                    (logged-in user)
//     -> {order_id, payment_url, finish_url}   a fresh payment page, so the
//        buyer can pick another payment method (same 10 minute deadline)
//   Midtrans notification (webhook): set the Payment Notification URL in
//   the Midtrans dashboard to  https://<project>.supabase.co/functions/v1/midtrans
//
// The Server Key never leaves this function. Points are added only from
// what the Midtrans server reports, never from what the app says.

import { createClient } from "npm:@supabase/supabase-js@2";

const SERVER_KEY = Deno.env.get("MIDTRANS_SERVER_KEY") ?? "";
const PRODUCTION = Deno.env.get("MIDTRANS_IS_PRODUCTION") === "true";
const SNAP_URL = PRODUCTION
  ? "https://app.midtrans.com/snap/v1/transactions"
  : "https://app.sandbox.midtrans.com/snap/v1/transactions";
const API_URL = PRODUCTION
  ? "https://api.midtrans.com"
  : "https://api.sandbox.midtrans.com";

// Snap sends the buyer here when done. The app watches for this address
// and closes the payment screen; the page itself is never loaded.
const FINISH_URL = "https://gedung-pintar.vercel.app/pembayaran-selesai";

// An unpaid order is cancelled this long after it was created. Must match
// Order.paymentWindow in the app.
const PAYMENT_WINDOW_MIN = 10;

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
const fail = (message: string, status = 400) => json({ error: message }, status);

const midtransHeaders = () => ({
  Accept: "application/json",
  "Content-Type": "application/json",
  Authorization: "Basic " + btoa(SERVER_KEY + ":"),
});

type Result = "paid" | "pending" | "failed";

// Asks the Midtrans server how a payment stands. null = no payment yet
// (the buyer has not picked a payment method).
async function midtransStatus(
  ref: string,
): Promise<{ result: Result; type: string | null; raw: string } | null> {
  const res = await fetch(`${API_URL}/v2/${encodeURIComponent(ref)}/status`, {
    headers: midtransHeaders(),
  });
  const body = await res.json().catch(() => ({}));
  const code = String(body.status_code ?? res.status);
  if (code === "404") return null;
  if (!res.ok || !body.transaction_status) {
    throw new Error(`Midtrans status ${code}: ${body.status_message ?? ""}`);
  }
  const type = body.payment_type ?? null;
  switch (body.transaction_status) {
    case "settlement":
      return { result: "paid", type, raw: body.transaction_status };
    case "capture":
      return { result: body.fraud_status === "challenge" ? "pending" : "paid", type, raw: body.transaction_status };
    case "pending":
    case "authorize":
      return { result: "pending", type, raw: body.transaction_status };
    case "deny":
    case "cancel":
    case "expire":
    case "failure":
      return { result: "failed", type, raw: body.transaction_status };
    default: // refund, chargeback...: leave the order as it is
      return { result: "pending", type, raw: body.transaction_status };
  }
}

async function applyPayment(ref: string, result: Result, type: string | null) {
  const { data, error } = await admin.rpc("apply_payment", {
    p_payment_ref: ref,
    p_result: result,
    p_payment_type: type,
  });
  if (error) throw new Error(error.message);
  return data as string;
}

async function sha512Hex(text: string) {
  const digest = await crypto.subtle.digest(
    "SHA-512",
    new TextEncoder().encode(text),
  );
  return [...new Uint8Array(digest)]
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

async function currentUser(req: Request) {
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
  if (!token) return null;
  const { data } = await admin.auth.getUser(token);
  return data.user ?? null;
}

async function checkout(userId: string, items: unknown, delivery: unknown) {
  const { data: orderId, error } = await admin.rpc("create_payment_order", {
    p_user: userId,
    p_items: items,
    p_delivery: delivery ?? null,
  });
  if (error) return fail(error.message);

  const { data: order, error: readError } = await admin
    .from("orders")
    .select("id, payment_ref, total_rupiah, delivery_fee, order_items(line_no, name, price_rupiah, quantity)")
    .eq("id", orderId)
    .single();
  if (readError) throw new Error(readError.message);
  const { data: profile } = await admin
    .from("profiles")
    .select("name, email")
    .eq("id", userId)
    .single();

  const snap = await createSnap(order, profile, order.payment_ref, PAYMENT_WINDOW_MIN);
  if (snap instanceof Response) {
    await applyPayment(order.payment_ref, "failed", null);
    return snap;
  }
  await admin.from("orders").update({ payment_url: snap.redirect_url }).eq("id", orderId);
  return json({
    order_id: orderId,
    payment_url: snap.redirect_url,
    finish_url: FINISH_URL,
  });
}

type SnapOrder = {
  total_rupiah: number;
  delivery_fee: number;
  order_items: { line_no: number; name: string; price_rupiah: number; quantity: number }[];
};

// Opens a Snap payment page for [ref]; it expires after [minutes].
// Returns the Snap reply, or an error Response.
async function createSnap(
  order: SnapOrder,
  profile: { name?: string | null; email?: string | null } | null,
  ref: string,
  minutes: number,
): Promise<{ redirect_url: string } | Response> {
  const res = await fetch(SNAP_URL, {
    method: "POST",
    headers: midtransHeaders(),
    body: JSON.stringify({
      transaction_details: { order_id: ref, gross_amount: order.total_rupiah },
      // The lines must add up to gross_amount, so the instant fee is a line too.
      item_details: [
        ...[...order.order_items]
          .sort((a, b) => a.line_no - b.line_no)
          .map((i) => ({
            id: String(i.line_no),
            name: i.name.slice(0, 50),
            price: i.price_rupiah,
            quantity: i.quantity,
          })),
        ...(order.delivery_fee > 0
          ? [{ id: "delivery", name: "Biaya Pengiriman Instan", price: order.delivery_fee, quantity: 1 }]
          : []),
      ],
      customer_details: {
        first_name: (profile?.name ?? "").slice(0, 255),
        email: profile?.email ?? undefined,
      },
      callbacks: { finish: FINISH_URL },
      expiry: { unit: "minutes", duration: minutes },
    }),
  });
  const snap = await res.json().catch(() => ({}));
  if (!res.ok || !snap.redirect_url) {
    const why = (snap.error_messages ?? []).join(", ") || `HTTP ${res.status}`;
    console.error("Snap error", res.status, JSON.stringify(snap));
    return fail(`Midtrans menolak pembayaran: ${why}`, 502);
  }
  return snap;
}

// Closes an unpaid Midtrans transaction so it can no longer be paid. Tries
// "expire" first, then "cancel": which one Midtrans accepts depends on the
// payment type (QRIS and e-wallets differ from bank transfers).
// ok is true when it is closed (or never existed); why is Midtrans' reason.
async function closeAtMidtrans(ref: string): Promise<{ ok: boolean; why: string }> {
  let why = "";
  for (const action of ["expire", "cancel"]) {
    const res = await fetch(`${API_URL}/v2/${encodeURIComponent(ref)}/${action}`, {
      method: "POST",
      headers: midtransHeaders(),
    });
    const body = await res.json().catch(() => ({}));
    const code = String(body.status_code ?? res.status);
    if (code === "200" || code === "404") return { ok: true, why: "" };
    why += `${why ? "; " : ""}${action} ${code}`;
    console.error("Midtrans close failed", ref, action, code, body.status_message);
  }
  return { ok: false, why };
}

const minutesLeft = (createdAt: string) =>
  (new Date(createdAt).getTime() + PAYMENT_WINDOW_MIN * 60_000 - Date.now()) / 60_000;

async function status(userId: string, orderId: unknown, cancelIfNotStarted: boolean) {
  const { data: order } = await admin
    .from("orders")
    .select("id, status, payment_ref, created_at")
    .eq("id", Number(orderId))
    .eq("user_id", userId)
    .maybeSingle();
  if (!order) return fail("Pesanan tidak ditemukan.", 404);
  if (order.status !== "awaiting_payment" || !order.payment_ref) {
    return json({ order_id: order.id, status: order.status });
  }
  const now = await midtransStatus(order.payment_ref);
  let result: Result = now?.result ?? (cancelIfNotStarted ? "failed" : "pending");
  // Past the deadline and still unpaid: close it at Midtrans and cancel.
  if (result !== "paid" && minutesLeft(order.created_at) <= 0) {
    await closeAtMidtrans(order.payment_ref);
    result = "failed";
  }
  const newStatus = await applyPayment(order.payment_ref, result, now?.type ?? null);
  return json({ order_id: order.id, status: newStatus });
}

async function changeMethod(userId: string, orderId: unknown) {
  const { data: order } = await admin
    .from("orders")
    .select("id, status, payment_ref, created_at, total_rupiah, delivery_fee, order_items(line_no, name, price_rupiah, quantity)")
    .eq("id", Number(orderId))
    .eq("user_id", userId)
    .maybeSingle();
  if (!order) return fail("Pesanan tidak ditemukan.", 404);
  if (order.status !== "awaiting_payment" || !order.payment_ref) {
    return fail("Pesanan ini tidak sedang menunggu pembayaran.", 409);
  }
  const left = minutesLeft(order.created_at);
  if (left <= 0) return fail("Waktu pembayaran sudah habis.", 409);

  const now = await midtransStatus(order.payment_ref);
  if (now?.result === "paid") {
    await applyPayment(order.payment_ref, "paid", now.type);
    return fail("Pesanan ini sudah dibayar.", 409);
  }
  // Close the old payment first, so it cannot be paid under the old reference.
  // A payment Midtrans already closed (expired, cancelled, denied) needs no closing.
  if (now && now.result !== "failed") {
    const closed = await closeAtMidtrans(order.payment_ref);
    if (!closed.ok) {
      return fail(
        `Pembayaran sebelumnya belum bisa ditutup (status ${now.raw}, ${now.type ?? "-"}; ${closed.why}).`,
        409,
      );
    }
  }

  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const suffix = Array.from(crypto.getRandomValues(new Uint8Array(5)), (b) => alphabet[b % alphabet.length]).join("");
  const ref = `GP-${order.id}-${suffix}`;
  const { data: profile } = await admin.from("profiles").select("name, email").eq("id", userId).single();

  // shortcut: Snap takes whole minutes, so the new page may outlive the
  // 10 minutes by under a minute; status() still cancels at the deadline.
  const snap = await createSnap(order, profile, ref, Math.max(1, Math.ceil(left)));
  if (snap instanceof Response) return snap;
  const { error } = await admin
    .from("orders")
    .update({ payment_ref: ref, payment_url: snap.redirect_url })
    .eq("id", order.id);
  if (error) throw new Error(error.message);
  return json({ order_id: order.id, payment_url: snap.redirect_url, finish_url: FINISH_URL });
}

// Midtrans webhook. The signature proves it came from Midtrans; the status
// is then read again from the Midtrans API anyway.
async function notification(body: Record<string, string>) {
  const expected = await sha512Hex(
    `${body.order_id}${body.status_code}${body.gross_amount}${SERVER_KEY}`,
  );
  if (expected !== body.signature_key) return fail("Tanda tangan tidak cocok.", 401);
  const { data: order } = await admin
    .from("orders")
    .select("id")
    .eq("payment_ref", body.order_id)
    .maybeSingle();
  // Unknown order, e.g. the dashboard's "test notification": accept quietly.
  if (!order) return json({ ok: true, note: "unknown order" });
  const now = await midtransStatus(body.order_id);
  if (now) await applyPayment(body.order_id, now.result, now.type);
  return json({ ok: true });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return fail("Gunakan POST.", 405);
  if (!SERVER_KEY) {
    return fail("MIDTRANS_SERVER_KEY belum diatur di Supabase (Edge Functions > Secrets).", 503);
  }
  try {
    const body = await req.json().catch(() => ({}));
    if (body.signature_key) return await notification(body);

    const user = await currentUser(req);
    if (!user) return fail("Silakan masuk lagi.", 401);
    switch (body.action) {
      case "checkout":
        return await checkout(user.id, body.items, body.delivery);
      case "status":
        return await status(user.id, body.order_id, body.cancel_if_not_started === true);
      case "change_method":
        return await changeMethod(user.id, body.order_id);
      default:
        return fail("Aksi tidak dikenal.");
    }
  } catch (e) {
    console.error(e);
    return json({
      error: "Gagal memproses pembayaran. Coba lagi.",
      detail: String(e instanceof Error ? e.message : e).slice(0, 300),
    }, 500);
  }
});
