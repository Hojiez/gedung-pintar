// Shared helpers for the Midtrans functions. Files starting with "_" are
// not exposed as URLs by Vercel.
//
// Keys come from Vercel environment variables, never from the app:
//   MIDTRANS_SERVER_KEY    secret, used to call Midtrans
//   MIDTRANS_CLIENT_KEY    public, given to the browser for the Snap popup
//   MIDTRANS_IS_PRODUCTION "true" only when going live with real money

const isProduction = process.env.MIDTRANS_IS_PRODUCTION === 'true';

const SNAP_API = isProduction
  ? 'https://app.midtrans.com/snap/v1/transactions'
  : 'https://app.sandbox.midtrans.com/snap/v1/transactions';
const CORE_API = isProduction
  ? 'https://api.midtrans.com/v2'
  : 'https://api.sandbox.midtrans.com/v2';
const SNAP_JS = isProduction
  ? 'https://app.midtrans.com/snap/snap.js'
  : 'https://app.sandbox.midtrans.com/snap/snap.js';

// Prices are decided here, on the server, so nobody can change them from
// the browser. Keep in sync with the services in lib/data/mock/mock_seed.dart
// until services come from the database.
const CATALOG = {
  'svc-galon': { name: 'Galon Air Mineral 19L', price: 20000 },
  'svc-drink': { name: 'Minuman Kaleng', price: 8000 },
  'svc-snack': { name: 'Snack Ringan', price: 5000 },
  'svc-bread': { name: 'Roti Isi', price: 12000 },
  'svc-laundry': { name: 'Cuci Kering per kg', price: 15000 },
};

// Our payment references look like GP-<time>-<random>.
const PAYMENT_REF = /^GP-\d{10,16}-[a-z0-9]{6,12}$/;

function serverKey() {
  const key = process.env.MIDTRANS_SERVER_KEY;
  if (!key) throw new Error('MIDTRANS_SERVER_KEY is not set');
  return key;
}

function authHeader() {
  return 'Basic ' + Buffer.from(serverKey() + ':').toString('base64');
}

function send(res, status, body) {
  res.setHeader('Cache-Control', 'no-store');
  res.status(status).json(body);
}

module.exports = {
  isProduction,
  SNAP_API,
  CORE_API,
  SNAP_JS,
  CATALOG,
  PAYMENT_REF,
  authHeader,
  send,
};
