// GET /api/midtrans/config
// Public settings the browser needs to show the Snap popup.
const { SNAP_JS, isProduction, send } = require('./_midtrans');

module.exports = (req, res) => {
  const clientKey = process.env.MIDTRANS_CLIENT_KEY;
  if (!clientKey) {
    return send(res, 503, { error: 'Pembayaran belum diatur (client key).' });
  }
  send(res, 200, { clientKey, snapUrl: SNAP_JS, isProduction });
};
