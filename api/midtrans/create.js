// POST /api/midtrans/create
// Body: { items: [{ id, quantity }], customer: { name, email } }
// Prices the cart from the server's own catalog, asks Midtrans for a Snap
// token, and returns { token, paymentRef }.
const crypto = require('crypto');
const { SNAP_API, CATALOG, authHeader, send } = require('./_midtrans');

const MAX_LINES = 20;
const MAX_QUANTITY = 50;

module.exports = async (req, res) => {
  if (req.method !== 'POST') return send(res, 405, { error: 'Gunakan POST.' });

  const items = Array.isArray(req.body?.items) ? req.body.items : [];
  if (items.length === 0 || items.length > MAX_LINES) {
    return send(res, 400, { error: 'Keranjang tidak valid.' });
  }
  const itemDetails = [];
  for (const line of items) {
    const product = CATALOG[line?.id];
    const quantity = line?.quantity;
    if (!product) return send(res, 400, { error: 'Layanan tidak ditemukan.' });
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > MAX_QUANTITY) {
      return send(res, 400, { error: 'Jumlah tidak valid.' });
    }
    itemDetails.push({
      id: line.id,
      name: product.name,
      price: product.price,
      quantity,
    });
  }
  // Midtrans rejects the request if this is not exactly the sum of items.
  const grossAmount = itemDetails.reduce((s, i) => s + i.price * i.quantity, 0);

  // Unique across every transaction ever sent to this Midtrans account.
  const paymentRef = `GP-${Date.now()}-${crypto.randomBytes(4).toString('hex')}`;

  const name = String(req.body?.customer?.name ?? '').slice(0, 50);
  const email = String(req.body?.customer?.email ?? '').slice(0, 100);

  try {
    const response = await fetch(SNAP_API, {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
        Authorization: authHeader(),
      },
      body: JSON.stringify({
        transaction_details: { order_id: paymentRef, gross_amount: grossAmount },
        item_details: itemDetails,
        customer_details: { first_name: name, email: email || undefined },
      }),
    });
    const data = await response.json().catch(() => ({}));
    if (!response.ok || !data.token) {
      console.error('Midtrans create failed', response.status, data);
      return send(res, 502, {
        error: 'Gagal membuat pembayaran di Midtrans.',
        detail: data.error_messages ?? null,
      });
    }
    send(res, 200, { token: data.token, paymentRef, grossAmount });
  } catch (e) {
    console.error('Midtrans create error', e);
    send(res, 500, { error: 'Server pembayaran bermasalah.' });
  }
};
