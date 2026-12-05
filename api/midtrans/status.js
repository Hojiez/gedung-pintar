// GET /api/midtrans/status?ref=GP-...
// Asks Midtrans whether a payment is done. Returns { state, method } where
// state is one of: paid, pending, failed, unpaid.
const { CORE_API, PAYMENT_REF, authHeader, send } = require('./_midtrans');

function stateOf(data) {
  const status = data.transaction_status;
  if (status === 'settlement') return 'paid';
  if (status === 'capture') {
    return data.fraud_status === 'accept' ? 'paid' : 'pending';
  }
  if (status === 'pending' || status === 'authorize') return 'pending';
  if (['deny', 'cancel', 'expire', 'failure', 'refund'].includes(status)) {
    return 'failed';
  }
  return 'unpaid';
}

module.exports = async (req, res) => {
  const ref = String(req.query?.ref ?? '');
  if (!PAYMENT_REF.test(ref)) {
    return send(res, 400, { error: 'Nomor pembayaran tidak valid.' });
  }
  try {
    const response = await fetch(`${CORE_API}/${ref}/status`, {
      headers: { Accept: 'application/json', Authorization: authHeader() },
    });
    const data = await response.json().catch(() => ({}));
    // No payment method chosen yet: Midtrans does not know the order.
    if (response.status === 404 || data.status_code === '404') {
      return send(res, 200, { state: 'unpaid', method: null });
    }
    if (!response.ok || !data.transaction_status) {
      console.error('Midtrans status failed', response.status, data);
      return send(res, 502, { error: 'Gagal mengecek pembayaran.' });
    }
    send(res, 200, { state: stateOf(data), method: data.payment_type ?? null });
  } catch (e) {
    console.error('Midtrans status error', e);
    send(res, 500, { error: 'Server pembayaran bermasalah.' });
  }
};
