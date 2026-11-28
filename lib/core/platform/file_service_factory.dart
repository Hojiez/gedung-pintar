// Chooses the right FileService at compile time:
// the web build gets the browser version, everything else the stub.
export 'file_service_stub.dart'
    if (dart.library.js_interop) 'file_service_web.dart';
