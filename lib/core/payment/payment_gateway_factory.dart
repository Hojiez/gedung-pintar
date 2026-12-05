// Chooses the payment gateway at compile time:
// the web build gets Midtrans Snap, everything else the simulation.
export 'payment_gateway_stub.dart'
    if (dart.library.js_interop) 'midtrans_payment_gateway_web.dart';
