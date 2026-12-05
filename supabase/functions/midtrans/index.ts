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
): Promise<{ result: Result; type: string | null } | null> {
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
      return { result: "paid", type };
    case "capture":
      return { result: body.fraud_status === "challenge" ? "pending" : "paid", type };
    case "pending":
    case "authorize":
      return { result: "pending", type };
    case "deny":
    case "cancel":
    case "expire":
    case "failure":
      return { result: "failed", type };
    default: // refund, chargeback...: leave the order as it is
      return { result: "pending", type };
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

async function checkout(userId: string, items: unknown) {
  const { data: orderId, error } = await admin.rpc("create_payment_order", {
    p_user: userId,
    p_items: items,
  });
  if (error) return fail(error.message);

  const { data: order, error: readError } = await admin
    .from("orders")
    .select("id, payment_ref, total_rupiah, order_items(line_no, name, price_rupiah, quantity)")
    .eq("id", orderId)
    .single();
  if (readError) throw new Error(readError.message);
  const { data: profile } = await admin
    .from("profiles")
    .select("name, email")
    .eq("id", userId)
    .single();

  const res = await fetch(SNAP_URL, {
    method: "POST",
    headers: midtransHeaders(),
    body: JSON.stringify({
      transaction_details: {
        order_id: order.payment_ref,
        gross_amount: order.total_rupiah,
      },
      item_details: order.order_items
        .sort((a: { line_no: number }, b: { line_no: number }) => a.line_no - b.line_no)
        .map((i: { line_no: number; name: string; price_rupiah: number; quantity: number }) => ({
          id: String(i.line_no),
          name: i.name.slice(0, 50),
          price: i.price_rupiah,
          quantity: i.quantity,
        })),
      customer_details: {
        first_name: (profile?.name ?? "").slice(0, 255),
        email: profile?.email ?? undefined,
      },
      callbacks: { finish: FINISH_URL },
    }),
  });
  const snap = await res.json().catch(() => ({}));
  if (!res.ok || !snap.redirect_url) {
    await applyPayment(order.payment_ref, "failed", null);
    const why = (snap.error_messages ?? []).join(", ") || `HTTP ${res.status}`;
    console.error("Snap error", res.status, JSON.stringify(snap));
    return fail(`Midtrans menolak pembayaran: ${why}`, 502);
  }
  await admin.from("orders").update({ payment_url: snap.redirect_url }).eq("id", orderId);
  return json({
    order_id: orderId,
    payment_url: snap.redirect_url,
    finish_url: FINISH_URL,
  });
}

async function status(userId: string, orderId: unknown, cancelIfNotStarted: boolean) {
  const { data: order } = await admin
    .from("orders")
    .select("id, status, payment_ref")
    .eq("id", Number(orderId))
    .eq("user_id", userId)
    .maybeSingle();
  if (!order) return fail("Pesanan tidak ditemukan.", 404);
  if (order.status !== "awaiting_payment" || !order.payment_ref) {
    return json({ order_id: order.id, status: order.status });
  }
  const now = await midtransStatus(order.payment_ref);
  const result: Result = now?.result ?? (cancelIfNotStarted ? "failed" : "pending");
  const newStatus = await applyPayment(order.payment_ref, result, now?.type ?? null);
  return json({ order_id: order.id, status: newStatus });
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
        return await checkout(user.id, body.items);
      case "status":
        return await status(user.id, body.order_id, body.cancel_if_not_started === true);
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
