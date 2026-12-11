import 'package:flutter/widgets.dart';

/// Face check for attendance. Everything stays on the phone: the app keeps
/// only face "templates" (numbers, not photos) in its own storage.
abstract interface class FaceService {
  /// False on the website: attendance is mobile-only.
  bool get supported;

  Future<bool> isEnrolled(String userId);

  /// Guided face registration. True when the face was saved.
  Future<bool> enroll(BuildContext context, String userId);

  /// Liveness challenge plus match against the registered face.
  Future<bool> verify(BuildContext context, String userId);

  Future<void> delete(String userId);
}
